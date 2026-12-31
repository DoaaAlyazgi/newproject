-- Queries

USE Clinic6;
GO

-- Join 1
SELECT p.FirstName AS Patient, d.FirstName AS Doctor, a.AppointmentDate
FROM Appointments a
JOIN Patients p ON a.PatientID = p.PatientID
JOIN Doctors d  ON a.DoctorID = d.DoctorID;

-- Join 2
SELECT d.FirstName AS Doctor, p.FirstName AS Patient, a.AppointmentDate
FROM Doctors d
LEFT JOIN Appointments a ON d.DoctorID = a.DoctorID
LEFT JOIN Patients p ON a.PatientID = p.PatientID;

-- Join 3
SELECT p.FirstName, m.MedicineName, r.Quantity
FROM Prescriptions r
JOIN Medicines m ON r.MedicineID = m.MedicineID
JOIN Appointments a ON r.AppointmentID = a.AppointmentID
JOIN Patients p ON a.PatientID = p.PatientID;

-- Count per doctor
SELECT DoctorID, COUNT(*) AS Total
FROM Appointments
GROUP BY DoctorID;

-- Revenue per specialty
SELECT s.SpecialtyName, SUM(i.TotalAmount) AS Total, AVG(i.TotalAmount) AS Average
FROM Invoices i
JOIN Appointments a ON i.AppointmentID = a.AppointmentID
JOIN Doctors d ON a.DoctorID = d.DoctorID
JOIN Specialties s ON d.SpecialtyID = s.SpecialtyID
GROUP BY s.SpecialtyName;

-- Doctors with more than 5 appointments
SELECT DoctorID, COUNT(*) AS Total
FROM Appointments
GROUP BY DoctorID
HAVING COUNT(*) > 5;

-- Subquery 1: doctors with no appointments
SELECT FirstName, LastName FROM Doctors
WHERE DoctorID NOT IN (SELECT DoctorID FROM Appointments);

-- Subquery 2: medicines above average price
SELECT MedicineName, UnitPrice FROM Medicines
WHERE UnitPrice > (SELECT AVG(UnitPrice) FROM Medicines);
GO
