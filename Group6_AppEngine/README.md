# Group 6 • Campus Club / App Engine deployment

This is a deployment helper for the existing db-group6-513623 project. It shares the live campus_club database with the preview. Do not reload the seed scripts. No traffic switch is performed.

## Deploy in Cloud Shell
From the source directory containing this application, run

    cd Group6_AppEngine && bash deploy.sh

Requires an existing App Engine default service, Cloud Build and deployment permissions, access to enable APIs, manage the named secret and its IAM policy, and a runtime service account with Cloud SQL Client access. The Cloud SQL instance must support App Engine socket connections. Google Cloud usage can incur costs.

The script enables Secret Manager and SQL Admin APIs. On first setup it opens a temporary local SQL proxy on port 9475. Enter the database root password privately for setup only. Choose distinct passwords of at least 16 characters for the following accounts. Save them privately. Password entry is hidden.

* emma.johnson@example.edu — student and Robotics Club officer
* rachel.green@example.edu — administrator

Only these two emails can sign in here. Website passwords are checked against salted hashes in Secret Manager. Account status and roles come from MySQL. The original preview passwords and existing user rows are unchanged. A random MySQL account gets schema read access, membership and RSVP insert/delete, event insert/update, room update for locking, and permission to execute the approval routine. The runtime identity receives access to the group6-phase5-web secret, which includes the limited account credentials, session key and website password hashes. Other workloads sharing this identity may also access the secret. Later runs reuse that secret.

Review the deployment prompt before confirming. Even if deployment is declined, initial credentials and permissions have already been configured. Rerun bash deploy.sh from this folder to retry. Do not share passwords, secret contents or authenticated browser cookies.

## Verify
Open the version-specific HTTPS URL printed at the end. The URL may be publicly reachable. Check login with both accounts, club counts, the Dec 16 workshop and admin reports. Confirm Emma cannot access /reports. Writes affect shared data. Leave pending applications unchanged when testing on the shared site. A new version does not automatically take over the default URL. To inspect failures use App Engine > Versions and the logs for the new p5 version.

## Existing Phase 5 installations
Setup now grants UPDATE on campus_club.ROOM for MySQL SELECT ... FOR UPDATE during event scheduling. This permits changes to room records, although the app only locks them. Existing secrets skip setup. As a database administrator, verify the account from the original "Created restricted MySQL user" message with SHOW GRANTS. If missing, grant UPDATE on campus_club.ROOM to that account only. No redeployment is needed. Retest the conflicting booking before switching traffic.
