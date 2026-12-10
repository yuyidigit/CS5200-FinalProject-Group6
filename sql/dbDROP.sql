-- =====================================================================
-- CS 5200 Database Management Systems, Fall 2026
-- Group 6: Campus Club & Event Management System
-- Phase 4, Step 12: DROP script (dbDROP.sql)
--
-- Drops every object created by dbDDL.sql so the schema can be
-- re-created from a clean state.
-- Run order:
--   First installation: dbDROP.sql is not needed
--       (dbDDL.sql -> dbDML.sql -> dbSQL.sql).
--   Clean rebuild:
--       dbDROP.sql -> dbDDL.sql -> dbDML.sql -> dbSQL.sql
-- This script needs the database campus_club to exist (USE campus_club).
-- Every DROP statement uses IF EXISTS, so the script can be run any
-- number of times. The database campus_club itself is kept.
-- =====================================================================

USE campus_club;

-- 1. Triggers
DROP TRIGGER IF EXISTS trg_event_room_conflict;
DROP TRIGGER IF EXISTS trg_rsvp_capacity;

-- 2. Procedure
DROP PROCEDURE IF EXISTS sp_approve_application;

-- 3. View
DROP VIEW IF EXISTS v_club_summary;

-- 4. Tables, in reverse order of creation: a table is dropped only
--    after every table that references it. Dropping a table also drops
--    its constraints and its indexes (the indexes MySQL creates for
--    primary keys, UNIQUE constraints, and foreign keys).
DROP TABLE IF EXISTS RSVP;
DROP TABLE IF EXISTS MEMBERSHIP;
DROP TABLE IF EXISTS `EVENT`;
DROP TABLE IF EXISTS SEMESTER;
DROP TABLE IF EXISTS ROOM;
DROP TABLE IF EXISTS BUILDING;
DROP TABLE IF EXISTS CLUB;
DROP TABLE IF EXISTS CLUB_APPLICATION;
DROP TABLE IF EXISTS ADVISOR;
DROP TABLE IF EXISTS CATEGORY;
DROP TABLE IF EXISTS ADMINISTRATOR;
DROP TABLE IF EXISTS STUDENT;
DROP TABLE IF EXISTS `USER`;

-- Check: this should return an empty set.
SHOW TABLES;

-- AI disclosure: Claude was used to help draft these scripts.
-- End of dbDROP.sql
