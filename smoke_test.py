import sys,json,types
from unittest.mock import MagicMock
from werkzeug.security import generate_password_hash
sys.path.insert(0,'Group6_AppEngine')
m=MagicMock()
sys.modules['google.cloud']=m
sys.modules['google']=types.SimpleNamespace(cloud=m)
m.secretmanager.SecretManagerServiceClient.return_value.access_secret_version.return_value.payload.data=json.dumps(dict(session='test',accounts={k:generate_password_hash('p') for k in 'abc'}))
import main,sqlite3,hashlib,datetime
from flask import g
db=sqlite3.connect(':memory:',detect_types=sqlite3.PARSE_DECLTYPES)
db.row_factory=sqlite3.Row
db.create_function("SHA2",2,lambda a,b:a)
db.executescript("""
create table USER(UserID,Name,UserType,Status,Email,PasswordHash);
insert into USER values(1,'Emma','student','active','a','p'),(2,'Admin','admin','active','b','p'),(3,'John','student','active','c','p');
create table MEMBERSHIP(UserID int,ClubID int,Role default 'member',JoinDate);
insert into MEMBERSHIP values(1,1,'officer',1);
create table CLUB(ClubID int,ClubName,Status,CategoryID int);
insert into CLUB values(1,'Robotics Club','active',1);
create table CATEGORY(CategoryID int,CategoryName);
insert into CATEGORY values(1,'Technology');
create table ADVISOR(AdvisorID int,Name);
insert into ADVISOR values(1,'Prof');
create table CLUB_APPLICATION(ApplicationID,ProposedName,SubmittedAt,SubmittedBy,Status);
insert into CLUB_APPLICATION values(1,'Chess',1,1,'pending');
create table BUILDING(BuildingID int,BuildingName);
insert into BUILDING values(1,'Hall');
create table ROOM(BuildingID int,RoomNumber,Capacity,Status);
insert into ROOM values(1,'101',4,'active');
create table SEMESTER(SemesterID int,SemesterName,StartDate,EndDate);
insert into SEMESTER values(1,'Fall 2026','2020','2099');
create table EVENT(EventID integer primary key,Title,StartTime timestamp,EndTime timestamp,ClubID int,BuildingID int,RoomNumber,SemesterID int,Status default 'scheduled');
create table RSVP(EventID int,UserID int,CheckInTime);
create view v_club_summary as select CLUB.*, 'Technology' CategoryName, 'Prof' AdvisorName,1 NumMembers from CLUB;
""")
def q(sql,*a):
 g.db=db
 c=db.execute(sql.replace('%s','?').replace(' FOR UPDATE',''),a)
 return [dict(x) for x in c] if c.description else c.rowcount
main.query=q
main.app.teardown_request_funcs.clear()
main.app.testing=True
c=main.app.test_client()
def post(url,**data):
 with c.session_transaction() as s: data['token']=s['token']
 r=c.post(url,data=data,follow_redirects=True)
 assert r.status_code==200,(url,r.status_code)
 return r.text
def login(email):
 c.get('/')
 post('/',email=email,password='p')
login('a')
assert c.get('/reports').status_code==403
assert c.get('/management').status_code==200
event=dict(id=1,room='1:101',title='Study',start='2090-10-10T15:00',end='2090-10-10T16:00')
assert 'scheduled' in post('/action/new',**event)
assert 'End time must' in post('/action/new',**dict(event,end=event['start']))
assert 'Updated' in post('/action/rename',id=1,title='Updated')
assert 'reserved' in post('/action/rsvp',id=1)
assert 'Reservation cancelled' in post('/action/withdraw',id=1)
assert 'Event cancelled' in post('/action/cancel',id=1)
login('c')
assert c.get('/management').status_code==403
assert 'joined' in post('/action/join',id=1)
assert 'left' in post('/action/leave',id=1)
login('b')
for page in ['events','management','clubs']:assert c.get('/'+page).status_code==200
for name in main.REPORTS:assert c.get('/reports',query_string={'q':name}).status_code==200
assert c.post('/action/new').status_code==400
c.get('/'); assert 'Check your email' in post('/',email='a',password='wrong')
print('PASS: Flask route checks with simulated data')
