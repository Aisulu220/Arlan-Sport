SET search_path TO academy19, public;

-- F01. Спортшылар тіркелген қалалар.
SELECT DISTINCT city FROM athletes ORDER BY city;
-- F02. Тәжірибесі мен санаты бойынша жаттықтырушылар.
SELECT id,full_name,qualification,years_experience FROM coaches
WHERE years_experience BETWEEN 8 AND 18
  AND (qualification='Ұлттық санат' OR qualification='Жоғары санат') AND NOT (active=false)
ORDER BY years_experience DESC,id LIMIT 12;
-- F03. Жабық кешендер және сыйымдылық.
SELECT id,name,city,capacity FROM facilities WHERE indoor AND capacity BETWEEN 60 AND 120
ORDER BY capacity,id LIMIT 12;
-- F04. Спорт түрлерінің форматы.
SELECT name,format,olympic FROM sports WHERE format IN ('team','mixed') ORDER BY name;
-- F05. Алматы спортшылары.
SELECT full_name,city,joined_on FROM athletes WHERE city LIKE 'Алма%' AND active
ORDER BY joined_on DESC LIMIT 12;
-- F06. Жақын жаттығулар.
SELECT team_id,topic,starts_at,duration_min FROM training_sessions
WHERE starts_at BETWEEN localtimestamp AND localtimestamp+interval '30 days'
  AND status='scheduled' ORDER BY starts_at,id LIMIT 12;
-- F07. Жүлделі нәтижелер.
SELECT id,category_id,athlete_id,place,score FROM results WHERE place IN (1,2,3)
  AND score>=80 ORDER BY score DESC,id LIMIT 12;
-- F08. Қолма-қол және карта төлемдері.
SELECT reference,amount_kzt,paid_on,method FROM payments
WHERE method IN ('card','cash') AND amount_kzt BETWEEN 50000 AND 65000
ORDER BY paid_on DESC,id LIMIT 12;
