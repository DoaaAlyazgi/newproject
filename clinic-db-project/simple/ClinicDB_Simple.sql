-- مشروع قاعدة بيانات عيادة
-- شغل الملف كله مرة واحدة

USE master;
GO
IF DB_ID('ClinicSimple') IS NOT NULL
    ALTER DATABASE ClinicSimple SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
GO
DROP DATABASE IF EXISTS ClinicSimple;
GO
CREATE DATABASE ClinicSimple;
GO
USE ClinicSimple;
GO
-- ========== 1) الجداول ==========

CREATE TABLE Specialties (
    SpecialtyID   INT IDENTITY PRIMARY KEY,
    SpecialtyName NVARCHAR(60) NOT NULL UNIQUE,
    Description   NVARCHAR(200)
);

CREATE TABLE Doctors (
    DoctorID        INT IDENTITY PRIMARY KEY,
    FirstName       NVARCHAR(40) NOT NULL,
    LastName        NVARCHAR(40) NOT NULL,
    Phone           VARCHAR(15)  NOT NULL UNIQUE,
    Email           VARCHAR(100) NOT NULL UNIQUE,
    SpecialtyID     INT NOT NULL
        REFERENCES Specialties(SpecialtyID) ON UPDATE CASCADE,
    ConsultationFee DECIMAL(8,2) NOT NULL CHECK (ConsultationFee > 0),
    HireDate        DATE NOT NULL DEFAULT GETDATE(),
    IsActive        BIT  NOT NULL DEFAULT 1
);

CREATE TABLE DoctorSchedules (
    ScheduleID INT IDENTITY PRIMARY KEY,
    DoctorID   INT NOT NULL
        REFERENCES Doctors(DoctorID) ON DELETE CASCADE ON UPDATE CASCADE,
    WeekDayNo  INT NOT NULL CHECK (WeekDayNo BETWEEN 1 AND 7),  -- 1 = الأحد
    StartTime  TIME(0) NOT NULL,
    EndTime    TIME(0) NOT NULL,
    CHECK (EndTime > StartTime),
    UNIQUE (DoctorID, WeekDayNo)
);

CREATE TABLE Patients (
    PatientID        INT IDENTITY PRIMARY KEY,
    NationalID       CHAR(9) NOT NULL UNIQUE,
    FirstName        NVARCHAR(40) NOT NULL,
    LastName         NVARCHAR(40) NOT NULL,
    Gender           CHAR(1) NOT NULL CHECK (Gender IN ('M','F')),
    BirthDate        DATE NOT NULL,
    Phone            VARCHAR(15) NOT NULL UNIQUE,
    City             NVARCHAR(40),
    BloodType        VARCHAR(3),
    RegistrationDate DATE NOT NULL DEFAULT GETDATE()
);

CREATE TABLE Appointments (
    AppointmentID   INT IDENTITY PRIMARY KEY,
    PatientID       INT NOT NULL
        REFERENCES Patients(PatientID) ON UPDATE CASCADE,
    DoctorID        INT NOT NULL
        REFERENCES Doctors(DoctorID) ON UPDATE CASCADE,
    AppointmentDate DATE NOT NULL,
    StartTime       TIME(0) NOT NULL,
    Status          VARCHAR(10) NOT NULL DEFAULT 'Scheduled'
        CHECK (Status IN ('Scheduled','Completed','Cancelled')),
    Reason          NVARCHAR(200)
);

CREATE TABLE Visits (
    VisitID       INT IDENTITY PRIMARY KEY,
    AppointmentID INT NOT NULL UNIQUE
        REFERENCES Appointments(AppointmentID) ON DELETE CASCADE ON UPDATE CASCADE,
    Diagnosis     NVARCHAR(200) NOT NULL,
    Notes         NVARCHAR(400)
);

CREATE TABLE Medicines (
    MedicineID    INT IDENTITY PRIMARY KEY,
    MedicineName  NVARCHAR(80) NOT NULL UNIQUE,
    UnitPrice     DECIMAL(8,2) NOT NULL CHECK (UnitPrice > 0),
    StockQuantity INT NOT NULL DEFAULT 0 CHECK (StockQuantity >= 0)
);

CREATE TABLE Prescriptions (
    PrescriptionID INT IDENTITY PRIMARY KEY,
    VisitID        INT NOT NULL UNIQUE
        REFERENCES Visits(VisitID) ON DELETE CASCADE ON UPDATE CASCADE,
    IssueDate      DATE NOT NULL DEFAULT GETDATE()
);

CREATE TABLE PrescriptionItems (
    PrescriptionID INT NOT NULL
        REFERENCES Prescriptions(PrescriptionID) ON DELETE CASCADE ON UPDATE CASCADE,
    MedicineID     INT NOT NULL
        REFERENCES Medicines(MedicineID) ON UPDATE CASCADE,
    Quantity       INT NOT NULL CHECK (Quantity > 0),
    Dosage         NVARCHAR(100) NOT NULL,
    PRIMARY KEY (PrescriptionID, MedicineID)
);

CREATE TABLE Invoices (
    InvoiceID     INT IDENTITY PRIMARY KEY,
    AppointmentID INT NOT NULL UNIQUE
        REFERENCES Appointments(AppointmentID) ON UPDATE CASCADE,
    IssueDate     DATE NOT NULL DEFAULT GETDATE(),
    TotalAmount   DECIMAL(10,2) NOT NULL CHECK (TotalAmount > 0),
    Status        VARCHAR(10) NOT NULL DEFAULT 'Unpaid'
        CHECK (Status IN ('Unpaid','Partial','Paid'))
);

CREATE TABLE Payments (
    PaymentID   INT IDENTITY PRIMARY KEY,
    InvoiceID   INT NOT NULL
        REFERENCES Invoices(InvoiceID) ON UPDATE CASCADE,
    Amount      DECIMAL(10,2) NOT NULL CHECK (Amount > 0),
    PaymentDate DATE NOT NULL DEFAULT GETDATE(),
    Method      VARCHAR(10) NOT NULL DEFAULT 'Cash'
        CHECK (Method IN ('Cash','Card','Insurance'))
);
GO
-- ========== 2) المحفزات (Triggers) ==========

-- لما ينصرف دوا ينقص المخزون
CREATE TRIGGER trg_Stock ON PrescriptionItems AFTER INSERT
AS
    UPDATE Medicines
    SET StockQuantity = StockQuantity -
        (SELECT SUM(Quantity) FROM inserted WHERE inserted.MedicineID = Medicines.MedicineID)
    WHERE MedicineID IN (SELECT MedicineID FROM inserted);
GO

-- لما ندفع تتغير حالة الفاتورة
CREATE TRIGGER trg_Invoice ON Payments AFTER INSERT
AS
    UPDATE Invoices
    SET Status = CASE
        WHEN (SELECT SUM(Amount) FROM Payments WHERE Payments.InvoiceID = Invoices.InvoiceID) >= TotalAmount
        THEN 'Paid' ELSE 'Partial' END
    WHERE InvoiceID IN (SELECT InvoiceID FROM inserted);
GO
-- ========== 3) البيانات ==========

-- Specialties
INSERT INTO Specialties (SpecialtyName, Description) VALUES
(N'طب عام', N'الفحص العام والأمراض الشائعة'),
(N'طب الأطفال', N'رعاية الأطفال'),
(N'القلب', N'أمراض القلب والشرايين'),
(N'الجلدية', N'أمراض الجلد'),
(N'العظام', N'العظام والمفاصل'),
(N'العيون', N'طب وجراحة العيون'),
(N'الأسنان', N'علاج وتجميل الأسنان'),
(N'النسائية والتوليد', N'صحة المرأة والحمل'),
(N'الأنف والأذن والحنجرة', N'أمراض الأنف والأذن'),
(N'الأعصاب', N'أمراض الجهاز العصبي');

-- Doctors
INSERT INTO Doctors (FirstName, LastName, Phone, Email, SpecialtyID, ConsultationFee, HireDate) VALUES
(N'أحمد', N'النجار', '0599000101', 'doctor1@clinic.example', 1, 50.00, '2019-02-02'),
(N'سارة', N'الخطيب', '0599000102', 'doctor2@clinic.example', 2, 70.00, '2020-03-03'),
(N'محمود', N'عوض', '0599000103', 'doctor3@clinic.example', 3, 120.00, '2021-04-04'),
(N'ليلى', N'حمدان', '0599000104', 'doctor4@clinic.example', 4, 80.00, '2022-05-05'),
(N'خالد', N'الشوا', '0599000105', 'doctor5@clinic.example', 5, 100.00, '2023-06-06'),
(N'رنا', N'مقداد', '0599000106', 'doctor6@clinic.example', 6, 90.00, '2018-07-07'),
(N'يوسف', N'العكلوك', '0599000107', 'doctor7@clinic.example', 7, 60.00, '2019-08-08'),
(N'هبة', N'أبو ندى', '0599000108', 'doctor8@clinic.example', 8, 100.00, '2020-09-09'),
(N'إياد', N'البيطار', '0599000109', 'doctor9@clinic.example', 9, 80.00, '2021-10-10'),
(N'نور', N'الحلو', '0599000110', 'doctor10@clinic.example', 10, 130.00, '2022-11-11'),
(N'سامي', N'زقوت', '0599000111', 'doctor11@clinic.example', 1, 40.00, '2023-12-12'),
(N'دينا', N'الأغا', '0599000112', 'doctor12@clinic.example', 3, 110.00, '2018-01-13');

-- DoctorSchedules
INSERT INTO DoctorSchedules (DoctorID, WeekDayNo, StartTime, EndTime) VALUES
(1, 1, '08:00', '14:00'),
(1, 2, '08:00', '14:00'),
(1, 3, '08:00', '14:00'),
(1, 4, '08:00', '14:00'),
(1, 5, '08:00', '14:00'),
(2, 1, '08:00', '14:00'),
(2, 2, '08:00', '14:00'),
(2, 3, '08:00', '14:00'),
(2, 4, '08:00', '14:00'),
(2, 5, '08:00', '14:00'),
(3, 1, '08:00', '14:00'),
(3, 2, '08:00', '14:00'),
(3, 3, '08:00', '14:00'),
(3, 4, '08:00', '14:00'),
(3, 5, '08:00', '14:00'),
(4, 1, '08:00', '14:00'),
(4, 2, '08:00', '14:00'),
(4, 3, '08:00', '14:00'),
(4, 4, '08:00', '14:00'),
(4, 5, '08:00', '14:00'),
(5, 1, '08:00', '14:00'),
(5, 2, '08:00', '14:00'),
(5, 3, '08:00', '14:00'),
(5, 4, '08:00', '14:00'),
(5, 5, '08:00', '14:00'),
(6, 1, '08:00', '14:00'),
(6, 2, '08:00', '14:00'),
(6, 3, '08:00', '14:00'),
(6, 4, '08:00', '14:00'),
(6, 5, '08:00', '14:00'),
(7, 1, '08:00', '14:00'),
(7, 2, '08:00', '14:00'),
(7, 3, '08:00', '14:00'),
(7, 4, '08:00', '14:00'),
(7, 5, '08:00', '14:00'),
(8, 1, '08:00', '14:00'),
(8, 2, '08:00', '14:00'),
(8, 3, '08:00', '14:00'),
(8, 4, '08:00', '14:00'),
(8, 5, '08:00', '14:00'),
(9, 1, '08:00', '14:00'),
(9, 2, '08:00', '14:00'),
(9, 3, '08:00', '14:00'),
(9, 4, '08:00', '14:00'),
(9, 5, '08:00', '14:00'),
(10, 1, '08:00', '14:00'),
(10, 2, '08:00', '14:00'),
(10, 3, '08:00', '14:00'),
(10, 4, '08:00', '14:00'),
(10, 5, '08:00', '14:00'),
(11, 1, '08:00', '14:00'),
(11, 2, '08:00', '14:00'),
(11, 3, '08:00', '14:00'),
(11, 4, '08:00', '14:00'),
(11, 5, '08:00', '14:00'),
(12, 1, '08:00', '14:00'),
(12, 2, '08:00', '14:00'),
(12, 3, '08:00', '14:00'),
(12, 4, '08:00', '14:00'),
(12, 5, '08:00', '14:00');

-- Patients
INSERT INTO Patients (NationalID, FirstName, LastName, Gender, BirthDate, Phone, City, BloodType, RegistrationDate) VALUES
('400100137', N'محمد', N'عبد الله', 'M', '1985-03-12', '0597100201', N'غزة', 'A+', '2026-02-03'),
('400100274', N'فاطمة', N'حسن', 'F', '1992-07-25', '0597100202', N'خان يونس', 'O+', '2026-03-04'),
('400100411', N'عمر', N'سالم', 'M', '2016-01-09', '0597100203', N'رفح', 'B+', '2026-04-05'),
('400100548', N'مريم', N'يوسف', 'F', '1978-11-30', '0597100204', N'غزة', 'AB+', '2026-05-06'),
('400100685', N'علي', N'إبراهيم', 'M', '2001-05-17', '0597100205', N'دير البلح', 'O-', '2026-06-07'),
('400100822', N'آية', N'ناصر', 'F', '2019-09-02', '0597100206', N'غزة', 'A-', '2026-07-08'),
('400100959', N'حسام', N'قاسم', 'M', '1965-02-20', '0597100207', N'جباليا', 'B-', '2026-08-09'),
('400101096', N'شهد', N'مصطفى', 'F', '1999-12-05', '0597100208', N'النصيرات', 'O+', '2026-09-10'),
('400101233', N'كريم', N'صالح', 'M', '1990-06-14', '0597100209', N'غزة', 'A+', '2026-01-11'),
('400101370', N'رغد', N'عيسى', 'F', '1988-04-08', '0597100210', N'خان يونس', 'B+', '2026-02-12'),
('400101507', N'بلال', N'حماد', 'M', '1973-08-22', '0597100211', N'رفح', 'O+', '2026-03-13'),
('400101644', N'سلمى', N'درويش', 'F', '2012-10-11', '0597100212', N'غزة', 'A+', '2026-04-14'),
('400101781', N'زياد', N'مراد', 'M', '1958-01-03', '0597100213', N'دير البلح', 'AB-', '2026-05-15'),
('400101918', N'تالا', N'رضوان', 'F', '1995-03-28', '0597100214', N'جباليا', NULL, '2026-06-16'),
('400102055', N'أنس', N'فارس', 'M', '2007-07-07', '0597100215', N'غزة', 'O+', '2026-07-17');

-- Appointments
INSERT INTO Appointments (PatientID, DoctorID, AppointmentDate, StartTime, Status, Reason) VALUES
(1, 1, '2026-10-04', '08:00', 'Completed', N'ألم في الرأس'),
(2, 8, '2026-10-05', '09:00', 'Completed', N'متابعة حمل'),
(3, 2, '2026-10-06', '08:30', 'Completed', N'ارتفاع حرارة'),
(4, 3, '2026-10-07', '10:00', 'Completed', N'ألم في الصدر'),
(5, 5, '2026-10-11', '11:00', 'Completed', N'ألم في الركبة'),
(6, 2, '2026-10-12', '08:00', 'Completed', N'سعال'),
(7, 3, '2026-10-13', '09:30', 'Completed', N'ضغط الدم'),
(8, 4, '2026-10-14', '12:00', 'Completed', N'حساسية جلدية'),
(9, 7, '2026-10-18', '10:30', 'Completed', N'ألم أسنان'),
(10, 3, '2026-10-19', '08:00', 'Completed', N'خفقان'),
(11, 3, '2026-10-25', '11:30', 'Completed', N'فحص دوري'),
(12, 2, '2026-10-26', '13:00', 'Completed', N'ألم في البطن'),
(13, 3, '2026-11-01', '09:00', 'Completed', N'متابعة القلب'),
(1, 3, '2026-11-03', '10:30', 'Completed', N'متابعة'),
(14, 6, '2026-11-08', '08:30', 'Completed', N'ضعف نظر'),
(15, 9, '2026-11-10', '12:30', 'Completed', N'التهاب لوز'),
(4, 3, '2026-11-15', '10:00', 'Completed', N'متابعة'),
(7, 10, '2026-11-17', '09:00', 'Completed', N'صداع نصفي'),
(2, 8, '2026-11-22', '09:00', 'Cancelled', N'متابعة حمل'),
(5, 5, '2026-11-24', '11:00', 'Completed', N'متابعة الركبة'),
(9, 1, '2027-01-03', '08:00', 'Scheduled', N'فحص عام'),
(3, 2, '2027-01-03', '09:00', 'Scheduled', N'تطعيم'),
(8, 4, '2027-01-04', '12:00', 'Scheduled', N'متابعة'),
(10, 3, '2027-01-05', '08:00', 'Scheduled', N'متابعة'),
(12, 2, '2027-01-05', '10:00', 'Cancelled', N'فحص'),
(6, 11, '2027-01-06', '09:30', 'Scheduled', N'رشح');

-- Visits
INSERT INTO Visits (AppointmentID, Diagnosis, Notes) VALUES
(1, N'صداع توتري', N'مراجعة بعد أسبوعين'),
(2, N'حمل سليم في الشهر الخامس', NULL),
(3, N'التهاب فيروسي', NULL),
(4, N'ذبحة صدرية مستقرة', N'مراجعة بعد أسبوعين'),
(5, N'التهاب مفصل الركبة', NULL),
(6, N'التهاب قصبات', NULL),
(7, N'ارتفاع ضغط الدم', N'مراجعة بعد أسبوعين'),
(8, N'إكزيما', NULL),
(9, N'تسوس وعصب ملتهب', NULL),
(10, N'تسارع نبض', N'مراجعة بعد أسبوعين'),
(11, N'القلب سليم', NULL),
(12, N'التهاب معوي', NULL),
(13, N'قصور في الشريان التاجي', N'مراجعة بعد أسبوعين'),
(14, N'تحسن ملحوظ', NULL),
(15, N'قصر نظر', NULL),
(16, N'التهاب لوزتين حاد', N'مراجعة بعد أسبوعين'),
(17, N'استقرار الحالة', NULL),
(18, N'شقيقة', NULL),
(20, N'تحسن الركبة', N'مراجعة بعد أسبوعين');

-- Medicines
INSERT INTO Medicines (MedicineName, UnitPrice, StockQuantity) VALUES
(N'باراسيتامول 500mg', 5.00, 200),
(N'أموكسيسيلين 500mg', 12.00, 150),
(N'إيبوبروفين 400mg', 8.00, 120),
(N'أسبرين 81mg', 6.00, 180),
(N'أتورفاستاتين 20mg', 25.00, 90),
(N'أملوديبين 5mg', 18.00, 100),
(N'شراب سعال للأطفال', 15.00, 60),
(N'كريم هيدروكورتيزون', 14.00, 40),
(N'أوميبرازول 20mg', 16.00, 80),
(N'قطرة عين مرطبة', 20.00, 50),
(N'حديد وفوليك أسيد', 22.00, 70),
(N'سوماتريبتان 50mg', 30.00, 30);

-- Prescriptions
INSERT INTO Prescriptions (VisitID, IssueDate) VALUES
(1, '2026-10-04'),
(2, '2026-10-05'),
(3, '2026-10-06'),
(4, '2026-10-07'),
(5, '2026-10-11'),
(6, '2026-10-12'),
(7, '2026-10-13'),
(8, '2026-10-14'),
(9, '2026-10-18'),
(12, '2026-10-26'),
(13, '2026-11-01'),
(16, '2026-11-10'),
(18, '2026-11-17');

-- PrescriptionItems
INSERT INTO PrescriptionItems (PrescriptionID, MedicineID, Quantity, Dosage) VALUES
(1, 1, 2, N'حبة كل 8 ساعات'),
(2, 11, 1, N'حبة يومياً'),
(3, 1, 1, N'حبة عند اللزوم'),
(3, 7, 1, N'5 مل ثلاث مرات'),
(4, 4, 2, N'حبة يومياً'),
(4, 5, 1, N'حبة مساءً'),
(5, 3, 2, N'حبة بعد الأكل'),
(6, 7, 2, N'5 مل ثلاث مرات'),
(6, 2, 1, N'حبة كل 8 ساعات'),
(7, 6, 3, N'حبة صباحاً'),
(8, 8, 1, N'دهن مرتين يومياً'),
(9, 2, 1, N'حبة كل 8 ساعات'),
(9, 3, 1, N'حبة عند الألم'),
(10, 9, 1, N'حبة قبل الفطور'),
(11, 4, 3, N'حبة يومياً'),
(11, 5, 2, N'حبة مساءً'),
(12, 2, 2, N'حبة كل 8 ساعات'),
(12, 1, 1, N'عند الحرارة'),
(13, 12, 1, N'عند النوبة');

-- Invoices
INSERT INTO Invoices (AppointmentID, IssueDate, TotalAmount) VALUES
(1, '2026-10-04', 60.00),
(2, '2026-10-05', 122.00),
(3, '2026-10-06', 90.00),
(4, '2026-10-07', 157.00),
(5, '2026-10-11', 116.00),
(6, '2026-10-12', 112.00),
(7, '2026-10-13', 174.00),
(8, '2026-10-14', 94.00),
(9, '2026-10-18', 80.00),
(10, '2026-10-19', 120.00),
(11, '2026-10-25', 120.00),
(12, '2026-10-26', 86.00),
(13, '2026-11-01', 188.00),
(14, '2026-11-03', 120.00),
(15, '2026-11-08', 90.00),
(16, '2026-11-10', 109.00),
(17, '2026-11-15', 120.00),
(18, '2026-11-17', 160.00),
(20, '2026-11-24', 100.00);

-- Payments
INSERT INTO Payments (InvoiceID, Amount, PaymentDate, Method) VALUES
(1, 60.00, '2026-10-04', 'Card'),
(2, 122.00, '2026-10-05', 'Insurance'),
(3, 90.00, '2026-10-06', 'Cash'),
(4, 78.00, '2026-10-07', 'Card'),
(5, 116.00, '2026-10-11', 'Insurance'),
(6, 112.00, '2026-10-12', 'Cash'),
(7, 174.00, '2026-10-13', 'Card'),
(9, 80.00, '2026-10-18', 'Cash'),
(10, 120.00, '2026-10-19', 'Card'),
(11, 120.00, '2026-10-25', 'Insurance'),
(12, 86.00, '2026-10-26', 'Cash'),
(13, 94.00, '2026-11-01', 'Card'),
(14, 120.00, '2026-11-03', 'Insurance'),
(16, 109.00, '2026-11-10', 'Card'),
(18, 160.00, '2026-11-17', 'Cash'),
(19, 100.00, '2026-11-24', 'Card');
GO

-- ========== 4) العروض والفهرس ==========

CREATE VIEW v_Schedule AS
SELECT d.FirstName AS Doctor, p.FirstName AS Patient, a.AppointmentDate, a.StartTime, a.Status
FROM Appointments a
JOIN Doctors d  ON a.DoctorID = d.DoctorID
JOIN Patients p ON a.PatientID = p.PatientID;
GO

CREATE VIEW v_Invoices AS
SELECT i.InvoiceID, i.TotalAmount,
       ISNULL(SUM(y.Amount), 0) AS Paid,
       i.TotalAmount - ISNULL(SUM(y.Amount), 0) AS Remaining
FROM Invoices i
LEFT JOIN Payments y ON i.InvoiceID = y.InvoiceID
GROUP BY i.InvoiceID, i.TotalAmount;
GO

-- فهرس على تاريخ الموعد لأنه أكثر شي بنبحث فيه
CREATE INDEX IX_AppointmentDate ON Appointments (AppointmentDate);
GO

-- ========== 5) الإجراء المخزن ==========

CREATE PROCEDURE BookAppointment
    @PatientID INT, @DoctorID INT, @Date DATE, @Time TIME(0)
AS
    IF EXISTS (SELECT * FROM Appointments
               WHERE DoctorID = @DoctorID AND AppointmentDate = @Date
                 AND Status <> 'Cancelled'
                 AND ABS(DATEDIFF(MINUTE, StartTime, @Time)) < 30)
        PRINT N'الدكتور عنده موعد بهذا الوقت';
    ELSE
        INSERT INTO Appointments (PatientID, DoctorID, AppointmentDate, StartTime)
        VALUES (@PatientID, @DoctorID, @Date, @Time);
GO

EXEC BookAppointment 14, 6, '2027-01-10', '10:00';   -- ينحجز
EXEC BookAppointment 2, 6, '2027-01-10', '10:15';    -- يرفض
GO

-- ========== 6) الاستعلامات ==========

-- JOIN 1: المريض والطبيب لكل موعد
SELECT p.FirstName AS Patient, d.FirstName AS Doctor, a.AppointmentDate
FROM Appointments a
JOIN Patients p ON a.PatientID = p.PatientID
JOIN Doctors d  ON a.DoctorID = d.DoctorID;

-- JOIN 2: كل الأطباء حتى اللي ما عندهم مواعيد
SELECT d.FirstName, a.AppointmentDate
FROM Doctors d
LEFT JOIN Appointments a ON d.DoctorID = a.DoctorID;

-- JOIN 3: كل طبيب وتخصصه
SELECT d.FirstName, d.LastName, s.SpecialtyName
FROM Doctors d
JOIN Specialties s ON d.SpecialtyID = s.SpecialtyID;

-- تجميع 1: عدد المواعيد لكل طبيب
SELECT DoctorID, COUNT(*) AS Total
FROM Appointments
GROUP BY DoctorID;

-- تجميع 2: مجموع المدفوع لكل فاتورة
SELECT InvoiceID, SUM(Amount) AS TotalPaid
FROM Payments
GROUP BY InvoiceID;

-- تجميع 3: الأطباء اللي عندهم أكثر من 5 مواعيد
SELECT DoctorID, COUNT(*) AS Total
FROM Appointments
GROUP BY DoctorID
HAVING COUNT(*) > 5;

-- استعلام فرعي 1: الأطباء اللي ما عندهم ولا موعد
SELECT FirstName, LastName FROM Doctors
WHERE DoctorID NOT IN (SELECT DoctorID FROM Appointments);

-- استعلام فرعي 2: الأدوية الأغلى من المعدل
SELECT MedicineName, UnitPrice FROM Medicines
WHERE UnitPrice > (SELECT AVG(UnitPrice) FROM Medicines);
GO

-- ========== 7) المعاملة (Transaction) ==========

-- حجز موعد مع فاتورته: يا الاثنين يا ولا واحد
BEGIN TRANSACTION;
    INSERT INTO Appointments (PatientID, DoctorID, AppointmentDate, StartTime)
    VALUES (11, 1, '2027-01-11', '09:00');
    INSERT INTO Invoices (AppointmentID, TotalAmount)
    VALUES (SCOPE_IDENTITY(), 50);
COMMIT;

-- مثال تراجع
BEGIN TRANSACTION;
    UPDATE Medicines SET UnitPrice = UnitPrice * 2;
ROLLBACK;
GO

-- ========== 8) الصلاحيات ==========

CREATE USER reception WITHOUT LOGIN;
GRANT SELECT, INSERT ON Appointments TO reception;
GRANT SELECT, INSERT ON Patients TO reception;
DENY DELETE ON Invoices TO reception;
REVOKE INSERT ON Patients FROM reception;
GO
