-- Create the database and tables

USE master;
GO
IF DB_ID('Clinic6') IS NOT NULL
    ALTER DATABASE Clinic6 SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
GO
DROP DATABASE IF EXISTS Clinic6;
GO
CREATE DATABASE Clinic6;
GO
USE Clinic6;
GO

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

CREATE TABLE Specialties (
    SpecialtyID   INT IDENTITY PRIMARY KEY,
    SpecialtyName NVARCHAR(60) NOT NULL UNIQUE
);

CREATE TABLE Doctors (
    DoctorID  INT IDENTITY PRIMARY KEY,
    FirstName NVARCHAR(40) NOT NULL,
    LastName  NVARCHAR(40) NOT NULL,
    Phone     VARCHAR(15) NOT NULL UNIQUE,
    Email     VARCHAR(100) NOT NULL UNIQUE,
    SpecialtyID INT NOT NULL REFERENCES Specialties(SpecialtyID) ON DELETE NO ACTION ON UPDATE CASCADE,
    Fee       DECIMAL(8,2) NOT NULL CHECK (Fee > 0),
    HireDate  DATE NOT NULL DEFAULT GETDATE()
);

CREATE TABLE Appointments (
    AppointmentID INT IDENTITY PRIMARY KEY,
    PatientID INT NOT NULL REFERENCES Patients(PatientID) ON DELETE NO ACTION ON UPDATE CASCADE,
    DoctorID  INT NOT NULL REFERENCES Doctors(DoctorID) ON DELETE NO ACTION ON UPDATE CASCADE,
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
    MedicineID INT NOT NULL REFERENCES Medicines(MedicineID) ON DELETE NO ACTION ON UPDATE CASCADE,
    Quantity   INT NOT NULL CHECK (Quantity > 0),
    Dosage     NVARCHAR(100) NOT NULL,
    PRIMARY KEY (AppointmentID, MedicineID)
);

CREATE TABLE Invoices (
    InvoiceID INT IDENTITY PRIMARY KEY,
    AppointmentID INT NOT NULL UNIQUE
        REFERENCES Appointments(AppointmentID) ON DELETE NO ACTION ON UPDATE CASCADE,
    IssueDate   DATE NOT NULL DEFAULT GETDATE(),
    TotalAmount DECIMAL(10,2) NOT NULL CHECK (TotalAmount > 0),
    Status      VARCHAR(10) NOT NULL DEFAULT 'Unpaid' CHECK (Status IN ('Unpaid','Paid')),
    PaymentDate DATE,
    PaymentMethod VARCHAR(10) CHECK (PaymentMethod IN ('Cash','Card','Insurance'))
);
GO
