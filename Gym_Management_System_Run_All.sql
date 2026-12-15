-- Gym Management System: one-file VS Code / MySQL run
-- WARNING: setup drops and recreates the seven tables each time this file runs.

-- Gym Management System: schema and sample records
-- MySQL 8.0.16+ recommended (enforces CHECK constraints).
CREATE DATABASE IF NOT EXISTS GymManagementDB;
USE GymManagementDB;

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS Attendance;
DROP TABLE IF EXISTS Payment;
DROP TABLE IF EXISTS Membership;
DROP TABLE IF EXISTS MembershipPackage;
DROP TABLE IF EXISTS Trainer;
DROP TABLE IF EXISTS Member;
DROP TABLE IF EXISTS Employee;
SET FOREIGN_KEY_CHECKS = 1;

CREATE TABLE Employee (
    EmployeeID INT AUTO_INCREMENT PRIMARY KEY,
    FirstName VARCHAR(50) NOT NULL,
    LastName VARCHAR(50) NOT NULL,
    Phone VARCHAR(20),
    Email VARCHAR(120) UNIQUE,
    Role VARCHAR(40) NOT NULL,
    Status ENUM('Active','Inactive') NOT NULL DEFAULT 'Active'
) ENGINE=InnoDB;

CREATE TABLE Member (
    MemberID INT AUTO_INCREMENT PRIMARY KEY,
    FirstName VARCHAR(50) NOT NULL,
    LastName VARCHAR(50) NOT NULL,
    Phone VARCHAR(20) NOT NULL,
    Email VARCHAR(120) UNIQUE,
    Gender VARCHAR(20),
    DateOfBirth DATE,
    JoinDate DATE NOT NULL,
    Status ENUM('Active','Inactive') NOT NULL DEFAULT 'Active'
) ENGINE=InnoDB;

CREATE TABLE Trainer (
    TrainerID INT AUTO_INCREMENT PRIMARY KEY,
    FirstName VARCHAR(50) NOT NULL,
    LastName VARCHAR(50) NOT NULL,
    Phone VARCHAR(20) NOT NULL,
    Email VARCHAR(120) UNIQUE,
    Specialty VARCHAR(100),
    Status ENUM('Active','Inactive') NOT NULL DEFAULT 'Active'
) ENGINE=InnoDB;

CREATE TABLE MembershipPackage (
    PackageID INT AUTO_INCREMENT PRIMARY KEY,
    PackageName VARCHAR(100) NOT NULL UNIQUE,
    DurationMonths INT NOT NULL CHECK (DurationMonths > 0),
    Price DECIMAL(10,2) NOT NULL CHECK (Price > 0),
    Description VARCHAR(255)
) ENGINE=InnoDB;

CREATE TABLE Membership (
    MembershipID INT AUTO_INCREMENT PRIMARY KEY,
    MemberID INT NOT NULL,
    PackageID INT NOT NULL,
    TrainerID INT NULL,
    StartDate DATE NOT NULL,
    EndDate DATE NOT NULL,
    Status ENUM('Active','Expired','Cancelled') NOT NULL DEFAULT 'Active',
    CHECK (EndDate > StartDate),
    CONSTRAINT fk_membership_member FOREIGN KEY (MemberID) REFERENCES Member(MemberID),
    CONSTRAINT fk_membership_package FOREIGN KEY (PackageID) REFERENCES MembershipPackage(PackageID),
    CONSTRAINT fk_membership_trainer FOREIGN KEY (TrainerID) REFERENCES Trainer(TrainerID)
) ENGINE=InnoDB;

CREATE TABLE Payment (
    PaymentID INT AUTO_INCREMENT PRIMARY KEY,
    MembershipID INT NOT NULL,
    EmployeeID INT NOT NULL,
    PaymentDate DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Amount DECIMAL(10,2) NOT NULL CHECK (Amount > 0),
    PaymentMethod ENUM('Cash','Card','UPI') NOT NULL,
    PaymentStatus ENUM('Pending','Paid','Failed') NOT NULL DEFAULT 'Pending',
    CONSTRAINT fk_payment_membership FOREIGN KEY (MembershipID) REFERENCES Membership(MembershipID),
    CONSTRAINT fk_payment_employee FOREIGN KEY (EmployeeID) REFERENCES Employee(EmployeeID)
) ENGINE=InnoDB;

CREATE TABLE Attendance (
    AttendanceID INT AUTO_INCREMENT PRIMARY KEY,
    MemberID INT NOT NULL,
    AttendanceDate DATE NOT NULL,
    CheckInTime TIME,
    Status ENUM('Present','Absent') NOT NULL DEFAULT 'Present',
    UNIQUE KEY uq_attendance_member_date (MemberID, AttendanceDate),
    CONSTRAINT fk_attendance_member FOREIGN KEY (MemberID) REFERENCES Member(MemberID)
) ENGINE=InnoDB;

INSERT INTO Employee (FirstName,LastName,Role) VALUES ('Aman','Sharma','Administrator');
INSERT INTO Member (FirstName,LastName,Phone,Email,JoinDate) VALUES
('Rahul','Kumar','9876543210','rahul@example.com','2026-11-01');
INSERT INTO Trainer (FirstName,LastName,Phone,Specialty) VALUES
('Arjun','Singh','9876500000','Strength Training');
INSERT INTO MembershipPackage (PackageName,DurationMonths,Price,Description) VALUES
('Gold Monthly',1,2000.00,'One-month membership');
INSERT INTO Membership (MemberID,PackageID,TrainerID,StartDate,EndDate,Status) VALUES
(1,1,1,'2026-11-01','2026-12-01','Active');
INSERT INTO Payment (MembershipID,EmployeeID,Amount,PaymentMethod,PaymentStatus) VALUES
(1,1,2000.00,'UPI','Paid');
INSERT INTO Attendance (MemberID,AttendanceDate,CheckInTime,Status) VALUES
(1,'2026-11-14','07:30:00','Present');

-- Phase 4 stored programs
USE GymManagementDB;

DELIMITER //
CREATE PROCEDURE ProcessExpiredMemberships()
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_membership_id INT;
    DECLARE v_updated INT DEFAULT 0;

    DECLARE cur_expired CURSOR FOR
        SELECT MembershipID
        FROM Membership
        WHERE Status = 'Active'
          AND EndDate < CURDATE();

    DECLARE CONTINUE HANDLER FOR NOT FOUND
        SET v_done = 1;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    OPEN cur_expired;

    expiry_loop: LOOP
        FETCH cur_expired INTO v_membership_id;

        IF v_done = 1 THEN
            LEAVE expiry_loop;
        END IF;

        UPDATE Membership
        SET Status = 'Expired'
        WHERE MembershipID = v_membership_id;

        SET v_updated = v_updated + ROW_COUNT();
    END LOOP;

    CLOSE cur_expired;
    COMMIT;

    SELECT v_updated AS UpdatedMemberships;
END
//
DELIMITER ;

DELIMITER //
CREATE PROCEDURE GenerateMonthlyAttendanceReport(
    IN p_year INT,
    IN p_month INT
)
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_member_id INT;
    DECLARE v_first_name VARCHAR(50);
    DECLARE v_last_name VARCHAR(50);
    DECLARE v_count INT DEFAULT 0;

    DECLARE cur_members CURSOR FOR
        SELECT MemberID, FirstName, LastName
        FROM Member
        ORDER BY MemberID;

    DECLARE CONTINUE HANDLER FOR NOT FOUND
        SET v_done = 1;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        DROP TEMPORARY TABLE IF EXISTS MonthlyAttendanceReport;
        RESIGNAL;
    END;

    IF p_year < 2000 OR p_month < 1 OR p_month > 12 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Enter a valid year and month.';
    END IF;

    DROP TEMPORARY TABLE IF EXISTS MonthlyAttendanceReport;

    CREATE TEMPORARY TABLE MonthlyAttendanceReport (
        MemberID INT,
        MemberName VARCHAR(101),
        AttendanceCount INT
    );

    OPEN cur_members;

    member_loop: LOOP
        FETCH cur_members
        INTO v_member_id, v_first_name, v_last_name;

        IF v_done = 1 THEN
            LEAVE member_loop;
        END IF;

        SELECT COUNT(*)
        INTO v_count
        FROM Attendance
        WHERE MemberID = v_member_id
          AND YEAR(AttendanceDate) = p_year
          AND MONTH(AttendanceDate) = p_month
          AND Status = 'Present';

        INSERT INTO MonthlyAttendanceReport
        VALUES (
            v_member_id,
            CONCAT(v_first_name, ' ', v_last_name),
            v_count
        );
    END LOOP;

    CLOSE cur_members;

    SELECT MemberID, MemberName, AttendanceCount
    FROM MonthlyAttendanceReport
    ORDER BY MemberID;
END
//
DELIMITER ;

DELIMITER //
CREATE PROCEDURE RegisterNewMembership(
    IN p_member_id INT,
    IN p_package_id INT,
    IN p_trainer_id INT,
    IN p_start_date DATE,
    OUT p_new_membership_id INT
)
BEGIN
    DECLARE v_duration INT DEFAULT NULL;
    DECLARE v_member_status VARCHAR(20) DEFAULT NULL;
    DECLARE v_trainer_status VARCHAR(20) DEFAULT NULL;
    DECLARE v_end_date DATE;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SET p_new_membership_id = NULL;

    IF p_start_date IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Membership start date is required.';
    END IF;

    START TRANSACTION;

    SELECT Status INTO v_member_status
    FROM Member
    WHERE MemberID = p_member_id;

    IF v_member_status IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Member does not exist.';
    END IF;

    IF v_member_status <> 'Active' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Only active members can receive a membership.';
    END IF;

    SELECT DurationMonths INTO v_duration
    FROM MembershipPackage
    WHERE PackageID = p_package_id;

    IF v_duration IS NULL OR v_duration <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Package does not exist or has invalid duration.';
    END IF;

    IF p_trainer_id IS NOT NULL THEN
        SET v_trainer_status = NULL;

        SELECT Status INTO v_trainer_status
        FROM Trainer
        WHERE TrainerID = p_trainer_id;

        IF v_trainer_status IS NULL OR v_trainer_status <> 'Active' THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Trainer does not exist or is inactive.';
        END IF;
    END IF;

    SET v_end_date = DATE_ADD(
        p_start_date, INTERVAL v_duration MONTH
    );

    INSERT INTO Membership
        (MemberID, PackageID, TrainerID,
         StartDate, EndDate, Status)
    VALUES
        (p_member_id, p_package_id, p_trainer_id,
         p_start_date, v_end_date, 'Active');

    SET p_new_membership_id = LAST_INSERT_ID();

    COMMIT;
END
//
DELIMITER ;

DELIMITER //
CREATE PROCEDURE RecordMembershipPayment(
    IN p_membership_id INT,
    IN p_employee_id INT,
    IN p_amount DECIMAL(10,2),
    IN p_method VARCHAR(10),
    IN p_payment_status VARCHAR(10),
    OUT p_payment_id INT
)
BEGIN
    DECLARE v_membership_status VARCHAR(20) DEFAULT NULL;
    DECLARE v_employee_status VARCHAR(20) DEFAULT NULL;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SET p_payment_id = NULL;

    IF p_amount IS NULL OR p_amount <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Payment amount must be greater than zero.';
    END IF;

    IF p_method NOT IN ('Cash', 'Card', 'UPI') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Payment method must be Cash, Card or UPI.';
    END IF;

    IF p_payment_status NOT IN ('Pending', 'Paid', 'Failed') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Invalid payment status.';
    END IF;

    START TRANSACTION;

    SELECT Status INTO v_membership_status
    FROM Membership
    WHERE MembershipID = p_membership_id;

    IF v_membership_status IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Membership does not exist.';
    END IF;

    IF v_membership_status = 'Cancelled' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Payment cannot be recorded for a cancelled membership.';
    END IF;

    SELECT Status INTO v_employee_status
    FROM Employee
    WHERE EmployeeID = p_employee_id;

    IF v_employee_status IS NULL OR v_employee_status <> 'Active' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Employee does not exist or is inactive.';
    END IF;

    INSERT INTO Payment
        (MembershipID, EmployeeID, PaymentDate,
         Amount, PaymentMethod, PaymentStatus)
    VALUES
        (p_membership_id, p_employee_id, NOW(),
         p_amount, p_method, p_payment_status);

    SET p_payment_id = LAST_INSERT_ID();

    COMMIT;
END
//
DELIMITER ;

DELIMITER //
CREATE FUNCTION MembershipDaysRemaining(
    p_membership_id INT
)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_end_date DATE DEFAULT NULL;
    DECLARE v_status VARCHAR(20) DEFAULT NULL;

    DECLARE CONTINUE HANDLER FOR NOT FOUND
        SET v_end_date = NULL;

    SELECT EndDate, Status
    INTO v_end_date, v_status
    FROM Membership
    WHERE MembershipID = p_membership_id;

    IF v_end_date IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Membership ID was not found.';
    END IF;

    IF v_status = 'Cancelled' OR v_end_date < CURDATE() THEN
        RETURN 0;
    END IF;

    RETURN GREATEST(DATEDIFF(v_end_date, CURDATE()), 0);
END
//
DELIMITER ;

DELIMITER //
CREATE FUNCTION TotalPaidForMembership(
    p_membership_id INT
)
RETURNS DECIMAL(12,2)
READS SQL DATA
BEGIN
    DECLARE v_total DECIMAL(12,2) DEFAULT 0.00;
    DECLARE v_exists INT DEFAULT 0;

    SELECT COUNT(*)
    INTO v_exists
    FROM Membership
    WHERE MembershipID = p_membership_id;

    IF v_exists = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Membership ID was not found.';
    END IF;

    SELECT COALESCE(SUM(Amount), 0.00)
    INTO v_total
    FROM Payment
    WHERE MembershipID = p_membership_id
      AND PaymentStatus = 'Paid';

    RETURN v_total;
END
//
DELIMITER ;

DELIMITER //
CREATE TRIGGER trg_validate_membership_before_insert
BEFORE INSERT ON Membership
FOR EACH ROW
BEGIN
    DECLARE v_trainer_status VARCHAR(20) DEFAULT NULL;

    IF NEW.StartDate IS NULL OR NEW.EndDate IS NULL
       OR NEW.EndDate <= NEW.StartDate THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT =
            'Membership EndDate must be later than StartDate.';
    END IF;

    IF NEW.TrainerID IS NOT NULL THEN
        SET v_trainer_status = NULL;

        SELECT Status INTO v_trainer_status
        FROM Trainer
        WHERE TrainerID = NEW.TrainerID;

        IF v_trainer_status IS NULL
           OR v_trainer_status <> 'Active' THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT =
                'Assigned trainer must exist and be Active.';
        END IF;
    END IF;
END
//
DELIMITER ;

DELIMITER //
CREATE TRIGGER trg_validate_payment_before_insert
BEFORE INSERT ON Payment
FOR EACH ROW
BEGIN
    DECLARE v_membership_status VARCHAR(20) DEFAULT NULL;
    DECLARE v_employee_status VARCHAR(20) DEFAULT NULL;

    IF NEW.Amount IS NULL OR NEW.Amount <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT =
            'Payment amount must be greater than zero.';
    END IF;

    SELECT Status INTO v_membership_status
    FROM Membership
    WHERE MembershipID = NEW.MembershipID;

    IF v_membership_status IS NULL
       OR v_membership_status = 'Cancelled' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT =
            'Payment requires an existing, non-cancelled membership.';
    END IF;

    SELECT Status INTO v_employee_status
    FROM Employee
    WHERE EmployeeID = NEW.EmployeeID;

    IF v_employee_status IS NULL
       OR v_employee_status <> 'Active' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT =
            'Payment must be recorded by an active employee.';
    END IF;
END
//
DELIMITER ;

-- Demonstration calls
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
