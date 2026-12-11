BEGIN;
SET LOCAL search_path TO academy19, public;

INSERT INTO sports(name,format,olympic,description) VALUES
('Футбол','team',true,'Командалық ойын'),('Баскетбол','team',true,'Доппен ойын'),
('Волейбол','team',true,'Тормен ойналатын спорт'),('Жүзу','individual',true,'Судағы спорт'),
('Жеңіл атлетика','individual',true,'Жүгіру және секіру'),('Бокс','individual',true,'Жекпе-жек'),
('Дзюдо','individual',true,'Күрес түрі'),('Теннис','individual',true,'Ракеткамен ойын'),
('Үстел теннисі','individual',true,'Ракеткамен ойын'),('Футзал','team',false,'Залдағы футбол');

INSERT INTO athletes(full_name,birth_date,city,email,joined_on)
SELECT (ARRAY['Айару','Данияр','Аружан','Әлихан','Мадина','Нұрасыл','Айбек','Аяулым'])[(n-1)%8+1]
       || ' ' || (ARRAY['Әбілов','Серік','Иманов','Ермек','Нұрланов','Жақып','Мұрат'])[(n-1)%7+1]
       || ' ' || lpad(n::text,3,'0'),
       DATE '1996-01-01'+(n*79)%4000,
       (ARRAY['Алматы','Астана','Шымкент','Қарағанды','Тараз'])[(n-1)%5+1],
       'athlete'||n||'@example.test', DATE '2024-01-01'+n
FROM generate_series(1,180) AS g(n) ORDER BY n;

INSERT INTO coaches(sport_id,full_name,qualification,years_experience)
SELECT s.id,(ARRAY['Арман','Зарина','Мұрат'])[(n+s.id-1)%3+1]||' '||'Бапкер '||s.id||'.'||n,
       (ARRAY['Ұлттық санат','Жоғары санат','Клуб санаты'])[n],4+(s.id*3+n*2)%18
FROM sports s CROSS JOIN generate_series(1,3) g(n) ORDER BY s.id,n;

INSERT INTO facilities(name,city,capacity,indoor)
SELECT 'Спорт кешені '||n,
       (ARRAY['Алматы','Астана','Шымкент','Қарағанды','Тараз'])[(n-1)%5+1],
       32+n*4,n%3<>0 FROM generate_series(1,30) g(n) ORDER BY n;
INSERT INTO teams(sport_id,coach_id,name,level,capacity)
SELECT s.id,c.id,s.name||' — '||(ARRAY['Негізгі топ','Дайындық тобы'])[n],
       (ARRAY['senior','reserve'])[n],18
FROM sports s CROSS JOIN generate_series(1,2) g(n)
JOIN coaches c ON c.sport_id=s.id AND c.id=(s.id-1)*3+n ORDER BY s.id,n;

INSERT INTO team_members(team_id,athlete_id,joined_on,role)
SELECT ((a.id-1)/9)+1,a.id,DATE '2024-08-01'+a.id%60,
       CASE WHEN (a.id-1)%9=0 THEN 'captain' ELSE 'member' END
FROM athletes a ORDER BY a.id;

INSERT INTO medical_clearances(athlete_id,valid_from,valid_until,status,reference,issued_by)
SELECT id,DATE '2024-12-01',DATE '2025-12-31','approved','HIST-'||id,'Оқу клиникасы'
FROM athletes ORDER BY id;
INSERT INTO medical_clearances(athlete_id,valid_from,valid_until,status,reference,issued_by)
SELECT id,least(CURRENT_DATE,DATE '2026-12-31'),CURRENT_DATE+90+(id%12),
       CASE WHEN id%13=0 THEN 'restricted' ELSE 'approved' END,
       'DEMO-'||id,'Академияның оқу медпункті'
FROM athletes WHERE id<=20 ORDER BY id;

INSERT INTO competitions(sport_id,facility_id,name,starts_on,level)
SELECT s.id, (s.id-1)*3+n, s.name||' кубогы '||n,
       (DATE '2025-02-12'+(n-1)*interval '4 months')::date+s.id,
       (ARRAY['city','regional','national'])[n]
FROM sports s CROSS JOIN generate_series(1,3) g(n) ORDER BY s.id,n;
INSERT INTO competitions(sport_id,facility_id,name,starts_on,level)
SELECT id,id,'Ашық '||name||' жарысы',CURRENT_DATE+20+id,'city'
FROM sports ORDER BY id;

INSERT INTO competition_categories(competition_id,name,min_age,max_age,scoring_rule)
SELECT c.id,(ARRAY['А тобы','B тобы'])[n],16,65,'points'
FROM competitions c CROSS JOIN generate_series(1,2) g(n) ORDER BY c.id,n;

WITH eligible AS (
    SELECT cc.id AS category_id, tm.athlete_id,tm.id AS member_id,
           row_number() OVER (PARTITION BY cc.id ORDER BY
                 (tm.athlete_id*13+cc.id*7)%37,tm.id) AS pos
    FROM competition_categories cc JOIN competitions c ON c.id=cc.competition_id
    JOIN teams t ON t.sport_id=c.sport_id JOIN team_members tm ON tm.team_id=t.id
    WHERE c.id<=30 AND (tm.athlete_id+cc.id)%2=0
)
INSERT INTO results(category_id,athlete_id,team_member_id,place,score)
SELECT category_id,athlete_id,member_id,pos,108-7*pos+(category_id%5)*0.25
FROM eligible ORDER BY category_id,pos;

INSERT INTO awards(result_id,medal,award_name,awarded_on)
SELECT r.id,(ARRAY['gold','silver','bronze'])[r.place],
       (ARRAY['Алтын медаль','Күміс медаль','Қола медаль'])[r.place],c.starts_on
FROM results r JOIN competition_categories cc ON cc.id=r.category_id
JOIN competitions c ON c.id=cc.competition_id WHERE r.place<=3 ORDER BY r.id;

INSERT INTO training_sessions(team_id,coach_id,facility_id,starts_at,duration_min,topic,status)
SELECT t.id,t.coach_id,t.id,
       CASE WHEN n<=18 THEN timestamp '2025-01-14 17:00' + (n-1)*interval '19 days'
            + (t.id%4)*interval '30 minutes'
            ELSE CURRENT_DATE + (n-18)*3 + time '17:00' END,
       60+t.id%3*15,(ARRAY['Техника','Төзімділік','Бақылау жаттығуы','Тактика'])[(n-1)%4+1],
       CASE WHEN n<=18 THEN 'completed' ELSE 'scheduled' END
FROM teams t CROSS JOIN generate_series(1,19) g(n) ORDER BY n,t.id;

INSERT INTO attendance(session_id,athlete_id,status,marked_at)
SELECT x.id,m.athlete_id,
       CASE WHEN (x.id+m.athlete_id*5)%19=0 THEN 'excused'
            WHEN (x.id+m.athlete_id*3)%13<(x.team_id%4)+1 THEN 'absent'
            ELSE 'present' END,x.starts_at + interval '20 minutes'
FROM training_sessions x JOIN team_members m ON m.team_id=x.team_id
WHERE x.status='completed' AND (m.athlete_id+x.id/20)%2=0
ORDER BY x.id,m.athlete_id;

INSERT INTO memberships(athlete_id,plan_name,starts_on,ends_on,fee_kzt,status)
SELECT id,(ARRAY['Көктемгі','Күзгі'])[n],
       (ARRAY[DATE '2025-01-01',DATE '2025-07-01'])[n],
       (ARRAY[DATE '2025-06-30',DATE '2025-12-31'])[n],
       50000+(id%7)*3500,'expired'
FROM athletes CROSS JOIN generate_series(1,2) g(n) ORDER BY id,n;
INSERT INTO payments(membership_id,amount_kzt,paid_on,method,reference)
SELECT id,CASE WHEN id%15=0 THEN fee_kzt/2 ELSE fee_kzt END,
       starts_on+(id%11),(ARRAY['card','cash','transfer'])[(id-1)%3+1],'PAY-'||id
FROM memberships WHERE id%17<>0 ORDER BY id;
INSERT INTO competitions(sport_id,facility_id,name,starts_on,level)
VALUES(1,1,'Футбол бойынша оқу финалы',DATE '2025-11-20','city');
INSERT INTO competition_categories(competition_id,name,min_age,max_age,scoring_rule)
SELECT id,'Финал',16,65,'points' FROM competitions WHERE name='Футбол бойынша оқу финалы';
INSERT INTO attendance(session_id,athlete_id,status)
SELECT x.id,m.athlete_id,'expected' FROM training_sessions x JOIN team_members m ON m.team_id=x.team_id
WHERE x.status='scheduled' ORDER BY x.id,m.athlete_id;
COMMIT;

