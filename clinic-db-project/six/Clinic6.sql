-- مشروع قاعدة بيانات عيادة (6 جداول)
-- شغل الملف كله مرة واحدة

USE master;
GO
DROP DATABASE IF EXISTS Clinic6;
GO
CREATE DATABASE Clinic6;
GO
USE Clinic6;
GO

-- ========== 1) الجداول ==========

CREATE TABLE Patients (
    PatientID INT IDENTITY PRIMARY KEY,
    NationalID CHAR(9) NOT NULL UNIQUE,
    FirstName NVARCHAR(40) NOT NULL,
    LastName  NVARCHAR(40) NOT NULL,
    Gender    CHAR(1) NOT NULL CHECK (Gender IN ('M','F')),
    BirthDate DATE NOT NULL,
    Phone     VARCHAR(15) NOT NULL UNIQUE,
    City      NVARCHAR(40),
    BloodType VARCHAR(3),
    RegistrationDate DATE NOT NULL DEFAULT GETDATE()
);

CREATE TABLE Doctors (
    DoctorID  INT IDENTITY PRIMARY KEY,
    FirstName NVARCHAR(40) NOT NULL,
    LastName  NVARCHAR(40) NOT NULL,
    Phone     VARCHAR(15) NOT NULL UNIQUE,
    Email     VARCHAR(100) NOT NULL UNIQUE,
    Specialty NVARCHAR(60) NOT NULL,
    Fee       DECIMAL(8,2) NOT NULL CHECK (Fee > 0),
    HireDate  DATE NOT NULL DEFAULT GETDATE()
);

CREATE TABLE Appointments (
    AppointmentID INT IDENTITY PRIMARY KEY,
    PatientID INT NOT NULL REFERENCES Patients(PatientID) ON UPDATE CASCADE,
    DoctorID  INT NOT NULL REFERENCES Doctors(DoctorID) ON UPDATE CASCADE,
    AppointmentDate DATE NOT NULL,
    StartTime TIME(0) NOT NULL,
    Status    VARCHAR(10) NOT NULL DEFAULT 'Scheduled'
              CHECK (Status IN ('Scheduled','Completed','Cancelled')),
    Reason    NVARCHAR(200),
    Diagnosis NVARCHAR(200)
);

CREATE TABLE Medicines (
    MedicineID    INT IDENTITY PRIMARY KEY,
    MedicineName  NVARCHAR(80) NOT NULL UNIQUE,
    UnitPrice     DECIMAL(8,2) NOT NULL CHECK (UnitPrice > 0),
    StockQuantity INT NOT NULL DEFAULT 0 CHECK (StockQuantity >= 0)
);

CREATE TABLE Prescriptions (
    AppointmentID INT NOT NULL
        REFERENCES Appointments(AppointmentID) ON DELETE CASCADE ON UPDATE CASCADE,
    MedicineID INT NOT NULL REFERENCES Medicines(MedicineID) ON UPDATE CASCADE,
    Quantity   INT NOT NULL CHECK (Quantity > 0),
    Dosage     NVARCHAR(100) NOT NULL,
    PRIMARY KEY (AppointmentID, MedicineID)
);

CREATE TABLE Invoices (
    InvoiceID INT IDENTITY PRIMARY KEY,
    AppointmentID INT NOT NULL UNIQUE
        REFERENCES Appointments(AppointmentID) ON UPDATE CASCADE,
    IssueDate   DATE NOT NULL DEFAULT GETDATE(),
    TotalAmount DECIMAL(10,2) NOT NULL CHECK (TotalAmount > 0),
    Status      VARCHAR(10) NOT NULL DEFAULT 'Unpaid' CHECK (Status IN ('Unpaid','Paid'))
);
GO

-- ========== 2) المحفز: صرف الدوا بينقص المخزون ==========

CREATE TRIGGER trg_Stock ON Prescriptions AFTER INSERT
AS
    UPDATE Medicines
    SET StockQuantity = StockQuantity -
        (SELECT SUM(Quantity) FROM inserted WHERE inserted.MedicineID = Medicines.MedicineID)
    WHERE MedicineID IN (SELECT MedicineID FROM inserted);
GO

-- ========== 3) البيانات ==========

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

INSERT INTO Doctors (FirstName, LastName, Phone, Email, Specialty, Fee, HireDate) VALUES
(N'أحمد', N'النجار', '0599000101', 'doctor1@clinic.example', N'طب عام', 50.00, '2019-02-02'),
(N'سارة', N'الخطيب', '0599000102', 'doctor2@clinic.example', N'طب الأطفال', 70.00, '2020-03-03'),
(N'محمود', N'عوض', '0599000103', 'doctor3@clinic.example', N'القلب', 120.00, '2021-04-04'),
(N'ليلى', N'حمدان', '0599000104', 'doctor4@clinic.example', N'الجلدية', 80.00, '2022-05-05'),
(N'خالد', N'الشوا', '0599000105', 'doctor5@clinic.example', N'العظام', 100.00, '2023-06-06'),
(N'رنا', N'مقداد', '0599000106', 'doctor6@clinic.example', N'العيون', 90.00, '2018-07-07'),
(N'يوسف', N'العكلوك', '0599000107', 'doctor7@clinic.example', N'الأسنان', 60.00, '2019-08-08'),
(N'هبة', N'أبو ندى', '0599000108', 'doctor8@clinic.example', N'النسائية والتوليد', 100.00, '2020-09-09'),
(N'إياد', N'البيطار', '0599000109', 'doctor9@clinic.example', N'الأنف والأذن والحنجرة', 80.00, '2021-10-10'),
(N'نور', N'الحلو', '0599000110', 'doctor10@clinic.example', N'الأعصاب', 130.00, '2022-11-11'),
(N'سامي', N'زقوت', '0599000111', 'doctor11@clinic.example', N'طب عام', 40.00, '2023-12-12'),
(N'دينا', N'الأغا', '0599000112', 'doctor12@clinic.example', N'القلب', 110.00, '2018-01-13');

INSERT INTO Appointments (PatientID, DoctorID, AppointmentDate, StartTime, Status, Reason, Diagnosis) VALUES
(1, 1, '2026-10-04', '08:00', 'Completed', N'ألم في الرأس', N'صداع توتري'),
(2, 8, '2026-10-05', '09:00', 'Completed', N'متابعة حمل', N'حمل سليم في الشهر الخامس'),
(3, 2, '2026-10-06', '08:30', 'Completed', N'ارتفاع حرارة', N'التهاب فيروسي'),
(4, 3, '2026-10-07', '10:00', 'Completed', N'ألم في الصدر', N'ذبحة صدرية مستقرة'),
(5, 5, '2026-10-11', '11:00', 'Completed', N'ألم في الركبة', N'التهاب مفصل الركبة'),
(6, 2, '2026-10-12', '08:00', 'Completed', N'سعال', N'التهاب قصبات'),
(7, 3, '2026-10-13', '09:30', 'Completed', N'ضغط الدم', N'ارتفاع ضغط الدم'),
(8, 4, '2026-10-14', '12:00', 'Completed', N'حساسية جلدية', N'إكزيما'),
(9, 7, '2026-10-18', '10:30', 'Completed', N'ألم أسنان', N'تسوس وعصب ملتهب'),
(10, 3, '2026-10-19', '08:00', 'Completed', N'خفقان', N'تسارع نبض'),
(11, 3, '2026-10-25', '11:30', 'Completed', N'فحص دوري', N'القلب سليم'),
(12, 2, '2026-10-26', '13:00', 'Completed', N'ألم في البطن', N'التهاب معوي'),
(13, 3, '2026-11-01', '09:00', 'Completed', N'متابعة القلب', N'قصور في الشريان التاجي'),
(1, 3, '2026-11-03', '10:30', 'Completed', N'متابعة', N'تحسن ملحوظ'),
(14, 6, '2026-11-08', '08:30', 'Completed', N'ضعف نظر', N'قصر نظر'),
(15, 9, '2026-11-10', '12:30', 'Completed', N'التهاب لوز', N'التهاب لوزتين حاد'),
(4, 3, '2026-11-15', '10:00', 'Completed', N'متابعة', N'استقرار الحالة'),
(7, 10, '2026-11-17', '09:00', 'Completed', N'صداع نصفي', N'شقيقة'),
(2, 8, '2026-11-22', '09:00', 'Cancelled', N'متابعة حمل', NULL),
(5, 5, '2026-11-24', '11:00', 'Completed', N'متابعة الركبة', N'تحسن الركبة'),
(9, 1, '2027-01-03', '08:00', 'Scheduled', N'فحص عام', NULL),
(3, 2, '2027-01-03', '09:00', 'Scheduled', N'تطعيم', NULL),
(8, 4, '2027-01-04', '12:00', 'Scheduled', N'متابعة', NULL),
(10, 3, '2027-01-05', '08:00', 'Scheduled', N'متابعة', NULL),
(12, 2, '2027-01-05', '10:00', 'Cancelled', N'فحص', NULL),
(6, 11, '2027-01-06', '09:30', 'Scheduled', N'رشح', NULL);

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

INSERT INTO Prescriptions (AppointmentID, MedicineID, Quantity, Dosage) VALUES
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
(12, 9, 1, N'حبة قبل الفطور'),
(13, 4, 3, N'حبة يومياً'),
(13, 5, 2, N'حبة مساءً'),
(16, 2, 2, N'حبة كل 8 ساعات'),
(16, 1, 1, N'عند الحرارة'),
(18, 12, 1, N'عند النوبة');

INSERT INTO Invoices (AppointmentID, IssueDate, TotalAmount, Status) VALUES
(1, '2026-10-04', 60.00, 'Paid'),
(2, '2026-10-05', 122.00, 'Paid'),
(3, '2026-10-06', 90.00, 'Paid'),
(4, '2026-10-07', 157.00, 'Unpaid'),
(5, '2026-10-11', 116.00, 'Paid'),
(6, '2026-10-12', 112.00, 'Paid'),
(7, '2026-10-13', 174.00, 'Paid'),
(8, '2026-10-14', 94.00, 'Unpaid'),
(9, '2026-10-18', 80.00, 'Paid'),
(10, '2026-10-19', 120.00, 'Paid'),
(11, '2026-10-25', 120.00, 'Paid'),
(12, '2026-10-26', 86.00, 'Paid'),
(13, '2026-11-01', 188.00, 'Unpaid'),
(14, '2026-11-03', 120.00, 'Paid'),
(15, '2026-11-08', 90.00, 'Unpaid'),
(16, '2026-11-10', 109.00, 'Paid'),
(17, '2026-11-15', 120.00, 'Unpaid'),
(18, '2026-11-17', 160.00, 'Paid'),
(20, '2026-11-24', 100.00, 'Paid');
GO

-- ========== 4) العروض ==========

CREATE VIEW v_Schedule AS
SELECT d.FirstName AS Doctor, p.FirstName AS Patient, a.AppointmentDate, a.StartTime, a.Status
FROM Appointments a
JOIN Doctors d  ON a.DoctorID = d.DoctorID
JOIN Patients p ON a.PatientID = p.PatientID;
GO

CREATE VIEW v_Unpaid AS
SELECT p.FirstName, p.LastName, i.TotalAmount
FROM Invoices i
JOIN Appointments a ON i.AppointmentID = a.AppointmentID
JOIN Patients p ON a.PatientID = p.PatientID
WHERE i.Status = 'Unpaid';
GO

-- ========== 5) الفهرس: البحث بالتاريخ أكثر شي متكرر ==========

CREATE INDEX IX_AppointmentDate ON Appointments (AppointmentDate);
GO

-- ========== 6) الإجراء المخزن: حجز موعد ==========

CREATE PROCEDURE BookAppointment
    @PatientID INT, @DoctorID INT, @Date DATE, @Time TIME(0)
AS
    IF EXISTS (SELECT * FROM Appointments
               WHERE DoctorID = @DoctorID AND AppointmentDate = @Date
                 AND StartTime = @Time AND Status <> 'Cancelled')
        PRINT N'الوقت محجوز';
    ELSE
        INSERT INTO Appointments (PatientID, DoctorID, AppointmentDate, StartTime)
        VALUES (@PatientID, @DoctorID, @Date, @Time);
GO

EXEC BookAppointment 14, 6, '2027-01-10', '10:00';   -- ينحجز
EXEC BookAppointment 2, 6, '2027-01-10', '10:00';    -- يرفض
GO

-- ========== 7) الاستعلامات ==========

-- JOIN 1: المريض والطبيب لكل موعد
SELECT p.FirstName AS Patient, d.FirstName AS Doctor, a.AppointmentDate
FROM Appointments a
JOIN Patients p ON a.PatientID = p.PatientID
JOIN Doctors d  ON a.DoctorID = d.DoctorID;

-- JOIN 2: كل الأطباء حتى اللي ما عندهم مواعيد
SELECT d.FirstName, a.AppointmentDate
FROM Doctors d
LEFT JOIN Appointments a ON d.DoctorID = a.DoctorID;

-- JOIN 3: الأدوية المصروفة بكل موعد
SELECT r.AppointmentID, m.MedicineName, r.Quantity
FROM Prescriptions r
JOIN Medicines m ON r.MedicineID = m.MedicineID;

-- تجميع 1: عدد المواعيد لكل طبيب
SELECT DoctorID, COUNT(*) AS Total
FROM Appointments
GROUP BY DoctorID;

-- تجميع 2: مجموع الفواتير حسب الحالة
SELECT Status, SUM(TotalAmount) AS Total
FROM Invoices
GROUP BY Status;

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

-- ========== 8) المعاملة: موعد وفاتورته مع بعض ==========

BEGIN TRANSACTION;
    INSERT INTO Appointments (PatientID, DoctorID, AppointmentDate, StartTime)
    VALUES (11, 1, '2027-01-11', '09:00');
    INSERT INTO Invoices (AppointmentID, TotalAmount)
    VALUES (SCOPE_IDENTITY(), 50);
COMMIT;
GO

-- ========== 9) الصلاحيات ==========

CREATE USER reception WITHOUT LOGIN;
GRANT SELECT, INSERT ON Appointments TO reception;
GRANT SELECT ON Patients TO reception;
DENY DELETE ON Invoices TO reception;
REVOKE INSERT ON Appointments FROM reception;
GO
