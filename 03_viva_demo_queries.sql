-- Demonstration queries for viva. Run after 02_phase4_programs.sql.
USE GymManagementDB;

SHOW TABLES;

CALL ProcessExpiredMemberships();
CALL GenerateMonthlyAttendanceReport(2026, 11);

SELECT MembershipID, MembershipDaysRemaining(MembershipID) AS DaysRemaining
FROM Membership ORDER BY MembershipID;
SELECT MembershipID, TotalPaidForMembership(MembershipID) AS TotalPaid
FROM Membership ORDER BY MembershipID;

-- Register a new membership for the seeded active member.
SET @new_membership_id = NULL;
CALL RegisterNewMembership(1, 1, 1, CURDATE(), @new_membership_id);
SELECT @new_membership_id AS NewMembershipID;

-- Record a payment against the newly registered membership.
SET @new_payment_id = NULL;
CALL RecordMembershipPayment(@new_membership_id, 1, 2000.00, 'UPI', 'Paid', @new_payment_id);
SELECT @new_payment_id AS NewPaymentID;

SELECT * FROM Membership ORDER BY MembershipID;
SELECT * FROM Payment ORDER BY PaymentID;
SELECT me.MemberID, me.FirstName, me.LastName, a.AttendanceDate, a.CheckInTime, a.Status
FROM Attendance a JOIN Member me ON me.MemberID = a.MemberID;
