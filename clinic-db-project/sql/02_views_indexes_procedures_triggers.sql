/* =====================================================================
   الملف 02: العروض (Views) والفهارس (Indexes) والإجراءات والمحفزات
   يُشغّل قبل إدخال البيانات حتى تعمل المحفزات على البيانات التجريبية
   ===================================================================== */
USE ClinicDB;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* ---------- العروض ---------- */
-- عرض 1: جدول الأطباء اليومي (بدون المواعيد الملغاة)
CREATE OR ALTER VIEW vw_DoctorSchedule AS
SELECT  a.AppointmentDate,
        a.StartTime,
        d.DoctorID,
        d.FirstName + N' ' + d.LastName AS DoctorName,
        s.SpecialtyName,
        p.FirstName + N' ' + p.LastName AS PatientName,
        p.Phone AS PatientPhone,
        a.Status
FROM Appointments a
JOIN Doctors     d ON d.DoctorID    = a.DoctorID
JOIN Specialties s ON s.SpecialtyID = d.SpecialtyID
JOIN Patients    p ON p.PatientID   = a.PatientID
WHERE a.Status <> 'Cancelled';
GO

-- عرض 2: رصيد الفواتير (المبلغ، المدفوع، المتبقي)
CREATE OR ALTER VIEW vw_InvoiceBalance AS
SELECT  i.InvoiceID,
        p.FirstName + N' ' + p.LastName AS PatientName,
        i.IssueDate,
        i.TotalAmount,
        ISNULL(SUM(pay.Amount), 0)                 AS PaidAmount,
        i.TotalAmount - ISNULL(SUM(pay.Amount), 0) AS RemainingAmount,
        i.Status
FROM Invoices i
JOIN Appointments a  ON a.AppointmentID = i.AppointmentID
JOIN Patients     p  ON p.PatientID     = a.PatientID
LEFT JOIN Payments pay ON pay.InvoiceID = i.InvoiceID
GROUP BY i.InvoiceID, p.FirstName, p.LastName, i.IssueDate, i.TotalAmount, i.Status;
GO

/* ---------- الفهارس ---------- */
-- البحث بتاريخ الموعد هو الأكثر تكراراً (شاشة مواعيد اليوم في الاستقبال)
CREATE NONCLUSTERED INDEX IX_Appointments_Date
    ON Appointments (AppointmentDate, StartTime) INCLUDE (PatientID, DoctorID, Status);

-- البحث عن المريض باسم العائلة (رقم الهاتف مفهرس تلقائياً بسبب UNIQUE)
CREATE NONCLUSTERED INDEX IX_Patients_Name
    ON Patients (LastName, FirstName);

-- فهرس فريد مشروط: يمنع حجز الطبيب مرتين بنفس اللحظة (الملغى لا يُحسب)
CREATE UNIQUE NONCLUSTERED INDEX UX_Appointments_DoctorSlot
    ON Appointments (DoctorID, AppointmentDate, StartTime)
    WHERE Status IN ('Scheduled','Completed');
GO

/* ---------- الإجراء المخزن: حجز موعد مع فحص التعارض ---------- */
CREATE OR ALTER PROCEDURE sp_BookAppointment
    @PatientID INT,
    @DoctorID  INT,
    @Date      DATE,
    @Time      TIME(0),
    @Reason    NVARCHAR(200) = NULL,
    @NewID     INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (SELECT 1 FROM Patients WHERE PatientID = @PatientID)
        THROW 50001, N'المريض غير موجود', 1;

    IF NOT EXISTS (SELECT 1 FROM Doctors WHERE DoctorID = @DoctorID AND IsActive = 1)
        THROW 50002, N'الطبيب غير موجود أو غير فعّال', 1;

    -- رقم اليوم: 1 = الأحد (لا يتأثر بإعداد DATEFIRST)
    DECLARE @Day TINYINT = (DATEDIFF(DAY, '19000107', @Date) % 7) + 1;

    IF NOT EXISTS (SELECT 1 FROM DoctorSchedules
                   WHERE DoctorID = @DoctorID AND WeekDayNo = @Day
                     AND @Time >= StartTime
                     AND @Time <= DATEADD(MINUTE, -30, EndTime))
        THROW 50003, N'الوقت خارج دوام الطبيب', 1;

    BEGIN TRANSACTION;
        -- تعارض = موعد آخر غير ملغى يبدأ قبل أقل من 30 دقيقة أو بعدها
        IF EXISTS (SELECT 1 FROM Appointments WITH (UPDLOCK, HOLDLOCK)
                   WHERE DoctorID = @DoctorID AND AppointmentDate = @Date
                     AND Status <> 'Cancelled'
                     AND ABS(DATEDIFF(MINUTE, StartTime, @Time)) < 30)
            THROW 50004, N'يوجد تعارض: الطبيب محجوز في هذا الوقت', 1;

        INSERT INTO Appointments (PatientID, DoctorID, AppointmentDate, StartTime, Reason)
        VALUES (@PatientID, @DoctorID, @Date, @Time, @Reason);

        SET @NewID = SCOPE_IDENTITY();
    COMMIT TRANSACTION;
END;
GO

/* ---------- المحفز 1: إنقاص مخزون الدواء عند صرف الوصفة ---------- */
CREATE OR ALTER TRIGGER trg_PrescriptionItems_Stock
ON PrescriptionItems
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- صافي التغيير لكل دواء: المُضاف (inserted) ناقص المحذوف (deleted)
    DECLARE @Change TABLE (MedicineID INT PRIMARY KEY, Qty INT);
    INSERT INTO @Change
    SELECT MedicineID, SUM(Qty)
    FROM (SELECT MedicineID, Quantity AS Qty FROM inserted
          UNION ALL
          SELECT MedicineID, -Quantity FROM deleted) t
    GROUP BY MedicineID;

    IF EXISTS (SELECT 1 FROM Medicines m JOIN @Change c ON c.MedicineID = m.MedicineID
               WHERE m.StockQuantity < c.Qty)
        THROW 50005, N'الكمية المطلوبة غير متوفرة في المخزون', 1;

    UPDATE m SET m.StockQuantity = m.StockQuantity - c.Qty
    FROM Medicines m JOIN @Change c ON c.MedicineID = m.MedicineID;
END;
GO

/* ---------- المحفز 2: تحديث حالة الفاتورة تلقائياً عند الدفع ---------- */
CREATE OR ALTER TRIGGER trg_Payments_InvoiceStatus
ON Payments
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Affected TABLE (InvoiceID INT PRIMARY KEY);
    INSERT INTO @Affected
    SELECT InvoiceID FROM inserted UNION SELECT InvoiceID FROM deleted;

    IF EXISTS (SELECT 1 FROM Invoices i JOIN @Affected a ON a.InvoiceID = i.InvoiceID
               WHERE (SELECT SUM(Amount) FROM Payments p WHERE p.InvoiceID = i.InvoiceID) > i.TotalAmount)
        THROW 50006, N'مجموع الدفعات أكبر من قيمة الفاتورة', 1;

    UPDATE i SET Status =
        CASE WHEN t.Paid IS NULL          THEN 'Unpaid'
             WHEN t.Paid >= i.TotalAmount THEN 'Paid'
             ELSE 'Partial' END
    FROM Invoices i
    JOIN @Affected a ON a.InvoiceID = i.InvoiceID
    OUTER APPLY (SELECT SUM(Amount) AS Paid FROM Payments p WHERE p.InvoiceID = i.InvoiceID) t;
END;
GO
PRINT N'تم إنشاء العروض والفهارس والإجراء والمحفزات';
GO
