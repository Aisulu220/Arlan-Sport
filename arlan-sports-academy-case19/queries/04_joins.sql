SET search_path TO academy19, public;

-- J01. Жаттығу жоспары: команда, спорт, жаттықтырушы, кешен.
SELECT x.id,t.name AS team,s.name AS sport,c.full_name AS coach,f.name AS facility,x.starts_at
FROM training_sessions x JOIN teams t ON t.id=x.team_id
JOIN sports s ON s.id=t.sport_id JOIN coaches c ON c.id=x.coach_id
JOIN facilities f ON f.id=x.facility_id
WHERE x.status='scheduled' ORDER BY x.starts_at,x.id LIMIT 12;
-- J02. Нәтижелер мен медальдар. LEFT JOIN жүлдесіз нәтижені де сақтайды.
SELECT r.id,a.full_name,t.name AS team,c.name AS competition,cc.name AS category,r.place,w.medal
FROM results r JOIN athletes a ON a.id=r.athlete_id
JOIN team_members tm ON tm.id=r.team_member_id JOIN teams t ON t.id=tm.team_id
JOIN competition_categories cc ON cc.id=r.category_id
JOIN competitions c ON c.id=cc.competition_id
LEFT JOIN awards w ON w.result_id=r.id
ORDER BY c.starts_on DESC,cc.id,r.place LIMIT 16;
-- J03. Команда бекітілмеген жаттықтырушылар.
SELECT c.id,c.full_name,s.name AS sport FROM teams t
RIGHT JOIN coaches c ON c.id=t.coach_id JOIN sports s ON s.id=c.sport_id
WHERE t.id IS NULL ORDER BY c.id;
-- J04. Айлық төлемдер мен жарыстардың күнтізбесін салыстыру.
WITH p AS (
    SELECT date_trunc('month',paid_on)::date AS month,count(*) AS payments FROM payments GROUP BY 1
), c AS (
    SELECT date_trunc('month',starts_on)::date AS month,count(*) AS competitions FROM competitions GROUP BY 1
)
SELECT coalesce(p.month,c.month) AS month,coalesce(p.payments,0) AS payments,
       coalesce(c.competitions,0) AS competitions
FROM p FULL OUTER JOIN c USING(month) ORDER BY month;
-- J05. Команда құрамы және тіркелген күн.
SELECT t.name AS team,a.full_name,m.role,m.joined_on
FROM team_members m JOIN athletes a ON a.id=m.athlete_id
JOIN teams t ON t.id=m.team_id WHERE m.left_on IS NULL
ORDER BY t.id,m.joined_on,a.id LIMIT 20;
-- J06. Ең жақын жаттығулардағы тіркелген спортшылар саны.
SELECT s.id,s.topic,s.starts_at,count(x.id) AS roster
FROM training_sessions s LEFT JOIN attendance x ON x.session_id=s.id
WHERE s.status='scheduled' GROUP BY s.id ORDER BY s.starts_at,s.id LIMIT 12;
-- J07. Абонементтер бойынша төлем қалдығы.
SELECT a.full_name,b.plan_name,b.fee_kzt,b.paid_kzt,b.balance_kzt
FROM membership_balance b JOIN athletes a ON a.id=b.athlete_id
WHERE b.balance_kzt>0 ORDER BY b.balance_kzt DESC,b.id LIMIT 15;
-- J08. Жарыс пен жаттығу күнтізбесі UNION ALL арқылы.
SELECT * FROM (
    SELECT c.starts_on AS day,c.name AS item,s.name AS sport,'Жарыс' AS kind,c.id
    FROM competitions c JOIN sports s ON s.id=c.sport_id
    UNION ALL
    SELECT x.starts_at::date,x.topic,s.name,'Жаттығу',x.id
    FROM training_sessions x JOIN teams t ON t.id=x.team_id JOIN sports s ON s.id=t.sport_id
) events ORDER BY day DESC,kind,id LIMIT 16;
