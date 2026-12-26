/* =====================================================================
   الملف 04: الاستعلامات المطلوبة (Joins, Aggregation, Subqueries, Views)
   ===================================================================== */
USE ClinicDB;
GO
SET QUOTED_IDENTIFIER ON;
GO

-- Q1 (INNER JOIN): المرضى وأطباؤهم وتخصصاتهم للمواعيد المكتملة
SELECT  p.FirstName + N' ' + p.LastName AS PatientName,
        d.FirstName + N' ' + d.LastName AS DoctorName,
        s.SpecialtyName,
        a.AppointmentDate
FROM Appointments a
INNER JOIN Patients    p ON p.PatientID   = a.PatientID
INNER JOIN Doctors     d ON d.DoctorID    = a.DoctorID
INNER JOIN Specialties s ON s.SpecialtyID = d.SpecialtyID
WHERE a.Status = 'Completed'
ORDER BY a.AppointmentDate;
GO

-- Q2 (LEFT JOIN): كل المرضى مع مواعيدهم وتشخيصاتهم (حتى من ليس له تشخيص)
SELECT  p.PatientID,
        p.FirstName + N' ' + p.LastName AS PatientName,
        a.AppointmentDate,
        a.Status,
        v.Diagnosis
FROM Patients p
LEFT JOIN Appointments a ON a.PatientID     = p.PatientID
LEFT JOIN Visits       v ON v.AppointmentID = a.AppointmentID
ORDER BY p.PatientID, a.AppointmentDate;
GO

-- Q3 (INNER + LEFT JOIN): تفاصيل الأدوية المصروفة لكل زيارة
SELECT  p.FirstName + N' ' + p.LastName AS PatientName,
        v.Diagnosis,
        m.MedicineName,
        pi.Quantity,
        pi.Dosage
FROM Visits v
INNER JOIN Appointments      a  ON a.AppointmentID   = v.AppointmentID
INNER JOIN Patients          p  ON p.PatientID       = a.PatientID
LEFT  JOIN Prescriptions     pr ON pr.VisitID        = v.VisitID
LEFT  JOIN PrescriptionItems pi ON pi.PrescriptionID = pr.PrescriptionID
LEFT  JOIN Medicines         m  ON m.MedicineID      = pi.MedicineID
ORDER BY v.VisitID;
GO

-- Q4 (SUM, COUNT, GROUP BY): إجمالي الإيرادات المقبوضة لكل تخصص
SELECT  s.SpecialtyName,
        COUNT(DISTINCT i.InvoiceID) AS InvoiceCount,
        SUM(pay.Amount)             AS TotalRevenue
FROM Specialties s
JOIN Doctors      d   ON d.SpecialtyID   = s.SpecialtyID
JOIN Appointments a   ON a.DoctorID      = d.DoctorID
JOIN Invoices     i   ON i.AppointmentID = a.AppointmentID
JOIN Payments     pay ON pay.InvoiceID   = i.InvoiceID
GROUP BY s.SpecialtyName
ORDER BY TotalRevenue DESC;
GO

-- Q5 (HAVING): الأطباء الذين لديهم أكثر من 5 مواعيد
SELECT  d.DoctorID,
        d.FirstName + N' ' + d.LastName AS DoctorName,
        COUNT(a.AppointmentID)          AS AppointmentCount
FROM Doctors d
JOIN Appointments a ON a.DoctorID = d.DoctorID
GROUP BY d.DoctorID, d.FirstName, d.LastName
HAVING COUNT(a.AppointmentID) > 5;
GO

-- Q6 (AVG): متوسط قيمة الفاتورة وعدد الفواتير لكل طبيب (فاتورتان فأكثر)
SELECT  d.FirstName + N' ' + d.LastName            AS DoctorName,
        COUNT(i.InvoiceID)                         AS InvoiceCount,
        CAST(AVG(i.TotalAmount) AS DECIMAL(10,2))  AS AvgInvoice
FROM Doctors d
JOIN Appointments a ON a.DoctorID      = d.DoctorID
JOIN Invoices     i ON i.AppointmentID = a.AppointmentID
GROUP BY d.DoctorID, d.FirstName, d.LastName
HAVING COUNT(i.InvoiceID) >= 2
ORDER BY AvgInvoice DESC;
GO

-- Q7 (Subquery): المرضى الذين لم يدفعوا أي مبلغ نهائياً
SELECT PatientID, FirstName, LastName, Phone
FROM Patients p
WHERE NOT EXISTS (SELECT 1
                  FROM Appointments a
                  JOIN Invoices i   ON i.AppointmentID = a.AppointmentID
                  JOIN Payments pay ON pay.InvoiceID   = i.InvoiceID
                  WHERE a.PatientID = p.PatientID);
GO

-- Q8 (Subquery): الطبيب صاحب أعلى دخل
SELECT  d.FirstName + N' ' + d.LastName AS DoctorName, r.Revenue
FROM Doctors d
JOIN (SELECT a.DoctorID, SUM(pay.Amount) AS Revenue
      FROM Appointments a
      JOIN Invoices i   ON i.AppointmentID = a.AppointmentID
      JOIN Payments pay ON pay.InvoiceID   = i.InvoiceID
      GROUP BY a.DoctorID) r ON r.DoctorID = d.DoctorID
WHERE r.Revenue = (SELECT MAX(t.Revenue)
                   FROM (SELECT SUM(pay.Amount) AS Revenue
                         FROM Appointments a
                         JOIN Invoices i   ON i.AppointmentID = a.AppointmentID
                         JOIN Payments pay ON pay.InvoiceID   = i.InvoiceID
                         GROUP BY a.DoctorID) t);
GO

-- Q9 (View): جدول الأطباء ليوم محدد
SELECT StartTime, DoctorName, SpecialtyName, PatientName, Status
FROM vw_DoctorSchedule
WHERE AppointmentDate = '2027-01-03'
ORDER BY StartTime;
GO

-- Q10 (View): الفواتير التي عليها مبالغ متبقية
SELECT InvoiceID, PatientName, TotalAmount, PaidAmount, RemainingAmount, Status
FROM vw_InvoiceBalance
WHERE RemainingAmount > 0
ORDER BY RemainingAmount DESC;
GO
