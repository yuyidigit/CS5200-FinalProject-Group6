"""One-time setup from Cloud Shell. Never write secrets to disk."""
import json
import secrets
import subprocess
from getpass import getpass
import pymysql
from werkzeug.security import generate_password_hash

def main():
    root = getpass("Cloud SQL MySQL root password: ")
    conn = pymysql.connect(host="127.0.0.1", port=9475, user="root",
                           password=root, database="campus_club", connect_timeout=10)
    user = "club5_" + secrets.token_hex(5)
    account = "'" + user + "'@'%'"
    cfg = dict(user=user, password=secrets.token_hex(24)+"Z9!a",
               session=secrets.token_hex(32), accounts={})
    used = {root}
    with conn, conn.cursor() as c:
        for name in ("emma.johnson", "rachel.green"):
            email = name + "@example.edu"
            c.execute("SELECT UserID FROM `USER` WHERE Email=%s AND Status='active'", (email,))
            if not c.fetchone():
                raise SystemExit("Missing active demo account: " + email)
            while True:
                pw = getpass("New website password for " + email + " (16+ characters): ")
                if len(pw)>=16 and pw not in used and pw == getpass("Repeat website password: "):
                    break
                print("Use a different password, at least 16 characters, and confirm it.")
            used.add(pw)
            cfg["accounts"][email] = generate_password_hash(pw,method="pbkdf2:sha256:1000000")
        c.execute("CREATE USER " + account.replace("%", "%%") + " IDENTIFIED BY %s", (cfg["password"],))
        try:
            for grant in ("SELECT ON campus_club.*", "INSERT, DELETE ON campus_club.MEMBERSHIP",
                          "INSERT, DELETE ON campus_club.RSVP", "INSERT, UPDATE ON campus_club.`EVENT`",
                          "UPDATE ON campus_club.ROOM",
                          "EXECUTE ON PROCEDURE campus_club.sp_approve_application"):
                c.execute("GRANT " + grant + " TO " + account)
            subprocess.run(["gcloud","secrets","create","group6-phase5-web",
                            "--project=db-group6-513623","--replication-policy=automatic",
                            "--data-file=-"],input=json.dumps(cfg).encode(),check=True)
        except Exception:
            c.execute("DROP USER " + account)
            raise
    print("Created restricted MySQL user " + user)

if __name__ == "__main__":
    main()
