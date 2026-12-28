-- Views

USE Clinic6;
GO

CREATE VIEW vw_DoctorSchedule AS
SELECT d.FirstName AS Doctor, p.FirstName AS Patient, a.AppointmentDate, a.StartTime, a.Status
FROM Appointments a
JOIN Doctors d  ON a.DoctorID = d.DoctorID
JOIN Patients p ON a.PatientID = p.PatientID;
GO

CREATE VIEW vw_UnpaidInvoices AS
SELECT p.FirstName, p.LastName, i.TotalAmount
FROM Invoices i
JOIN Appointments a ON i.AppointmentID = a.AppointmentID
JOIN Patients p ON a.PatientID = p.PatientID
WHERE i.Status = 'Unpaid';
GO

-- Index on appointment date (most searched column)

CREATE INDEX IX_AppointmentDate ON Appointments (AppointmentDate);
GO
