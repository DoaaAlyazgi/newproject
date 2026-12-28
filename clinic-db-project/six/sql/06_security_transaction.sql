-- Transaction: commit and rollback

USE Clinic6;
GO

BEGIN TRANSACTION;
    INSERT INTO Appointments (PatientID, DoctorID, AppointmentDate, StartTime)
    VALUES (11, 1, '2027-01-11', '09:00');
    INSERT INTO Invoices (AppointmentID, TotalAmount)
    VALUES (SCOPE_IDENTITY(), 50);
COMMIT;

BEGIN TRANSACTION;
    INSERT INTO Appointments (PatientID, DoctorID, AppointmentDate, StartTime)
    VALUES (12, 1, '2027-01-11', '11:00');
ROLLBACK;
GO

-- Reception user permissions

CREATE USER reception WITHOUT LOGIN;
GRANT SELECT, INSERT ON Appointments TO reception;
GRANT SELECT ON Patients TO reception;
DENY DELETE ON Invoices TO reception;
REVOKE INSERT ON Appointments FROM reception;
GO
