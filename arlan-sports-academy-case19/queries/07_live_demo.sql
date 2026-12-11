-- Блокты BEGIN-нен ROLLBACK-қа дейін тұтас іске қосыңыз.
-- Дайын деректердегі 001 спортшысының оқу финалындағы нәтижесін көрсетеді.
BEGIN;

SELECT a.full_name, academy19.clearance_on(a.id, c.starts_on) AS clearance
FROM academy19.athletes a
CROSS JOIN academy19.competitions c
WHERE a.id = 1 AND c.name = 'Футбол бойынша оқу финалы';

SELECT academy19.record_result(cc.id, 1, 1, 97.5) AS new_result_id
FROM academy19.competition_categories cc
JOIN academy19.competitions c ON c.id = cc.competition_id
WHERE c.name = 'Футбол бойынша оқу финалы'
  AND cc.name = 'Финал'
  AND NOT EXISTS (
      SELECT 1 FROM academy19.results r
      WHERE r.category_id = cc.id AND (r.athlete_id = 1 OR r.place = 1)
  );

SELECT r.id, a.full_name, c.name AS competition, r.place, r.score, w.medal
FROM academy19.results r
JOIN academy19.athletes a ON a.id = r.athlete_id
JOIN academy19.competition_categories cc ON cc.id = r.category_id
JOIN academy19.competitions c ON c.id = cc.competition_id
LEFT JOIN academy19.awards w ON w.result_id = r.id
WHERE c.name = 'Футбол бойынша оқу финалы' AND cc.name = 'Финал'
ORDER BY r.place;

ROLLBACK;
