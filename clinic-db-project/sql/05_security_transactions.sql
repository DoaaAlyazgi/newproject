/* =====================================================================
   الملف 05: تجربة الإجراء والمحفزات + المعاملات + المستخدمين والصلاحيات
   رسائل "مرفوض" في هذا الملف مقصودة لإثبات أن الحماية تعمل
   شغّله مرة واحدة بعد الملفات 01-04 (لإعادته شغّل من الملف 01)
   ===================================================================== */
USE ClinicDB;
GO
SET QUOTED_IDENTIFIER ON;
GO

/* ===== T1: الإجراء المخزن - حجز ناجح ===== */
DECLARE @ID INT;
EXEC sp_BookAppointment @PatientID = 14, @DoctorID = 6, @Date = '2027-01-10',
                        @Time = '10:00', @Reason = N'فحص نظر', @NewID = @ID OUTPUT;
SELECT AppointmentID, PatientID, DoctorID, AppointmentDate, StartTime, Status
FROM Appointments WHERE AppointmentID = @ID;
GO

/* ===== T2: الإجراء المخزن - رفض بسبب التعارض ===== */
BEGIN TRY
    EXEC sp_BookAppointment @PatientID = 2, @DoctorID = 6, @Date = '2027-01-10', @Time = '10:15';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;   -- إلغاء معاملة الإجراء بعد الخطأ
    SELECT ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS Message;
END CATCH;
GO

/* ===== T3: محفز المخزون - قبل وبعد صرف الدواء ===== */
SELECT N'قبل الصرف' AS Stage, MedicineName, StockQuantity FROM Medicines WHERE MedicineID = 10;
-- الزيارة رقم 15 (قصر نظر) لم تُصرف لها وصفة بعد
INSERT INTO Prescriptions (VisitID, IssueDate) VALUES (15, '2026-11-08');
INSERT INTO PrescriptionItems (PrescriptionID, MedicineID, Quantity, Dosage)
VALUES (SCOPE_IDENTITY(), 10, 2, N'قطرة صباحاً ومساءً');
SELECT N'بعد الصرف' AS Stage, MedicineName, StockQuantity FROM Medicines WHERE MedicineID = 10;
GO

/* ===== T4: محفز الفاتورة - الحالة تتغير تلقائياً عند الدفع ===== */
SELECT N'قبل الدفع' AS Stage, InvoiceID, TotalAmount, PaidAmount, Status FROM vw_InvoiceBalance WHERE InvoiceID = 8;
INSERT INTO Payments (InvoiceID, Amount, Method)
SELECT InvoiceID, TotalAmount, 'Card' FROM Invoices WHERE InvoiceID = 8;
SELECT N'بعد الدفع' AS Stage, InvoiceID, TotalAmount, PaidAmount, Status FROM vw_InvoiceBalance WHERE InvoiceID = 8;
GO

/* ===== T5: معاملة ناجحة - حجز موعد وإصدار فاتورة معاً (COMMIT) ===== */
BEGIN TRY
    BEGIN TRANSACTION;
        DECLARE @ID INT, @Fee DECIMAL(10,2);
        EXEC sp_BookAppointment @PatientID = 11, @DoctorID = 1, @Date = '2027-01-11',
                                @Time = '09:00', @Reason = N'فحص', @NewID = @ID OUTPUT;
        SELECT @Fee = ConsultationFee FROM Doctors WHERE DoctorID = 1;
        INSERT INTO Invoices (AppointmentID, TotalAmount) VALUES (@ID, @Fee);
    COMMIT TRANSACTION;
    SELECT N'تم الحفظ (COMMIT)' AS Result, @ID AS AppointmentID, @Fee AS InvoiceAmount;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    SELECT ERROR_MESSAGE() AS Message;
END CATCH;
GO

/* ===== T6: معاملة فاشلة - يتم التراجع عن الموعد والفاتورة (ROLLBACK) ===== */
SELECT COUNT(*) AS AppointmentsBefore FROM Appointments;
BEGIN TRY
    BEGIN TRANSACTION;
        DECLARE @ID INT;
        EXEC sp_BookAppointment @PatientID = 12, @DoctorID = 1, @Date = '2027-01-11',
                                @Time = '11:00', @NewID = @ID OUTPUT;
        -- خطأ متعمد: قيمة سالبة تخالف القيد CHECK
        INSERT INTO Invoices (AppointmentID, TotalAmount) VALUES (@ID, -10);
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    SELECT N'تم التراجع (ROLLBACK)' AS Result, ERROR_NUMBER() AS ErrorNumber;
END CATCH;
SELECT COUNT(*) AS AppointmentsAfter FROM Appointments;
GO

/* ===== المستخدمون والصلاحيات =====
   مستخدمون بدون Login حتى تعمل التجربة على أي جهاز بلا كلمات مرور.
   في النظام الحقيقي: CREATE LOGIN ... ثم CREATE USER ... FOR LOGIN ...   */
CREATE ROLE ReceptionRole;
CREATE ROLE AccountantRole;
CREATE USER reception_user  WITHOUT LOGIN;
CREATE USER accountant_user WITHOUT LOGIN;
ALTER ROLE ReceptionRole  ADD MEMBER reception_user;
ALTER ROLE AccountantRole ADD MEMBER accountant_user;

-- موظف الاستقبال: قراءة وإضافة على المواعيد والمرضى
GRANT SELECT, INSERT ON Appointments TO ReceptionRole;
GRANT SELECT, INSERT ON Patients     TO ReceptionRole;
GRANT SELECT ON Doctors              TO ReceptionRole;
GRANT SELECT ON vw_DoctorSchedule    TO ReceptionRole;
GRANT EXECUTE ON sp_BookAppointment  TO ReceptionRole;
-- ممنوع من حذف الفواتير (DENY أقوى من أي GRANT)
DENY DELETE ON Invoices TO ReceptionRole;

-- المحاسب: الفواتير والمدفوعات
GRANT SELECT, INSERT, UPDATE ON Invoices TO AccountantRole;
GRANT SELECT, INSERT ON Payments         TO AccountantRole;
GRANT SELECT ON vw_InvoiceBalance        TO AccountantRole;

-- مثال REVOKE: سحب صلاحية التعديل من المحاسب
REVOKE UPDATE ON Invoices FROM AccountantRole;
GO

/* ===== T7: اختبار صلاحيات موظف الاستقبال ===== */
DECLARE @r TABLE (Operation NVARCHAR(60), Result NVARCHAR(20));
DECLARE @n INT;
EXECUTE AS USER = 'reception_user';
BEGIN TRY SELECT @n = COUNT(*) FROM Appointments; INSERT @r VALUES (N'SELECT من المواعيد', N'مسموح'); END TRY
BEGIN CATCH INSERT @r VALUES (N'SELECT من المواعيد', N'مرفوض'); END CATCH;
BEGIN TRY DELETE FROM Invoices WHERE InvoiceID = 1; INSERT @r VALUES (N'DELETE من الفواتير', N'مسموح'); END TRY
BEGIN CATCH INSERT @r VALUES (N'DELETE من الفواتير', N'مرفوض'); END CATCH;
BEGIN TRY SELECT @n = COUNT(*) FROM Payments; INSERT @r VALUES (N'SELECT من المدفوعات', N'مسموح'); END TRY
BEGIN CATCH INSERT @r VALUES (N'SELECT من المدفوعات', N'مرفوض'); END CATCH;
REVERT;
SELECT * FROM @r;
GO
