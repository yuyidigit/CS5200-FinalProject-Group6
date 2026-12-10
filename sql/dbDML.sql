-- =====================================================================
-- CS 5200 Database Management Systems, Fall 2026
-- Group 6: Campus Club & Event Management System
-- Phase 4, Step 11: DML script (dbDML.sql)
--
-- Fills every table with sample data. Run it right after dbDDL.sql on
-- an empty schema (first installation: dbDDL -> dbDML -> dbSQL;
-- clean rebuild: dbDROP -> dbDDL -> dbDML -> dbSQL). The reference date for the data is Friday,
-- November 20, 2026: events before it are completed, events after it
-- are scheduled.
--
-- Rows per table after this script:
--   USER 14 (7 students + 7 administrators), STUDENT 7, ADMINISTRATOR 7,
--   CATEGORY 7, ADVISOR 7, BUILDING 7, ROOM 10, SEMESTER 8,
--   CLUB_APPLICATION 10, CLUB 7, MEMBERSHIP 10, EVENT 10, RSVP 10
-- USER is larger because it holds the rows of both subclasses.
--
-- Cases covered by the data (used by the queries in dbSQL.sql):
--   a full event (4 RSVPs, room capacity 4), pending and rejected
--   applications, a cancelled event, an event in an earlier semester,
--   an inactive club, and a student in three clubs.
--
-- The EVENT and RSVP inserts pass through the two triggers in
-- dbDDL.sql (room conflicts, capacity), so the database checks them.
-- =====================================================================

USE campus_club;

-- Sample accounts share one placeholder password hash. The web
-- application will store a real salted hash (for example bcrypt).
SET @pw = SHA2('sample-password', 256);


-- ---------------------------------------------------------------------
-- CATEGORY
-- ---------------------------------------------------------------------
INSERT INTO CATEGORY (CategoryID, CategoryName) VALUES
(1, 'Technology'),
(2, 'Arts'),
(3, 'Sports'),
(4, 'Academic'),
(5, 'Cultural'),
(6, 'Community Service'),
(7, 'Gaming');


-- ---------------------------------------------------------------------
-- ADVISOR (faculty, not system users)
-- ---------------------------------------------------------------------
INSERT INTO ADVISOR (AdvisorID, Name, Email) VALUES
(1, 'Dr. Alice Chen',     'a.chen@example.edu'),
(2, 'Dr. Brian Patel',    'b.patel@example.edu'),
(3, 'Prof. Carmen Lopez', 'c.lopez@example.edu'),
(4, 'Dr. David Kim',      'd.kim@example.edu'),
(5, 'Prof. Emily Wright', 'e.wright@example.edu'),
(6, 'Dr. Frank Okafor',   'f.okafor@example.edu'),
(7, 'Prof. Grace Liu',    'g.liu@example.edu');


-- ---------------------------------------------------------------------
-- USER: UserID 1-7 are students, 8-14 are administrators.
-- ---------------------------------------------------------------------
INSERT INTO `USER` (UserID, Name, Email, PasswordHash, Status, UserType) VALUES
(1,  'Emma Johnson',   'emma.johnson@example.edu',   @pw, 'active', 'student'),
(2,  'Liam Smith',     'liam.smith@example.edu',     @pw, 'active', 'student'),
(3,  'Olivia Brown',   'olivia.brown@example.edu',   @pw, 'active', 'student'),
(4,  'Noah Davis',     'noah.davis@example.edu',     @pw, 'active', 'student'),
(5,  'Ava Wilson',     'ava.wilson@example.edu',     @pw, 'active', 'student'),
(6,  'Ethan Martinez', 'ethan.martinez@example.edu', @pw, 'active', 'student'),
(7,  'Priya Sharma',   'priya.sharma@example.edu',   @pw, 'active', 'student'),
(8,  'Rachel Green',   'rachel.green@example.edu',   @pw, 'active', 'admin'),
(9,  'Tom Baker',      'tom.baker@example.edu',      @pw, 'active', 'admin'),
(10, 'Linda Park',     'linda.park@example.edu',     @pw, 'active', 'admin'),
(11, 'James Wong',     'james.wong@example.edu',     @pw, 'active', 'admin'),
(12, 'Sarah Miller',   'sarah.miller@example.edu',   @pw, 'active', 'admin'),
(13, 'Kevin Brooks',   'kevin.brooks@example.edu',   @pw, 'active', 'admin'),
(14, 'Nancy Hall',     'nancy.hall@example.edu',     @pw, 'active', 'admin');


-- ---------------------------------------------------------------------
-- STUDENT and ADMINISTRATOR (subclasses of USER)
-- ---------------------------------------------------------------------
INSERT INTO STUDENT (UserID, Major, GradYear) VALUES
(1, 'Computer Science',       2027),
(2, 'Data Science',           2027),
(3, 'Electrical Engineering', 2028),
(4, 'Computer Science',       2026),
(5, 'Business Analytics',     2028),
(6, 'Computer Science',       2027),
(7, 'Bioinformatics',         2028);

INSERT INTO ADMINISTRATOR (UserID, Department) VALUES
(8,  'Student Activities'),
(9,  'Facilities'),
(10, 'Student Activities'),
(11, 'IT Services'),
(12, 'Dean of Students'),
(13, 'Facilities'),
(14, 'Student Activities');


-- ---------------------------------------------------------------------
-- BUILDING and ROOM (ROOM is a weak entity: key = BuildingID + RoomNumber)
-- Two buildings both have a room '101', which is why RoomNumber alone
-- cannot identify a room.
-- ---------------------------------------------------------------------
INSERT INTO BUILDING (BuildingID, BuildingName) VALUES
(1, 'Science Center'),
(2, 'Engineering Hall'),
(3, 'Student Union'),
(4, 'Library'),
(5, 'Arts Building'),
(6, 'Athletics Center'),
(7, 'Business School');

INSERT INTO ROOM (BuildingID, RoomNumber, Capacity, Status) VALUES
(1, '101',  40,  'active'),
(1, '205',  60,  'active'),
(2, '101',  30,  'active'),
(2, 'B12',  4,   'active'),     -- small meeting room (the full event is held here)
(3, '150',  200, 'active'),
(3, '210',  8,   'active'),
(4, 'G05',  12,  'active'),
(5, '120',  80,  'inactive'),   -- under renovation: cannot be assigned to events
(6, 'GYM1', 150, 'active'),
(7, '301',  50,  'active');


-- ---------------------------------------------------------------------
-- SEMESTER (non-overlapping)
-- ---------------------------------------------------------------------
INSERT INTO SEMESTER (SemesterID, SemesterName, StartDate, EndDate) VALUES
(1, 'Fall 2023',   '2023-09-05', '2023-12-20'),
(2, 'Spring 2024', '2024-01-08', '2024-05-03'),
(3, 'Fall 2024',   '2024-09-04', '2024-12-18'),
(4, 'Spring 2025', '2025-01-06', '2025-05-02'),
(5, 'Fall 2025',   '2025-09-03', '2025-12-17'),
(6, 'Spring 2026', '2026-01-07', '2026-05-01'),
(7, 'Fall 2026',   '2026-09-02', '2026-12-16'),
(8, 'Spring 2027', '2027-01-06', '2027-04-30');


-- ---------------------------------------------------------------------
-- CLUB_APPLICATION
--   1-6   approved earlier (their clubs are inserted below)
--   7     pending; approved further down with sp_approve_application
--   8, 10 pending (waiting for an administrator)
--   9     rejected
-- ---------------------------------------------------------------------
INSERT INTO CLUB_APPLICATION
    (ApplicationID, ProposedName, SubmittedAt, Status, SubmittedBy, ReviewedBy, ReviewDate) VALUES
(1,  'Robotics Club',                 '2024-08-20 10:15:00', 'approved', 1, 8,    '2024-08-25'),
(2,  'AI & Machine Learning Society', '2025-01-10 14:30:00', 'approved', 2, 8,    '2025-01-15'),
(3,  'Photography Club',              '2024-09-01 09:00:00', 'approved', 5, 10,   '2024-09-05'),
(4,  'Badminton Club',                '2025-02-03 16:45:00', 'approved', 4, 10,   '2025-02-07'),
(5,  'Chinese Culture Association',   '2024-09-10 11:20:00', 'approved', 3, 8,    '2024-09-12'),
(6,  'Blockchain Club',               '2024-01-15 15:10:00', 'approved', 6, 8,    '2024-01-20'),
(7,  'Data Science Club',             '2026-11-10 09:40:00', 'pending',  7, NULL, NULL),
(8,  'Anime Appreciation Club',       '2026-11-15 10:30:00', 'pending',  4, NULL, NULL),
(9,  'Poker Club',                    '2026-10-01 18:05:00', 'rejected', 3, 12,   '2026-10-05'),
(10, 'Hiking Club',                   '2026-11-18 20:15:00', 'pending',  6, NULL, NULL);


-- ---------------------------------------------------------------------
-- CLUB (one per approved application)
-- ---------------------------------------------------------------------
INSERT INTO CLUB (ClubID, ClubName, Description, Status, CategoryID, AdvisorID, ApplicationID) VALUES
(1, 'Robotics Club',                 'Build and program robots for campus demos and competitions.', 'active', 1, 1, 1),
(2, 'AI & Machine Learning Society', 'Paper readings, talks, and hackathons on AI and ML.',         'active', 1, 2, 2),
(3, 'Photography Club',              'Photo walks, editing workshops, and exhibitions.',            'active', 2, 3, 3),
(4, 'Badminton Club',                'Weekly practice and friendly tournaments.',                   'active', 3, 4, 4),
(5, 'Chinese Culture Association',   'Festivals, food, and language exchange.',                     'active', 5, 7, 5),
(6, 'Blockchain Club',               'Discussions and projects on blockchain technology.',          'active', 1, 6, 6);


-- ---------------------------------------------------------------------
-- MEMBERSHIP: the student who submitted a club is its first officer.
-- Emma Johnson (UserID 1) belongs to three clubs.
-- ---------------------------------------------------------------------
INSERT INTO MEMBERSHIP (UserID, ClubID, Role, JoinDate) VALUES
(1, 1, 'officer', '2024-08-25'),   -- Robotics Club
(6, 1, 'member',  '2025-01-20'),
(2, 2, 'officer', '2025-01-15'),   -- AI & Machine Learning Society
(1, 2, 'member',  '2025-02-01'),
(5, 3, 'officer', '2024-09-05'),   -- Photography Club
(4, 4, 'officer', '2025-02-07'),   -- Badminton Club
(1, 4, 'member',  '2026-09-10'),
(3, 5, 'officer', '2024-09-12'),   -- Chinese Culture Association
(6, 6, 'officer', '2024-01-20');   -- Blockchain Club


-- ---------------------------------------------------------------------
-- Approve application 7 with the stored procedure. In one transaction
-- it marks the application approved (reviewer: Linda Park, UserID 10),
-- creates the Data Science Club (ClubID 7, category Technology,
-- advisor Prof. Emily Wright), and makes Priya Sharma (UserID 7) its
-- first officer (the 10th MEMBERSHIP row). ReviewDate and JoinDate are
-- set to the current date.
-- ---------------------------------------------------------------------
CALL sp_approve_application(7, 10, 1, 5,
     'Data analysis projects, Kaggle competitions, and workshops.');


-- ---------------------------------------------------------------------
-- EVENT
-- New events are inserted with the default Status 'scheduled'. Events
-- that already took place are marked 'completed' further down, after
-- their RSVPs and check-ins have been recorded.
-- ---------------------------------------------------------------------
INSERT INTO `EVENT` (EventID, Title, StartTime, EndTime, ClubID, BuildingID, RoomNumber, SemesterID) VALUES
-- Spring 2026 (semester 6)
(1,  'Spring Badminton Open',     '2026-04-11 10:00:00', '2026-04-11 16:00:00', 4, 6, 'GYM1', 6),
-- Fall 2026 (semester 7), already took place
(2,  'Intro to Arduino Workshop', '2026-09-16 18:00:00', '2026-09-16 20:00:00', 1, 1, '101',  7),
(3,  'Mid-Autumn Festival Night', '2026-09-25 18:00:00', '2026-09-25 21:00:00', 5, 3, '150',  7),
(4,  'ML Paper Reading Night',    '2026-10-07 18:00:00', '2026-10-07 19:30:00', 2, 2, 'B12',  7),
(5,  'AI Ethics Panel',           '2026-10-21 18:00:00', '2026-10-21 19:30:00', 2, 1, '101',  7),
(6,  'Dumpling Making Night',     '2026-11-13 18:00:00', '2026-11-13 20:00:00', 5, 3, '210',  7),
-- Fall 2026 (semester 7), upcoming
(7,  'Robot Arm Build Session',   '2026-11-23 18:00:00', '2026-11-23 20:00:00', 1, 2, '101',  7),
(8,  'LLM Hackathon Kickoff',     '2026-12-02 17:00:00', '2026-12-02 20:00:00', 2, 2, 'B12',  7),
(9,  'Data Science Club Kickoff', '2026-12-01 18:00:00', '2026-12-01 19:30:00', 7, 7, '301',  7),
(10, 'Holiday Photo Exhibition',  '2026-12-10 12:00:00', '2026-12-10 16:00:00', 3, 3, '210',  7);


-- ---------------------------------------------------------------------
-- RSVP: CheckInTime IS NULL means the student did not check in
-- (or the event has not happened yet).
-- Event 8 is held in room B12 (capacity 4) and receives 4 RSVPs, so it
-- is full. Events 1, 5, 9, and 10 have no RSVPs.
-- ---------------------------------------------------------------------
INSERT INTO RSVP (UserID, EventID, RSVPTime, CheckInTime) VALUES
-- Event 2: Intro to Arduino Workshop (2 of 3 checked in)
(1, 2, '2026-09-08 10:15:00', '2026-09-16 17:55:00'),
(3, 2, '2026-09-09 12:00:00', NULL),
(6, 2, '2026-09-10 20:30:00', '2026-09-16 18:10:00'),
-- Event 3: Mid-Autumn Festival Night
(3, 3, '2026-09-15 11:00:00', '2026-09-25 17:50:00'),
-- Event 4: ML Paper Reading Night
(1, 4, '2026-10-01 15:30:00', '2026-10-07 18:03:00'),
-- Event 7: Robot Arm Build Session (upcoming)
(1, 7, '2026-11-10 10:00:00', NULL),
(5, 7, '2026-11-12 09:30:00', NULL),   -- cancelled again below
-- Event 8: LLM Hackathon Kickoff (upcoming, room capacity 4)
(2, 8, '2026-11-14 10:00:00', NULL),
(1, 8, '2026-11-14 11:20:00', NULL),
(6, 8, '2026-11-15 09:05:00', NULL),
(7, 8, '2026-11-15 16:40:00', NULL);


-- =====================================================================
-- UPDATE and DELETE examples (normal operations of the system)
-- =====================================================================

-- An officer cancels an event. The row is kept with Status 'cancelled'.
UPDATE `EVENT` SET Status = 'cancelled' WHERE EventID = 6;

-- Events that have already ended are marked completed.
UPDATE `EVENT`
   SET Status = 'completed'
 WHERE Status = 'scheduled' AND EndTime < '2026-11-20 00:00:00';

-- A student cancels an RSVP. Cancelling deletes the row, so the RSVP
-- count always reflects current sign-ups.
DELETE FROM RSVP WHERE UserID = 5 AND EventID = 7;

-- An officer gives the officer role to another member.
UPDATE MEMBERSHIP SET Role = 'officer' WHERE UserID = 6 AND ClubID = 1;

-- A club stops operating: it is marked inactive instead of deleted.
UPDATE CLUB SET Status = 'inactive' WHERE ClubID = 6;

-- An administrator account is deactivated instead of deleted.
UPDATE `USER` SET Status = 'inactive' WHERE UserID = 14;


-- =====================================================================
-- Check: number of rows in each table
-- =====================================================================
SELECT 'CATEGORY'         AS TableName, COUNT(*) AS NumRows FROM CATEGORY
UNION ALL SELECT 'ADVISOR',          COUNT(*) FROM ADVISOR
UNION ALL SELECT 'USER',             COUNT(*) FROM `USER`
UNION ALL SELECT 'STUDENT',          COUNT(*) FROM STUDENT
UNION ALL SELECT 'ADMINISTRATOR',    COUNT(*) FROM ADMINISTRATOR
UNION ALL SELECT 'BUILDING',         COUNT(*) FROM BUILDING
UNION ALL SELECT 'ROOM',             COUNT(*) FROM ROOM
UNION ALL SELECT 'SEMESTER',         COUNT(*) FROM SEMESTER
UNION ALL SELECT 'CLUB_APPLICATION', COUNT(*) FROM CLUB_APPLICATION
UNION ALL SELECT 'CLUB',             COUNT(*) FROM CLUB
UNION ALL SELECT 'MEMBERSHIP',       COUNT(*) FROM MEMBERSHIP
UNION ALL SELECT 'EVENT',            COUNT(*) FROM `EVENT`
UNION ALL SELECT 'RSVP',             COUNT(*) FROM RSVP;


-- =====================================================================
-- Optional: tests of the triggers, a CHECK constraint, and the
-- procedure. Each statement below is supposed to FAIL. They are
-- commented out so that this script runs without errors. Copy one into
-- the mysql prompt to see the error message.
-- =====================================================================
/*
-- T1. Room conflict: Engineering Hall 101 is booked 18:00-20:00 on Nov 23.
--     Expected: ERROR 1644 (45000): The room is already booked for an overlapping time.
INSERT INTO `EVENT` (Title, StartTime, EndTime, ClubID, BuildingID, RoomNumber, SemesterID)
VALUES ('Overlap Test', '2026-11-23 19:00:00', '2026-11-23 21:00:00', 3, 2, '101', 7);

-- T2. Capacity: event 8 has 4 RSVPs in a room for 4 people.
--     Expected: ERROR 1644 (45000): The event is full: RSVPs have reached the room capacity.
INSERT INTO RSVP (UserID, EventID) VALUES (4, 8);

-- T3. CHECK constraint: the end time must be later than the start time.
--     Expected: ERROR 3819 (HY000): Check constraint 'chk_event_times' is violated.
INSERT INTO `EVENT` (Title, StartTime, EndTime, ClubID, BuildingID, RoomNumber, SemesterID)
VALUES ('Time Test', '2026-12-03 18:00:00', '2026-12-03 17:00:00', 3, 1, '205', 7);

-- T4. Procedure: application 9 was already rejected.
--     Expected: ERROR 1644 (45000): Only pending applications can be approved.
CALL sp_approve_application(9, 8, 7, 1, 'Test');
*/

-- AI disclosure: Claude was used to help draft these scripts.
-- End of dbDML.sql
