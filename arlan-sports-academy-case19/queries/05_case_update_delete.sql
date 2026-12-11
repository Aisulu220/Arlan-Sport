SET search_path TO academy19, public;

-- C01. Спортшының жаттығуға қатысу деңгейі.
SELECT full_name,marked,attendance_pct,
       CASE WHEN marked=0 THEN 'Дерек жоқ' WHEN attendance_pct>=85 THEN 'Жоғары'
            WHEN attendance_pct>=65 THEN 'Орташа' ELSE 'Төмен' END AS commitment
FROM attendance_rates ORDER BY attendance_pct ASC NULLS LAST,athlete_id LIMIT 16;
-- C02. Абонементтің төлем күйі.
SELECT id,fee_kzt,paid_kzt,
       CASE WHEN paid_kzt=0 THEN 'Төленбеген' WHEN balance_kzt>0 THEN 'Ішінара'
            ELSE 'Төленген' END AS payment_status
FROM membership_balance ORDER BY balance_kzt DESC,id LIMIT 12;
-- C03. Бүгінгі медициналық рұқсат.
SELECT id,full_name,
       CASE clearance_on(id,CURRENT_DATE) WHEN 'approved' THEN 'Жарамды'
            WHEN 'restricted' THEN 'Шектеулі' WHEN 'revoked' THEN 'Қайтарылған'
            WHEN 'expired' THEN 'Мерзімі өткен' ELSE 'Тіркелмеген' END AS clearance
FROM athletes ORDER BY id LIMIT 24;
-- C04. Командадағы бос орындар.
SELECT t.name,t.capacity,count(m.id) AS members,
       CASE WHEN count(m.id)=t.capacity THEN 'Толық' WHEN count(m.id)>=t.capacity*0.8 THEN 'Аз орын'
            ELSE 'Бос орын бар' END AS capacity_status
FROM teams t LEFT JOIN team_members m ON m.team_id=t.id AND m.left_on IS NULL
GROUP BY t.id ORDER BY t.id;

-- Бұл демонстрациялық өзгерістер ROLLBACK арқылы қайтарылады.
BEGIN;
SET LOCAL search_path TO academy19, public;

UPDATE athletes SET city='Алматы' WHERE id=2 RETURNING id,city;
UPDATE coaches SET active=false WHERE id=3 RETURNING id,active;

CREATE TEMP TABLE result_demo AS SELECT id,place,score FROM results WHERE id<=5;
ALTER TABLE result_demo ADD COLUMN audit_note text DEFAULT 'тексеру';
ALTER TABLE result_demo RENAME COLUMN score TO points;
DELETE FROM result_demo WHERE id=1 RETURNING id,place;
SELECT * FROM result_demo ORDER BY id;
DROP TABLE result_demo;
ROLLBACK;
