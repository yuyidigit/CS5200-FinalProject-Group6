-- =====================================================================
-- CS 5200 Database Management Systems, Fall 2026
-- Group 6: Campus Club & Event Management System
-- Phase 4, Step 13: SQL queries (dbSQL.sql)
--
-- Six queries from Step 7 (relational algebra, Phase 3), written in
-- SQL. The query numbers are the same as in Step 7. Each query has its
-- English version, the SQL statement, and the expected output on the
-- sample data from dbDML.sql. Run after dbDDL.sql and dbDML.sql.
--
-- How the requirements of Step 13 are met:
--   Join queries:              all six; Q1, Q5, Q11 join 3 relations
--   GROUP BY + HAVING
--   + ORDER BY:                Q11, Q16
--   Subquery:                  Q15 (nested NOT IN)
-- The last query (D1) shows the view from dbDDL.sql.
-- "This semester" is Fall 2026, as in Step 7.
-- =====================================================================

USE campus_club;


-- ---------------------------------------------------------------------
-- Q1. List all approved clubs in the Technology category and the
--     number of members in each club.
--     (An approved club has Status 'active'; the inactive Blockchain
--     Club is therefore not listed.)
-- ---------------------------------------------------------------------
SELECT c.ClubName, COUNT(m.UserID) AS NumMembers
FROM CLUB c
JOIN CATEGORY cat ON cat.CategoryID = c.CategoryID
JOIN MEMBERSHIP m ON m.ClubID = c.ClubID
WHERE c.Status = 'active'
  AND cat.CategoryName = 'Technology'
GROUP BY c.ClubID, c.ClubName
ORDER BY NumMembers DESC, c.ClubName;
/* Expected output:
+-------------------------------+------------+
| ClubName                      | NumMembers |
+-------------------------------+------------+
| AI & Machine Learning Society |          2 |
| Robotics Club                 |          2 |
| Data Science Club             |          1 |
+-------------------------------+------------+
3 rows in set
*/

-- ---------------------------------------------------------------------
-- Q5. List all members of the Robotics Club and the date each member
--     joined.
-- ---------------------------------------------------------------------
SELECT u.Name, u.Email, m.JoinDate
FROM MEMBERSHIP m
JOIN CLUB c   ON c.ClubID = m.ClubID
JOIN `USER` u ON u.UserID = m.UserID
WHERE c.ClubName = 'Robotics Club'
ORDER BY m.JoinDate;
/* Expected output:
+----------------+----------------------------+------------+
| Name           | Email                      | JoinDate   |
+----------------+----------------------------+------------+
| Emma Johnson   | emma.johnson@example.edu   | 2024-08-25 |
| Ethan Martinez | ethan.martinez@example.edu | 2025-01-20 |
+----------------+----------------------------+------------+
2 rows in set
*/

-- ---------------------------------------------------------------------
-- Q8. List all clubs that are waiting for approval.
--     (Since Phase 2 these are CLUB_APPLICATION rows with Status
--     'pending'. Application 7 was approved by the procedure in dbDML.sql.)
-- ---------------------------------------------------------------------
SELECT a.ApplicationID, a.ProposedName, a.SubmittedAt, u.Name AS SubmittedBy
FROM CLUB_APPLICATION a
JOIN `USER` u ON u.UserID = a.SubmittedBy
WHERE a.Status = 'pending'
ORDER BY a.SubmittedAt;
/* Expected output:
+---------------+-------------------------+---------------------+----------------+
| ApplicationID | ProposedName            | SubmittedAt         | SubmittedBy    |
+---------------+-------------------------+---------------------+----------------+
|             8 | Anime Appreciation Club | 2026-11-15 10:30:00 | Noah Davis     |
|            10 | Hiking Club             | 2026-11-18 20:15:00 | Ethan Martinez |
+---------------+-------------------------+---------------------+----------------+
2 rows in set
*/

-- ---------------------------------------------------------------------
-- Q11. Find events whose number of RSVPs has reached the capacity of
--      their room.
--      GROUP BY + HAVING: the condition compares an aggregate (the
--      number of RSVPs) with the room capacity, so it must be in HAVING.
-- ---------------------------------------------------------------------
SELECT e.EventID, e.Title, COUNT(*) AS NumRSVPs, r.Capacity
FROM `EVENT` e
JOIN ROOM r ON r.BuildingID = e.BuildingID AND r.RoomNumber = e.RoomNumber
JOIN RSVP v ON v.EventID = e.EventID
WHERE e.Status = 'scheduled'
GROUP BY e.EventID, e.Title, r.Capacity
HAVING COUNT(*) >= r.Capacity
ORDER BY NumRSVPs DESC, e.EventID;
/* Expected output:
+---------+-----------------------+----------+----------+
| EventID | Title                 | NumRSVPs | Capacity |
+---------+-----------------------+----------+----------+
|       8 | LLM Hackathon Kickoff |        4 |        4 |
+---------+-----------------------+----------+----------+
1 row in set
*/

-- ---------------------------------------------------------------------
-- Q15. List the clubs that have not hosted any event this semester.
--      Nested subquery (NOT IN) = set difference ALL_CLUBS - HOSTED.
--      Cancelled events do not count as hosted. (Chinese Culture
--      Association cancelled one event but still hosted another;
--      Badminton Club hosted an event only in Spring 2026.)
-- ---------------------------------------------------------------------
SELECT c.ClubName, c.Status
FROM CLUB c
WHERE c.ClubID NOT IN (SELECT e.ClubID
                         FROM `EVENT` e
                         JOIN SEMESTER s ON s.SemesterID = e.SemesterID
                        WHERE s.SemesterName = 'Fall 2026'
                          AND e.Status <> 'cancelled')
ORDER BY c.ClubName;
/* Expected output:
+-----------------+----------+
| ClubName        | Status   |
+-----------------+----------+
| Badminton Club  | active   |
| Blockchain Club | inactive |
+-----------------+----------+
2 rows in set
*/

-- ---------------------------------------------------------------------
-- Q16. Find students who are members of three or more clubs.
--      GROUP BY + HAVING + ORDER BY.
-- ---------------------------------------------------------------------
SELECT u.Name, u.Email, COUNT(*) AS NumClubs
FROM MEMBERSHIP m
JOIN `USER` u ON u.UserID = m.UserID
GROUP BY u.UserID, u.Name, u.Email
HAVING COUNT(*) >= 3
ORDER BY NumClubs DESC, u.Name;
/* Expected output:
+--------------+--------------------------+----------+
| Name         | Email                    | NumClubs |
+--------------+--------------------------+----------+
| Emma Johnson | emma.johnson@example.edu |        3 |
+--------------+--------------------------+----------+
1 row in set
*/

-- ---------------------------------------------------------------------
-- D1. View v_club_summary: every club with its category, advisor, and
--     number of members.
-- ---------------------------------------------------------------------
SELECT ClubName, CategoryName, AdvisorName, Status, NumMembers
FROM v_club_summary
ORDER BY ClubID;
/* Expected output:
+-------------------------------+--------------+--------------------+----------+------------+
| ClubName                      | CategoryName | AdvisorName        | Status   | NumMembers |
+-------------------------------+--------------+--------------------+----------+------------+
| Robotics Club                 | Technology   | Dr. Alice Chen     | active   |          2 |
| AI & Machine Learning Society | Technology   | Dr. Brian Patel    | active   |          2 |
| Photography Club              | Arts         | Prof. Carmen Lopez | active   |          1 |
| Badminton Club                | Sports       | Dr. David Kim      | active   |          2 |
| Chinese Culture Association   | Cultural     | Prof. Grace Liu    | active   |          1 |
| Blockchain Club               | Technology   | Dr. Frank Okafor   | inactive |          1 |
| Data Science Club             | Technology   | Prof. Emily Wright | active   |          1 |
+-------------------------------+--------------+--------------------+----------+------------+
7 rows in set
*/

-- AI disclosure: Claude was used to help draft these scripts.
-- End of dbSQL.sql
