REPORTS = {
    "Technology clubs": """SELECT c.ClubName, COUNT(m.UserID) AS NumMembers
FROM CLUB c
JOIN CATEGORY cat ON cat.CategoryID = c.CategoryID
JOIN MEMBERSHIP m ON m.ClubID = c.ClubID
WHERE c.Status = 'active'
  AND cat.CategoryName = 'Technology'
GROUP BY c.ClubID, c.ClubName
ORDER BY NumMembers DESC, c.ClubName;""",
    "Robotics members": """SELECT u.Name, u.Email, m.JoinDate
FROM MEMBERSHIP m
JOIN CLUB c   ON c.ClubID = m.ClubID
JOIN `USER` u ON u.UserID = m.UserID
WHERE c.ClubName = 'Robotics Club'
ORDER BY m.JoinDate;""",
    "Pending applications": """SELECT a.ApplicationID, a.ProposedName, a.SubmittedAt, u.Name AS SubmittedBy
FROM CLUB_APPLICATION a
JOIN `USER` u ON u.UserID = a.SubmittedBy
WHERE a.Status = 'pending'
ORDER BY a.SubmittedAt;""",
    "Full events": """SELECT e.EventID, e.Title, COUNT(*) AS NumRSVPs, r.Capacity
FROM `EVENT` e
JOIN ROOM r ON r.BuildingID = e.BuildingID AND r.RoomNumber = e.RoomNumber
JOIN RSVP v ON v.EventID = e.EventID
WHERE e.Status = 'scheduled'
GROUP BY e.EventID, e.Title, r.Capacity
HAVING COUNT(*) >= r.Capacity
ORDER BY NumRSVPs DESC, e.EventID;""",
    "No events · Fall 2026": """SELECT c.ClubName, c.Status
FROM CLUB c
WHERE c.ClubID NOT IN (SELECT e.ClubID
                         FROM `EVENT` e
                         JOIN SEMESTER s ON s.SemesterID = e.SemesterID
                        WHERE s.SemesterName = 'Fall 2026'
                          AND e.Status <> 'cancelled')
ORDER BY c.ClubName;""",
    "Three or more clubs": """SELECT u.Name, u.Email, COUNT(*) AS NumClubs
FROM MEMBERSHIP m
JOIN `USER` u ON u.UserID = m.UserID
GROUP BY u.UserID, u.Name, u.Email
HAVING COUNT(*) >= 3
ORDER BY NumClubs DESC, u.Name;""",
    "Club summary": """SELECT ClubName, CategoryName, AdvisorName, Status, NumMembers
FROM v_club_summary
ORDER BY ClubID;""",
}
