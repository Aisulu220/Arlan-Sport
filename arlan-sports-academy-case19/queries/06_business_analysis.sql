SET search_path TO academy19, public;

-- A01. Спортшылар рейтингі. Алтынға 3, күміске 2, қолаға 1 ұпай.
WITH tally AS (
    SELECT a.id,a.full_name,count(*) AS starts,count(w.id) AS medals,
           count(*) FILTER (WHERE w.medal='gold') AS gold,
           coalesce(sum(CASE w.medal WHEN 'gold' THEN 3 WHEN 'silver' THEN 2 WHEN 'bronze' THEN 1 ELSE 0 END),0) AS points
    FROM results r JOIN athletes a ON a.id=r.athlete_id JOIN competition_categories cc ON cc.id=r.category_id
    JOIN competitions c ON c.id=cc.competition_id LEFT JOIN awards w ON w.result_id=r.id
    WHERE c.starts_on>=DATE '2025-01-01' AND c.starts_on<DATE '2026-01-01'
    GROUP BY a.id HAVING count(*)>=2
)
SELECT dense_rank() OVER (ORDER BY points DESC,gold DESC) AS rank, full_name,starts,medals,gold,points
FROM tally ORDER BY rank,id LIMIT 15;
-- A02. Спорт түрлері бойынша медальдар.
SELECT s.name,count(w.id) AS medals,count(*) FILTER (WHERE w.medal='gold') AS gold,
       count(*) FILTER (WHERE w.medal='silver') AS silver,count(*) FILTER (WHERE w.medal='bronze') AS bronze
FROM awards w JOIN results r ON r.id=w.result_id JOIN competition_categories cc ON cc.id=r.category_id
JOIN competitions c ON c.id=cc.competition_id JOIN sports s ON s.id=c.sport_id
WHERE w.awarded_on>=DATE '2025-01-01' AND w.awarded_on<DATE '2026-01-01'
GROUP BY s.id HAVING count(*)>=5 ORDER BY medals DESC,s.name;
-- A03. Командалар бойынша жаттығуға қатысу пайызы.
SELECT t.name,count(*) AS marked,count(*) FILTER (WHERE a.status='present') AS present,
       round(100.0*count(*) FILTER (WHERE a.status='present')/count(*),2) AS attendance_pct
FROM attendance a JOIN training_sessions x ON x.id=a.session_id JOIN teams t ON t.id=x.team_id
WHERE x.status='completed' AND a.status IN ('present','absent','excused')
  AND x.starts_at>=DATE '2025-01-01' AND x.starts_at<DATE '2026-01-01'
GROUP BY t.id HAVING count(*)>=30 ORDER BY attendance_pct DESC,t.id;
-- A04. Жаттықтырушы командаларының спорттық нәтижесі.
SELECT c.full_name,count(*) AS starts,count(w.id) AS medals,
       round(100.0*count(w.id)/count(*),2) AS medal_pct,
       round(avg(r.score),2) AS avg_score,min(r.score) AS min_score,max(r.score) AS max_score
FROM results r JOIN team_members m ON m.id=r.team_member_id
JOIN teams t ON t.id=m.team_id JOIN coaches c ON c.id=t.coach_id
JOIN competition_categories cc ON cc.id=r.category_id JOIN competitions x ON x.id=cc.competition_id
LEFT JOIN awards w ON w.result_id=r.id
WHERE x.starts_on>=DATE '2025-01-01' AND x.starts_on<DATE '2026-01-01'
GROUP BY c.id HAVING count(*)>=10 ORDER BY medal_pct DESC,avg_score DESC,c.id;

-- B01. Қатысу, медаль және медициналық мәртебе бойынша жиынтық.
SELECT (SELECT count(*) FROM attendance a JOIN training_sessions s ON s.id=a.session_id
        WHERE s.status='completed' AND a.status='present') AS present,
       (SELECT count(*) FROM attendance a JOIN training_sessions s ON s.id=a.session_id
        WHERE s.status='completed' AND a.status IN ('present','absent','excused')) AS marked,
       (SELECT count(*) FROM awards) AS medals,
       (SELECT count(*) FROM athletes WHERE clearance_on(id,CURRENT_DATE)='approved') AS approved,
       (SELECT sum(balance_kzt) FROM membership_balance WHERE balance_kzt>0) AS debt_kzt;
-- B02. Медициналық мәртебе бойынша спортшылар саны.
SELECT clearance_on(id,CURRENT_DATE) AS clearance,count(*) AS athletes
FROM athletes GROUP BY 1 ORDER BY athletes DESC;
