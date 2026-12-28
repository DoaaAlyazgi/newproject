-- Stored procedure: book an appointment if the time is free

USE Clinic6;
GO

CREATE PROCEDURE BookAppointment
    @PatientID INT, @DoctorID INT, @Date DATE, @Time TIME(0)
AS
    IF EXISTS (SELECT * FROM Appointments
               WHERE DoctorID = @DoctorID AND AppointmentDate = @Date
                 AND Status <> 'Cancelled'
                 AND ABS(DATEDIFF(MINUTE, StartTime, @Time)) < 30)
        PRINT N'الوقت محجوز';
    ELSE
        INSERT INTO Appointments (PatientID, DoctorID, AppointmentDate, StartTime)
        VALUES (@PatientID, @DoctorID, @Date, @Time);
GO

EXEC BookAppointment 14, 6, '2027-01-10', '10:00';
EXEC BookAppointment 2, 6, '2027-01-10', '10:15';
GO

-- Trigger: reduce stock when a medicine is given

CREATE TRIGGER trg_Stock ON Prescriptions AFTER INSERT
AS
    UPDATE Medicines
    SET StockQuantity = StockQuantity -
        (SELECT SUM(Quantity) FROM inserted WHERE inserted.MedicineID = Medicines.MedicineID)
    WHERE MedicineID IN (SELECT MedicineID FROM inserted);
GO

-- Test the trigger
SELECT StockQuantity FROM Medicines WHERE MedicineID = 10;
INSERT INTO Prescriptions (AppointmentID, MedicineID, Quantity, Dosage)
VALUES (15, 10, 2, N'قطرة صباحاً ومساءً');
SELECT StockQuantity FROM Medicines WHERE MedicineID = 10;
GO
