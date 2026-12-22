/* =====================================================================
   مشروع: نظام إدارة العيادات والمواعيد الطبية  (ClinicDB)
   الملف 01: إنشاء قاعدة البيانات والجداول والقيود (DDL)
   النظام: Microsoft SQL Server 2019 أو أحدث
   ترتيب التشغيل: 01 ثم 02 ثم 03 ثم 04 ثم 05
   تنبيه: هذا الملف يحذف ClinicDB إن كانت موجودة ويبنيها من جديد
   ===================================================================== */
USE master;
GO
IF DB_ID('ClinicDB') IS NOT NULL
BEGIN
    ALTER DATABASE ClinicDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE ClinicDB;
END
GO
CREATE DATABASE ClinicDB;
GO
USE ClinicDB;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- 1) التخصصات الطبية
CREATE TABLE Specialties (
    SpecialtyID   INT IDENTITY(1,1) CONSTRAINT PK_Specialties PRIMARY KEY,
    SpecialtyName NVARCHAR(60)  NOT NULL CONSTRAINT UQ_Specialties_Name UNIQUE,
    Description   NVARCHAR(200) NULL
);

-- 2) الأطباء (كل طبيب يتبع تخصصاً واحداً)
CREATE TABLE Doctors (
    DoctorID        INT IDENTITY(1,1) CONSTRAINT PK_Doctors PRIMARY KEY,
    FirstName       NVARCHAR(40)  NOT NULL,
    LastName        NVARCHAR(40)  NOT NULL,
    Phone           VARCHAR(15)   NOT NULL CONSTRAINT UQ_Doctors_Phone UNIQUE,
    Email           VARCHAR(100)  NOT NULL CONSTRAINT UQ_Doctors_Email UNIQUE,
    SpecialtyID     INT           NOT NULL,
    ConsultationFee DECIMAL(8,2)  NOT NULL CONSTRAINT CK_Doctors_Fee CHECK (ConsultationFee > 0),
    HireDate        DATE          NOT NULL CONSTRAINT DF_Doctors_HireDate DEFAULT (CAST(GETDATE() AS DATE)),
    IsActive        BIT           NOT NULL CONSTRAINT DF_Doctors_IsActive DEFAULT (1),
    CONSTRAINT FK_Doctors_Specialties FOREIGN KEY (SpecialtyID)
        REFERENCES Specialties(SpecialtyID) ON DELETE NO ACTION ON UPDATE CASCADE
);

-- 3) أوقات دوام الأطباء الأسبوعية (1 = الأحد ... 7 = السبت)
CREATE TABLE DoctorSchedules (
    ScheduleID INT IDENTITY(1,1) CONSTRAINT PK_DoctorSchedules PRIMARY KEY,
    DoctorID   INT     NOT NULL,
    WeekDayNo  TINYINT NOT NULL CONSTRAINT CK_Schedules_Day CHECK (WeekDayNo BETWEEN 1 AND 7),
    StartTime  TIME(0) NOT NULL,
    EndTime    TIME(0) NOT NULL,
    CONSTRAINT CK_Schedules_Time CHECK (EndTime > StartTime),
    CONSTRAINT UQ_Schedules_DoctorDay UNIQUE (DoctorID, WeekDayNo),
    CONSTRAINT FK_Schedules_Doctors FOREIGN KEY (DoctorID)
        REFERENCES Doctors(DoctorID) ON DELETE CASCADE ON UPDATE CASCADE
);

-- 4) المرضى
CREATE TABLE Patients (
    PatientID        INT IDENTITY(1,1) CONSTRAINT PK_Patients PRIMARY KEY,
    NationalID       CHAR(9)       NOT NULL CONSTRAINT UQ_Patients_NationalID UNIQUE,
    FirstName        NVARCHAR(40)  NOT NULL,
    LastName         NVARCHAR(40)  NOT NULL,
    Gender           CHAR(1)       NOT NULL CONSTRAINT CK_Patients_Gender CHECK (Gender IN ('M','F')),
    BirthDate        DATE          NOT NULL CONSTRAINT CK_Patients_BirthDate CHECK (BirthDate <= CAST(GETDATE() AS DATE)),
    Phone            VARCHAR(15)   NOT NULL CONSTRAINT UQ_Patients_Phone UNIQUE,
    City             NVARCHAR(40)  NULL,
    BloodType        VARCHAR(3)    NULL CONSTRAINT CK_Patients_Blood
                                   CHECK (BloodType IN ('A+','A-','B+','B-','AB+','AB-','O+','O-')),
    RegistrationDate DATE          NOT NULL CONSTRAINT DF_Patients_RegDate DEFAULT (CAST(GETDATE() AS DATE))
);

-- 5) المواعيد (مريض واحد مع طبيب واحد، مدة الموعد 30 دقيقة)
CREATE TABLE Appointments (
    AppointmentID   INT IDENTITY(1,1) CONSTRAINT PK_Appointments PRIMARY KEY,
    PatientID       INT           NOT NULL,
    DoctorID        INT           NOT NULL,
    AppointmentDate DATE          NOT NULL,
    StartTime       TIME(0)       NOT NULL,
    Status          VARCHAR(10)   NOT NULL CONSTRAINT DF_Appointments_Status DEFAULT ('Scheduled')
                                  CONSTRAINT CK_Appointments_Status
                                  CHECK (Status IN ('Scheduled','Completed','Cancelled')),
    Reason          NVARCHAR(200) NULL,
    CreatedAt       DATETIME2(0)  NOT NULL CONSTRAINT DF_Appointments_CreatedAt DEFAULT (SYSDATETIME()),
    CONSTRAINT FK_Appointments_Patients FOREIGN KEY (PatientID)
        REFERENCES Patients(PatientID) ON DELETE NO ACTION ON UPDATE CASCADE,
    CONSTRAINT FK_Appointments_Doctors FOREIGN KEY (DoctorID)
        REFERENCES Doctors(DoctorID) ON DELETE NO ACTION ON UPDATE CASCADE
);

-- 6) الزيارات / السجل الطبي (علاقة 1:1 مع الموعد)
CREATE TABLE Visits (
    VisitID       INT IDENTITY(1,1) CONSTRAINT PK_Visits PRIMARY KEY,
    AppointmentID INT           NOT NULL CONSTRAINT UQ_Visits_Appointment UNIQUE,
    Diagnosis     NVARCHAR(200) NOT NULL,
    Notes         NVARCHAR(400) NULL,
    CONSTRAINT FK_Visits_Appointments FOREIGN KEY (AppointmentID)
        REFERENCES Appointments(AppointmentID) ON DELETE CASCADE ON UPDATE CASCADE
);

-- 7) الأدوية
CREATE TABLE Medicines (
    MedicineID    INT IDENTITY(1,1) CONSTRAINT PK_Medicines PRIMARY KEY,
    MedicineName  NVARCHAR(80) NOT NULL CONSTRAINT UQ_Medicines_Name UNIQUE,
    UnitPrice     DECIMAL(8,2) NOT NULL CONSTRAINT CK_Medicines_Price CHECK (UnitPrice > 0),
    StockQuantity INT          NOT NULL CONSTRAINT DF_Medicines_Stock DEFAULT (0)
                               CONSTRAINT CK_Medicines_Stock CHECK (StockQuantity >= 0)
);

-- 8) الوصفات الطبية (وصفة واحدة على الأكثر لكل زيارة)
CREATE TABLE Prescriptions (
    PrescriptionID INT IDENTITY(1,1) CONSTRAINT PK_Prescriptions PRIMARY KEY,
    VisitID        INT  NOT NULL CONSTRAINT UQ_Prescriptions_Visit UNIQUE,
    IssueDate      DATE NOT NULL CONSTRAINT DF_Prescriptions_Date DEFAULT (CAST(GETDATE() AS DATE)),
    CONSTRAINT FK_Prescriptions_Visits FOREIGN KEY (VisitID)
        REFERENCES Visits(VisitID) ON DELETE CASCADE ON UPDATE CASCADE
);

-- 9) بنود الوصفة: جدول وسيط يفك علاقة M:N بين الوصفات والأدوية
CREATE TABLE PrescriptionItems (
    PrescriptionID INT           NOT NULL,
    MedicineID     INT           NOT NULL,
    Quantity       INT           NOT NULL CONSTRAINT CK_Items_Quantity CHECK (Quantity > 0),
    Dosage         NVARCHAR(100) NOT NULL,
    CONSTRAINT PK_PrescriptionItems PRIMARY KEY (PrescriptionID, MedicineID),
    CONSTRAINT FK_Items_Prescriptions FOREIGN KEY (PrescriptionID)
        REFERENCES Prescriptions(PrescriptionID) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT FK_Items_Medicines FOREIGN KEY (MedicineID)
        REFERENCES Medicines(MedicineID) ON DELETE NO ACTION ON UPDATE CASCADE
);

-- 10) الفواتير (فاتورة واحدة على الأكثر لكل موعد)
CREATE TABLE Invoices (
    InvoiceID     INT IDENTITY(1,1) CONSTRAINT PK_Invoices PRIMARY KEY,
    AppointmentID INT          NOT NULL CONSTRAINT UQ_Invoices_Appointment UNIQUE,
    IssueDate     DATE         NOT NULL CONSTRAINT DF_Invoices_Date DEFAULT (CAST(GETDATE() AS DATE)),
    TotalAmount   DECIMAL(10,2) NOT NULL CONSTRAINT CK_Invoices_Total CHECK (TotalAmount > 0),
    Status        VARCHAR(10)  NOT NULL CONSTRAINT DF_Invoices_Status DEFAULT ('Unpaid')
                               CONSTRAINT CK_Invoices_Status CHECK (Status IN ('Unpaid','Partial','Paid')),
    CONSTRAINT FK_Invoices_Appointments FOREIGN KEY (AppointmentID)
        REFERENCES Appointments(AppointmentID) ON DELETE NO ACTION ON UPDATE CASCADE
);

-- 11) المدفوعات (الفاتورة قد تُدفع على عدة دفعات)
CREATE TABLE Payments (
    PaymentID   INT IDENTITY(1,1) CONSTRAINT PK_Payments PRIMARY KEY,
    InvoiceID   INT           NOT NULL,
    Amount      DECIMAL(10,2) NOT NULL CONSTRAINT CK_Payments_Amount CHECK (Amount > 0),
    PaymentDate DATE          NOT NULL CONSTRAINT DF_Payments_Date DEFAULT (CAST(GETDATE() AS DATE)),
    Method      VARCHAR(10)   NOT NULL CONSTRAINT DF_Payments_Method DEFAULT ('Cash')
                              CONSTRAINT CK_Payments_Method CHECK (Method IN ('Cash','Card','Insurance')),
    CONSTRAINT FK_Payments_Invoices FOREIGN KEY (InvoiceID)
        REFERENCES Invoices(InvoiceID) ON DELETE NO ACTION ON UPDATE CASCADE
);
GO
PRINT N'تم إنشاء الجداول بنجاح';
GO
