-- =====================================================================
-- CS 5200 Database Management Systems, Fall 2026
-- Group 6: Campus Club & Event Management System
-- Phase 4, Step 10: DDL script (dbDDL.sql)
--
-- Creates the whole schema in the database campus_club:
--   13 tables (with primary keys, foreign keys, UNIQUE and CHECK constraints)
--    1 view       v_club_summary
--    1 procedure  sp_approve_application
--    2 triggers   trg_event_room_conflict, trg_rsvp_capacity
--
-- Which Phase 2 rule is enforced where:
--   CHECK constraints : capacity > 0, end time after start time, allowed
--                       status/role/type values, review fields NULL only
--                       while an application is pending
--   Triggers          : no two events in the same room at the same time;
--                       no more RSVPs than the room capacity
--   Procedure         : approving a club application in one transaction
--   Web application   : planned for the Flask application (next phase),
--   (not built yet)     not enforced by the database: event within its
--                       semester, no inactive rooms, a user in the matching
--                       subclass table, only officers manage their club,
--                       and the two trigger rules for UPDATEs (see Section 4)
--
-- Run order:
--   First installation (campus_club does not exist yet):
--       dbDDL.sql -> dbDML.sql -> dbSQL.sql
--   Clean rebuild (campus_club and the project objects already exist):
--       dbDROP.sql -> dbDDL.sql -> dbDML.sql -> dbSQL.sql
--   dbDDL.sql creates the database campus_club if it does not exist.
-- Target: MySQL 8.0 on Google Cloud SQL (instance group6-db)
-- =====================================================================

CREATE DATABASE IF NOT EXISTS campus_club
    CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE campus_club;


-- =====================================================================
-- 1. TABLES
-- Tables are created in dependency order: a table is created only after
-- every table that it references.
-- =====================================================================

-- ---------------------------------------------------------------------
-- USER: superclass of STUDENT and ADMINISTRATOR.
-- UserType is the defining attribute of the disjoint specialization.
-- Accounts are deactivated (Status = 'inactive') instead of deleted.
-- ---------------------------------------------------------------------
CREATE TABLE `USER` (
    UserID        INT           NOT NULL AUTO_INCREMENT,
    Name          VARCHAR(100)  NOT NULL,
    Email         VARCHAR(100)  NOT NULL,
    PasswordHash  VARCHAR(255)  NOT NULL,
    Status        VARCHAR(10)   NOT NULL DEFAULT 'active',
    UserType      VARCHAR(10)   NOT NULL,
    PRIMARY KEY (UserID),
    CONSTRAINT uq_user_email   UNIQUE (Email),
    CONSTRAINT chk_user_status CHECK (Status IN ('active', 'inactive')),
    CONSTRAINT chk_user_type   CHECK (UserType IN ('student', 'admin')),
    CONSTRAINT chk_user_email  CHECK (Email LIKE '%_@_%._%')
);

-- STUDENT: subclass of USER (UserID is both PK and FK).
CREATE TABLE STUDENT (
    UserID    INT           NOT NULL,
    Major     VARCHAR(100)  NOT NULL,
    GradYear  SMALLINT      NOT NULL,
    PRIMARY KEY (UserID),
    CONSTRAINT fk_student_user FOREIGN KEY (UserID) REFERENCES `USER` (UserID),
    CONSTRAINT chk_student_gradyear CHECK (GradYear BETWEEN 2000 AND 2100)
);

-- ADMINISTRATOR: subclass of USER (UserID is both PK and FK).
CREATE TABLE ADMINISTRATOR (
    UserID      INT           NOT NULL,
    Department  VARCHAR(100)  NOT NULL,
    PRIMARY KEY (UserID),
    CONSTRAINT fk_admin_user FOREIGN KEY (UserID) REFERENCES `USER` (UserID)
);

-- CATEGORY: list of club categories managed by administrators.
CREATE TABLE CATEGORY (
    CategoryID    INT          NOT NULL AUTO_INCREMENT,
    CategoryName  VARCHAR(50)  NOT NULL,
    PRIMARY KEY (CategoryID),
    CONSTRAINT uq_category_name UNIQUE (CategoryName)
);

-- ADVISOR: faculty advisor of a club (not a system user).
CREATE TABLE ADVISOR (
    AdvisorID  INT           NOT NULL AUTO_INCREMENT,
    Name       VARCHAR(100)  NOT NULL,
    Email      VARCHAR(100)  NOT NULL,
    PRIMARY KEY (AdvisorID),
    CONSTRAINT uq_advisor_email UNIQUE (Email)
);

-- ---------------------------------------------------------------------
-- CLUB_APPLICATION: a student submits it (SUBMITS), an administrator
-- reviews it (REVIEWS, with ReviewDate).
-- ReviewedBy and ReviewDate are NULL if and only if Status = 'pending'.
-- ---------------------------------------------------------------------
CREATE TABLE CLUB_APPLICATION (
    ApplicationID  INT           NOT NULL AUTO_INCREMENT,
    ProposedName   VARCHAR(100)  NOT NULL,
    SubmittedAt    DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Status         VARCHAR(10)   NOT NULL DEFAULT 'pending',
    SubmittedBy    INT           NOT NULL,
    ReviewedBy     INT           NULL,
    ReviewDate     DATE          NULL,
    PRIMARY KEY (ApplicationID),
    CONSTRAINT fk_app_submitter FOREIGN KEY (SubmittedBy) REFERENCES STUDENT (UserID),
    CONSTRAINT fk_app_reviewer  FOREIGN KEY (ReviewedBy)  REFERENCES ADMINISTRATOR (UserID),
    CONSTRAINT chk_app_status CHECK (Status IN ('pending', 'approved', 'rejected')),
    CONSTRAINT chk_app_review CHECK (
        (Status = 'pending'  AND ReviewedBy IS NULL     AND ReviewDate IS NULL) OR
        (Status <> 'pending' AND ReviewedBy IS NOT NULL AND ReviewDate IS NOT NULL)
    )
);

-- ---------------------------------------------------------------------
-- CLUB: created only when its application is approved (RESULTS_IN, 1:1).
-- ApplicationID is UNIQUE, which makes RESULTS_IN one-to-one.
-- ---------------------------------------------------------------------
CREATE TABLE CLUB (
    ClubID         INT           NOT NULL AUTO_INCREMENT,
    ClubName       VARCHAR(100)  NOT NULL,
    Description    VARCHAR(500)  NULL,
    Status         VARCHAR(10)   NOT NULL DEFAULT 'active',
    CategoryID     INT           NOT NULL,
    AdvisorID      INT           NOT NULL,
    ApplicationID  INT           NOT NULL,
    PRIMARY KEY (ClubID),
    CONSTRAINT uq_club_name        UNIQUE (ClubName),
    CONSTRAINT uq_club_application UNIQUE (ApplicationID),
    CONSTRAINT fk_club_category    FOREIGN KEY (CategoryID)    REFERENCES CATEGORY (CategoryID),
    CONSTRAINT fk_club_advisor     FOREIGN KEY (AdvisorID)     REFERENCES ADVISOR (AdvisorID),
    CONSTRAINT fk_club_application FOREIGN KEY (ApplicationID) REFERENCES CLUB_APPLICATION (ApplicationID),
    CONSTRAINT chk_club_status CHECK (Status IN ('active', 'inactive'))
);

-- BUILDING: owner entity of the weak entity ROOM.
CREATE TABLE BUILDING (
    BuildingID    INT           NOT NULL AUTO_INCREMENT,
    BuildingName  VARCHAR(100)  NOT NULL,
    PRIMARY KEY (BuildingID),
    CONSTRAINT uq_building_name UNIQUE (BuildingName)
);

-- ---------------------------------------------------------------------
-- ROOM: weak entity. Its key is the owner's key (BuildingID) plus the
-- partial key RoomNumber. RoomNumber is text because some rooms have
-- letters (for example 'B12' or 'GYM1').
-- ON DELETE CASCADE: a room cannot exist without its building.
-- ---------------------------------------------------------------------
CREATE TABLE ROOM (
    BuildingID  INT          NOT NULL,
    RoomNumber  VARCHAR(10)  NOT NULL,
    Capacity    INT          NOT NULL,
    Status      VARCHAR(10)  NOT NULL DEFAULT 'active',
    PRIMARY KEY (BuildingID, RoomNumber),
    CONSTRAINT fk_room_building FOREIGN KEY (BuildingID) REFERENCES BUILDING (BuildingID)
        ON DELETE CASCADE,
    CONSTRAINT chk_room_capacity CHECK (Capacity > 0),
    CONSTRAINT chk_room_status   CHECK (Status IN ('active', 'inactive'))
);

-- SEMESTER: semesters do not overlap.
CREATE TABLE SEMESTER (
    SemesterID    INT          NOT NULL AUTO_INCREMENT,
    SemesterName  VARCHAR(20)  NOT NULL,
    StartDate     DATE         NOT NULL,
    EndDate       DATE         NOT NULL,
    PRIMARY KEY (SemesterID),
    CONSTRAINT uq_semester_name   UNIQUE (SemesterName),
    CONSTRAINT chk_semester_dates CHECK (EndDate > StartDate)
);

-- ---------------------------------------------------------------------
-- EVENT: hosted by one club (HOSTS), held in one room (HELD_IN),
-- belongs to one semester (OCCURS_IN).
-- The room is referenced by the composite key (BuildingID, RoomNumber).
-- Room conflicts are checked by a trigger (Section 4). The other rules
-- from Phase 2 (start date within the semester, no inactive rooms) are
-- not enforced by the database; they are planned for the web
-- application, which will check them before it saves an event.
-- ---------------------------------------------------------------------
CREATE TABLE `EVENT` (
    EventID     INT           NOT NULL AUTO_INCREMENT,
    Title       VARCHAR(150)  NOT NULL,
    StartTime   DATETIME      NOT NULL,
    EndTime     DATETIME      NOT NULL,
    Status      VARCHAR(10)   NOT NULL DEFAULT 'scheduled',
    ClubID      INT           NOT NULL,
    BuildingID  INT           NOT NULL,
    RoomNumber  VARCHAR(10)   NOT NULL,
    SemesterID  INT           NOT NULL,
    PRIMARY KEY (EventID),
    CONSTRAINT fk_event_club     FOREIGN KEY (ClubID)     REFERENCES CLUB (ClubID),
    CONSTRAINT fk_event_room     FOREIGN KEY (BuildingID, RoomNumber)
                                 REFERENCES ROOM (BuildingID, RoomNumber),
    CONSTRAINT fk_event_semester FOREIGN KEY (SemesterID) REFERENCES SEMESTER (SemesterID),
    CONSTRAINT chk_event_status CHECK (Status IN ('scheduled', 'cancelled', 'completed')),
    CONSTRAINT chk_event_times  CHECK (EndTime > StartTime)
);

-- ---------------------------------------------------------------------
-- MEMBERSHIP: N:M between STUDENT and CLUB, with Role and JoinDate.
-- "Club Officer" is a role here, not a separate account type.
-- ---------------------------------------------------------------------
CREATE TABLE MEMBERSHIP (
    UserID    INT          NOT NULL,
    ClubID    INT          NOT NULL,
    Role      VARCHAR(10)  NOT NULL DEFAULT 'member',
    JoinDate  DATE         NOT NULL,
    PRIMARY KEY (UserID, ClubID),
    CONSTRAINT fk_membership_student FOREIGN KEY (UserID) REFERENCES STUDENT (UserID),
    CONSTRAINT fk_membership_club    FOREIGN KEY (ClubID) REFERENCES CLUB (ClubID),
    CONSTRAINT chk_membership_role CHECK (Role IN ('member', 'officer'))
);

-- ---------------------------------------------------------------------
-- RSVP: N:M between STUDENT and EVENT, with RSVPTime and CheckInTime.
-- CheckInTime IS NULL means the student did not (or not yet) attend.
-- Cancelling an RSVP deletes the row. The capacity rule is a trigger (Section 4).
-- ---------------------------------------------------------------------
CREATE TABLE RSVP (
    UserID       INT       NOT NULL,
    EventID      INT       NOT NULL,
    RSVPTime     DATETIME  NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CheckInTime  DATETIME  NULL,
    PRIMARY KEY (UserID, EventID),
    CONSTRAINT fk_rsvp_student FOREIGN KEY (UserID)  REFERENCES STUDENT (UserID),
    CONSTRAINT fk_rsvp_event   FOREIGN KEY (EventID) REFERENCES `EVENT` (EventID),
    CONSTRAINT chk_rsvp_checkin CHECK (CheckInTime IS NULL OR CheckInTime >= RSVPTime)
);




-- =====================================================================
-- 2. VIEW
-- One row per club with its category, advisor, and number of members.
-- LEFT JOIN keeps a club even if it has no members (count = 0).
-- =====================================================================
CREATE VIEW v_club_summary AS
SELECT  c.ClubID,
        c.ClubName,
        cat.CategoryName,
        a.Name          AS AdvisorName,
        c.Status,
        COUNT(m.UserID) AS NumMembers
FROM CLUB c
JOIN CATEGORY cat ON cat.CategoryID = c.CategoryID
JOIN ADVISOR  a   ON a.AdvisorID = c.AdvisorID
LEFT JOIN MEMBERSHIP m ON m.ClubID = c.ClubID
GROUP BY c.ClubID, c.ClubName, cat.CategoryName, a.Name, c.Status;


DELIMITER $$

-- =====================================================================
-- 3. PROCEDURE
-- sp_approve_application approves a pending club application in ONE
-- transaction (Phase 2, Section 5.5):
--   1. mark the application approved and record the reviewer and date,
--   2. create the club,
--   3. make the submitting student the club's first officer.
-- If any step fails, everything is rolled back, so a club can never
-- exist without its first member.
-- =====================================================================
CREATE PROCEDURE sp_approve_application(
    IN p_application_id INT,
    IN p_admin_id       INT,
    IN p_category_id    INT,
    IN p_advisor_id     INT,
    IN p_description    VARCHAR(500)
)
BEGIN
    DECLARE v_status     VARCHAR(10);
    DECLARE v_name       VARCHAR(100);
    DECLARE v_student_id INT;
    DECLARE v_club_id    INT;

    -- On any error: undo all changes, then pass the error to the caller.
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT Status, ProposedName, SubmittedBy
      INTO v_status, v_name, v_student_id
      FROM CLUB_APPLICATION
     WHERE ApplicationID = p_application_id;

    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Application not found.';
    END IF;

    IF v_status <> 'pending' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only pending applications can be approved.';
    END IF;

    UPDATE CLUB_APPLICATION
       SET Status = 'approved', ReviewedBy = p_admin_id, ReviewDate = CURDATE()
     WHERE ApplicationID = p_application_id;

    INSERT INTO CLUB (ClubName, Description, Status, CategoryID, AdvisorID, ApplicationID)
    VALUES (v_name, p_description, 'active', p_category_id, p_advisor_id, p_application_id);

    SET v_club_id = LAST_INSERT_ID();

    INSERT INTO MEMBERSHIP (UserID, ClubID, Role, JoinDate)
    VALUES (v_student_id, v_club_id, 'officer', CURDATE());

    COMMIT;
END$$


-- =====================================================================
-- 4. TRIGGERS
-- The two rules from the Phase 1 problem statement.
-- Both triggers check only INSERT. An UPDATE of an existing row is NOT
-- checked by the database, for example moving an RSVP to a full event
-- or moving an event to another room or time. These checks are planned
-- for the web application (next phase).
-- =====================================================================

-- A new event cannot use a room that is already booked at an
-- overlapping time. Two time intervals overlap when each one starts
-- before the other one ends. Cancelled events do not hold the room.
CREATE TRIGGER trg_event_room_conflict
BEFORE INSERT ON `EVENT`
FOR EACH ROW
BEGIN
    IF NEW.Status <> 'cancelled' AND EXISTS (
        SELECT 1
          FROM `EVENT` e
         WHERE e.BuildingID = NEW.BuildingID
           AND e.RoomNumber = NEW.RoomNumber
           AND e.Status    <> 'cancelled'
           AND e.StartTime  < NEW.EndTime
           AND NEW.StartTime < e.EndTime
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'The room is already booked for an overlapping time.';
    END IF;
END$$

-- A new RSVP is rejected when the event already has as many RSVPs as
-- its room has seats.
CREATE TRIGGER trg_rsvp_capacity
BEFORE INSERT ON RSVP
FOR EACH ROW
BEGIN
    IF (SELECT COUNT(*) FROM RSVP WHERE EventID = NEW.EventID)
       >=
       (SELECT r.Capacity
          FROM `EVENT` e
          JOIN ROOM r ON r.BuildingID = e.BuildingID AND r.RoomNumber = e.RoomNumber
         WHERE e.EventID = NEW.EventID)
    THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'The event is full: RSVPs have reached the room capacity.';
    END IF;
END$$

DELIMITER ;

-- AI disclosure: Claude was used to help draft these scripts.
-- End of dbDDL.sql
