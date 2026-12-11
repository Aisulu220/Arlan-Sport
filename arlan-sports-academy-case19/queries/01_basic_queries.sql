-- Әр SELECT сұранысын жеке іске қосыңыз.
SELECT id, full_name, city, active
FROM academy19.athletes
ORDER BY id;

SELECT id, name, capacity
FROM academy19.teams
ORDER BY id;

SELECT
    (SELECT COUNT(*) FROM academy19.athletes) AS athletes,
    (SELECT COUNT(*) FROM academy19.teams) AS teams,
    (SELECT COUNT(*) FROM academy19.training_sessions) AS training_sessions,
    (SELECT COUNT(*) FROM academy19.results) AS competition_results,
    (SELECT COUNT(*) FROM academy19.awards) AS medals;
