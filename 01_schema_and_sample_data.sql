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
