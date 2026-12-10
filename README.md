# Campus Club & Event Management System

CS 5200 · Fall 2026 · Group 6

[Open the application](https://db-group6-513623.uw.r.appspot.com/)

## Use the hosted app

Sign in with an assigned classroom account. Obtain credentials privately from the team. Emma (emma.johnson@example.edu) can join or leave clubs, reserve seats and manage Robotics Club events. Rachel (rachel.green@example.edu) can manage events, approve applications and run seven reports. Times use America/Los_Angeles. Reservations close at the start time. Changes are shared.

## Project files

- Group6_AppEngine/main.py handles sessions, role checks, validation and SQL writes.
- Group6_AppEngine/templates/index.html and static/style.css render the interface.
- Group6_AppEngine/reports.py maps seven report names to fixed SELECT statements.
- Group6_AppEngine/app.yaml and requirements.txt configure Python 3.12 and Gunicorn.
- sql/ contains the four Phase 4 scripts. The view, procedure and two triggers are in dbDDL.sql.
- smoke_test.py runs Flask route checks without network or cloud credentials.

## Local verification

From this directory on Linux or macOS with Python 3.12, run

    python3 -m venv .venv
    source .venv/bin/activate
    python -m pip install -r Group6_AppEngine/requirements.txt
    python smoke_test.py

Expect PASS. The test uses an in-memory SQLite substitute and mock credentials. It checks routes, permissions, form handling and reports. It omits MySQL locking, stored procedures and triggers. Running main.py directly requires Google Cloud credentials and a Cloud SQL socket.

## Initialize an isolated MySQL 8.0 database

Use a fresh, disposable instance with privileges for database, table, view, routine and trigger creation. Never run initialization or removal against the shared site. In the mysql client, from this directory, run in order

    SOURCE sql/dbDDL.sql
    SOURCE sql/dbDML.sql
    SOURCE sql/dbSQL.sql

Review the row counts and query results. Optional negative tests are commented at the end of dbDML.sql. Run them individually on the test instance. dbDROP.sql removes project objects and data. Use it only for an intentional teardown of that instance.

The seed represents November 2026. The deployed database later gained Anime Appreciation Club and AI Robotics Workshop through application actions. To recreate these examples before the event date, approve the Anime application as Rachel with Cultural and Dr. Alice Chen, then schedule AI Robotics Workshop as Emma for Robotics Club in Athletics Center GYM1 on December 16, 2026 from 14:00 to 16:00 Pacific. For later testing, use a future date in a configured semester and a free room. The sample password hash in the seed cannot authenticate a website login.

## Deploy

See [App Engine setup](Group6_AppEngine/README.md). For a separate project, first provision App Engine Standard and a Cloud SQL MySQL 8.0 instance, initialize the fresh database above, and replace the project ID, instance connection name and secret references consistently in main.py, setup_db.py and deploy.sh. Use an authorized Cloud Shell with gcloud, cloud-sql-proxy, Python and pip. Verify the selected project and runtime permissions before running the script. Do not commit any credentials.

## Credits

The Phase 4 scripts include their original Claude disclosure. ChatGPT assisted with application development, testing and documentation.
