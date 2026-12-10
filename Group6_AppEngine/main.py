"""Group 6 App Engine classroom demo."""
import json
from google.cloud import secretmanager
from werkzeug.security import check_password_hash
import secrets
from datetime import datetime
from zoneinfo import ZoneInfo
import pymysql
from flask import Flask, request, session, redirect, render_template, flash, abort, g
from reports import REPORTS

app = Flask(__name__)
config = json.loads(secretmanager.SecretManagerServiceClient().access_secret_version(
    request={"name": "projects/db-group6-513623/secrets/group6-phase5-web/versions/latest"}
).payload.data)
app.secret_key = config["session"]
app.config.update(SESSION_COOKIE_SECURE=True, MAX_CONTENT_LENGTH=65536)
app.config.update(SESSION_COOKIE_SAMESITE="Lax", SESSION_COOKIE_NAME="club_session")
pacific = ZoneInfo("America/Los_Angeles")


def connect():
    return pymysql.connect(unix_socket="/cloudsql/db-group6-513623:us-west1:group6-db",
        user=config["user"], password=config["password"], database="campus_club",
        cursorclass=pymysql.cursors.DictCursor, connect_timeout=6, charset="utf8mb4")


def query(sql, *args):
    if "db" not in g:
        g.db = connect()
    with g.db.cursor() as cur:
        cur.execute(sql, args or None)
        return cur.fetchall() if cur.description else cur.rowcount


@app.teardown_request
def close(error):
    if "db" in g:
        g.db.close()  # uncommitted writes roll back


@app.before_request
def identity():
    if request.endpoint == "static":
        return
    if "token" not in session:
        session["token"] = secrets.token_hex(24)
    if request.method == "POST" and request.form.get("token") != session["token"]:
        abort(400, "Refresh the page and retry.")
    if request.endpoint == "login":
        return
    users = query("SELECT UserID,Name,UserType FROM `USER` WHERE UserID=%s AND Status='active'",
                  session["uid"]) if "uid" in session else []
    if not users:
        return redirect("/")
    g.user = users[0]
    g.uid = g.user["UserID"]
    g.admin = g.user["UserType"] == "admin"
    g.clubs = query("""SELECT ClubID,ClubName FROM CLUB WHERE Status='active'
        AND (%s OR ClubID IN (SELECT ClubID FROM MEMBERSHIP WHERE UserID=%s AND Role='officer'))
        ORDER BY ClubName""", g.admin, g.uid)
    g.now = datetime.now(pacific).replace(tzinfo=None)


@app.route("/", methods=["GET","POST"])
def login():
    if request.method == "POST":
        email = request.form["email"].strip().lower()
        digest = config["accounts"].get(email)
        rows = []
        if digest and check_password_hash(digest, request.form["password"]):
            rows = query("SELECT UserID FROM `USER` WHERE Email=%s AND Status='active'", email)
        if rows:
            session.clear()
            session["uid"] = rows[0]["UserID"]
            return redirect("/clubs")
        flash("Check your email and password.", "error")
    return render_template("index.html", page="Sign in")


@app.post("/logout")
def logout():
    session.clear()
    return redirect("/")


@app.get("/<page>")
def dashboard(page):
    data = {}
    if page == "clubs":
        data["clubs"] = query("""SELECT v.*, m.Role FROM v_club_summary v LEFT JOIN MEMBERSHIP m
            ON v.ClubID=m.ClubID AND m.UserID=%s WHERE v.Status='active' ORDER BY v.ClubName""",g.uid)
    elif page == "events":
        data["events"] = query("""SELECT e.*, c.ClubName,b.BuildingName,r.Capacity,
            (SELECT COUNT(*) FROM RSVP WHERE EventID=e.EventID) AS seats,
            EXISTS(SELECT 1 FROM RSVP WHERE EventID=e.EventID AND UserID=%s) AS signed
            FROM `EVENT` e JOIN CLUB c USING(ClubID) JOIN ROOM r USING(BuildingID,RoomNumber)
            JOIN BUILDING b USING(BuildingID)
            ORDER BY (e.Status='scheduled' AND e.StartTime>%s) DESC,
            CASE WHEN e.StartTime>%s THEN e.StartTime END, e.StartTime DESC""",g.uid,g.now,g.now)
    elif page == "management" and (g.admin or g.clubs):
        data["rooms"] = query("""SELECT BuildingID, BuildingName, RoomNumber, Capacity
            FROM ROOM JOIN BUILDING USING(BuildingID) WHERE Status='active' ORDER BY BuildingName, RoomNumber""")
        data["events"] = query("""SELECT e.*, c.ClubName FROM `EVENT` e JOIN CLUB c USING(ClubID)
            WHERE e.Status='scheduled' AND e.StartTime>%s AND c.Status='active'
            AND (%s OR e.ClubID IN (SELECT ClubID FROM MEMBERSHIP WHERE UserID=%s AND Role='officer'))
            ORDER BY e.StartTime""",g.now,g.admin,g.uid)
        if g.admin:
            data["pending"] = query(REPORTS["Pending applications"])
            data["categories"] = query("SELECT * FROM CATEGORY")
            data["advisors"] = query("SELECT * FROM ADVISOR")
    elif page == "reports" and g.admin:
        selected = request.args.get("q", "Club summary")
        if selected not in REPORTS:
            abort(404)
        data.update(selected=selected, reports=REPORTS, rows=query(REPORTS[selected]))
    else:
        abort(403)
    return render_template("index.html",page=page.title(),**data)


def require(ok, message):
    if not ok:
        raise ValueError(message)


@app.post("/action/<action>")
def change(action):
    f = request.form
    key = f.get("id", type=int)
    dest = "/management"
    try:
        if action in ("join","leave"):
            dest = "/clubs"
            if g.admin:
                abort(403)
            if action == "join":
                count = query("""INSERT INTO MEMBERSHIP(UserID,ClubID,JoinDate)
                    SELECT %s,ClubID,%s FROM CLUB WHERE ClubID=%s AND Status='active'""",g.uid,g.now.date(),key)
            else:
                count = query("DELETE FROM MEMBERSHIP WHERE UserID=%s AND ClubID=%s AND Role='member'",g.uid,key)
            require(count, "Membership cannot be changed.")
            message = "You joined the club." if action=="join" else "You left the club."
        elif action in ("rsvp","withdraw"):
            dest = "/events"
            if g.admin:
                abort(403)
            event = query("SELECT * FROM `EVENT` WHERE EventID=%s AND Status='scheduled' AND StartTime>%s FOR UPDATE",key,g.now)
            require(event, "Registration is closed.")
            if action == "rsvp":
                query("INSERT INTO RSVP(UserID,EventID) VALUES (%s,%s)",g.uid,key)
                message = "Your seat is reserved."
            else:
                require(query("DELETE FROM RSVP WHERE UserID=%s AND EventID=%s AND CheckInTime IS NULL",g.uid,key),
                        "No open reservation.")
                message = "Reservation cancelled."
        elif action == "approve" and g.admin:
            query("CALL sp_approve_application(%s,%s,%s,%s,%s)",key,g.uid,f["category"],f["advisor"],"")
            message = "Club approved. Its applicant is now the first officer."
        elif action in ("new","rename","cancel"):
            title = f.get("title","").strip()
            if action != "cancel":
                require(0<len(title)<=150, "Enter a title of 1–150 characters.")
            allowed = [c["ClubID"] for c in g.clubs]
            if action == "new":
                if key not in allowed:
                    abort(403)
                try:
                    start,end = [datetime.strptime(f[k],"%Y-%m-%dT%H:%M") for k in ("start","end")]
                    building,room = f["room"].split(":",1)
                except ValueError:
                    raise ValueError("Check the room and times.") from None
                require(end>start, "End time must be after start time.")
                require(start>g.now, "Choose a future start time.")
                term = query("SELECT SemesterID FROM SEMESTER WHERE %s BETWEEN StartDate AND EndDate",start.date())
                require(term, "Choose a start date within a listed semester.")
                require(query("SELECT Capacity FROM ROOM WHERE BuildingID=%s AND RoomNumber=%s AND Status='active' FOR UPDATE",
                              building,room),"Room unavailable.")
                query("""INSERT INTO `EVENT`(Title,StartTime,EndTime,ClubID,BuildingID,RoomNumber,SemesterID)
                    VALUES (%s,%s,%s,%s,%s,%s,%s)""",title,start,end,key,building,room,term[0]["SemesterID"])
                message = "Event scheduled."
            else:
                rows = query("SELECT ClubID FROM `EVENT` WHERE EventID=%s AND Status='scheduled' AND StartTime>%s FOR UPDATE",key,g.now)
                if not rows or rows[0]["ClubID"] not in allowed:
                    abort(403)
                if action == "rename":
                    query("UPDATE `EVENT` SET Title=%s WHERE EventID=%s",title,key)
                    message = "Title updated."
                else:
                    query("UPDATE `EVENT` SET Status='cancelled' WHERE EventID=%s",key)
                    message = "Event cancelled. History retained."
        else:
            abort(403)
        g.db.commit()
        flash(message,"success")
    except ValueError as err:
        flash(str(err),"error")
    except pymysql.MySQLError as err:
        flash(err.args[1] if err.args[0]==1644 else
              "Already registered or duplicate record." if err.args[0]==1062 else "Could not save. Check your selections.","error")
    return redirect(dest)


@app.errorhandler(pymysql.MySQLError)
def offline(error):
    return "Database unavailable. Check the Cloud SQL proxy and credentials.",503
