BEGIN;
SET LOCAL search_path TO academy19, public;

CREATE FUNCTION clearance_on(p_athlete integer,p_day date)
RETURNS text LANGUAGE sql STABLE SET search_path TO academy19, public AS $$
    SELECT coalesce((
        SELECT CASE WHEN valid_until<p_day THEN 'expired' ELSE status END
        FROM medical_clearances WHERE athlete_id=p_athlete AND valid_from<=p_day
        ORDER BY valid_from DESC,id DESC LIMIT 1
    ),'missing');
$$;

CREATE FUNCTION assign_athlete(p_team integer,p_athlete integer)
RETURNS integer LANGUAGE plpgsql SET search_path TO academy19, public AS $$
DECLARE
    chosen teams%ROWTYPE;
    member_key integer;
BEGIN
    SELECT * INTO chosen FROM teams WHERE id=p_team AND active FOR UPDATE;
    IF NOT FOUND OR NOT EXISTS (SELECT 1 FROM athletes WHERE id=p_athlete AND active) THEN
        RAISE EXCEPTION 'Белсенді команда мен спортшыны таңдаңыз.';
    END IF;
    IF clearance_on(p_athlete,CURRENT_DATE)<>'approved' THEN
        RAISE EXCEPTION 'Спортшының жарамды медициналық рұқсаты жоқ.';
    END IF;
    IF EXISTS (SELECT 1 FROM team_members WHERE team_id=p_team AND athlete_id=p_athlete AND left_on IS NULL) THEN
        RAISE EXCEPTION 'Спортшы осы команданың құрамында бар.';
    END IF;
    IF (SELECT count(*) FROM team_members WHERE team_id=p_team AND left_on IS NULL)>=chosen.capacity THEN
        RAISE EXCEPTION 'Командада бос орын жоқ.';
    END IF;
    INSERT INTO team_members(team_id,athlete_id) VALUES(p_team,p_athlete) RETURNING id INTO member_key;
    INSERT INTO attendance(session_id,athlete_id,status)
    SELECT id,p_athlete,'expected' FROM training_sessions
    WHERE team_id=p_team AND status='scheduled' AND starts_at>=localtimestamp
    ON CONFLICT(session_id,athlete_id) DO NOTHING;
    RETURN member_key;
END; $$;

CREATE FUNCTION schedule_training(p_team integer,p_facility integer,p_start timestamp,
                                  p_minutes integer,p_topic text)
RETURNS integer LANGUAGE plpgsql SET search_path TO academy19, public AS $$
DECLARE
    chosen teams%ROWTYPE;
    venue facilities%ROWTYPE;
    session_key integer;
    scheduled_period tsrange;
BEGIN
    IF p_start IS NULL OR p_start<localtimestamp OR p_minutes IS NULL
       OR p_minutes NOT BETWEEN 30 AND 240 OR btrim(coalesce(p_topic,''))='' THEN
        RAISE EXCEPTION 'Болашақ күнді, 30–240 минутты және тақырыпты енгізіңіз.';
    END IF;
    SELECT * INTO chosen FROM teams WHERE id=p_team AND active FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'Белсенді команданы таңдаңыз.'; END IF;
    PERFORM 1 FROM coaches WHERE id=chosen.coach_id AND active FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'Команданың жаттықтырушысы қолжетімсіз.'; END IF;
    SELECT * INTO venue FROM facilities WHERE id=p_facility AND active FOR UPDATE;
    IF NOT FOUND OR venue.capacity<chosen.capacity THEN
        RAISE EXCEPTION 'Команданың сыйымдылығына сай белсенді кешенді таңдаңыз.';
    END IF;
    scheduled_period := tsrange(p_start,p_start+make_interval(mins=>p_minutes),'[)');
    IF EXISTS (
        SELECT 1 FROM training_sessions s WHERE s.status<>'cancelled'
          AND (s.facility_id=p_facility OR s.coach_id=chosen.coach_id OR s.team_id=p_team)
          AND tsrange(s.starts_at,s.starts_at+make_interval(mins=>s.duration_min),'[)') && scheduled_period
    ) THEN RAISE EXCEPTION 'Бұл уақытта команда, жаттықтырушы немесе кешен бос емес.'; END IF;

    INSERT INTO training_sessions(team_id,coach_id,facility_id,starts_at,duration_min,topic)
    VALUES(p_team,chosen.coach_id,p_facility,p_start,p_minutes,btrim(p_topic))
    RETURNING id INTO session_key;
    INSERT INTO attendance(session_id,athlete_id)
    SELECT session_key,m.athlete_id FROM team_members m JOIN athletes a ON a.id=m.athlete_id
    WHERE m.team_id=p_team AND a.active AND m.joined_on<=p_start::date AND (m.left_on IS NULL OR m.left_on>p_start::date);
    RETURN session_key;
END; $$;

CREATE FUNCTION mark_attendance(p_session integer,p_athlete integer,p_status text)
RETURNS integer LANGUAGE plpgsql SET search_path TO academy19, public AS $$
DECLARE
    chosen training_sessions%ROWTYPE;
    mark_key integer;
BEGIN
    IF p_status IS NULL OR p_status NOT IN ('present','absent','excused') THEN
        RAISE EXCEPTION 'Қатысу мәртебесін таңдаңыз.';
    END IF;
    SELECT * INTO chosen FROM training_sessions WHERE id=p_session FOR UPDATE;
    IF NOT FOUND OR chosen.status='cancelled' OR chosen.starts_at>localtimestamp THEN
        RAISE EXCEPTION 'Өткен немесе басталған жаттығуды таңдаңыз.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM team_members WHERE team_id=chosen.team_id AND athlete_id=p_athlete
                   AND joined_on<=chosen.starts_at::date AND (left_on IS NULL OR left_on>chosen.starts_at::date)) THEN
        RAISE EXCEPTION 'Спортшы жаттығу күні осы команданың құрамында болмаған.';
    END IF;
    IF p_status='present' AND clearance_on(p_athlete,chosen.starts_at::date)<>'approved' THEN
        RAISE EXCEPTION 'Жаттығу күні жарамды медициналық рұқсат болмаған.';
    END IF;
    INSERT INTO attendance(session_id,athlete_id,status,marked_at)
    VALUES(p_session,p_athlete,p_status,CURRENT_TIMESTAMP)
    ON CONFLICT(session_id,athlete_id) DO UPDATE SET status=excluded.status,marked_at=excluded.marked_at
    RETURNING id INTO mark_key;
    UPDATE training_sessions SET status='completed' WHERE id=p_session AND status='scheduled';
    RETURN mark_key;
END; $$;

CREATE FUNCTION record_result(p_category integer,p_athlete integer,p_place integer,p_score numeric)
RETURNS integer LANGUAGE plpgsql SET search_path TO academy19, public AS $$
DECLARE
    event_day date;
    event_sport integer;
    age_years integer;
    member_key integer;
    result_key integer;
BEGIN
    SELECT c.starts_on,c.sport_id INTO event_day,event_sport
    FROM competition_categories cc JOIN competitions c ON c.id=cc.competition_id WHERE cc.id=p_category;
    IF NOT FOUND OR event_day>CURRENT_DATE THEN RAISE EXCEPTION 'Өткен немесе бүгінгі жарысты таңдаңыз.'; END IF;
    IF p_place IS NULL OR p_place NOT BETWEEN 1 AND 32767 OR p_score IS NULL OR p_score<0 THEN
        RAISE EXCEPTION 'Орын мен ұпайды тексеріңіз.';
    END IF;
    SELECT extract(year FROM age(event_day,birth_date))::integer INTO age_years FROM athletes WHERE id=p_athlete;
    IF age_years IS NULL OR NOT EXISTS (SELECT 1 FROM competition_categories WHERE id=p_category
                                      AND age_years BETWEEN min_age AND max_age) THEN
        RAISE EXCEPTION 'Спортшының жасы санатқа сәйкес келмейді.';
    END IF;
    SELECT tm.id INTO member_key FROM team_members tm JOIN teams t ON t.id=tm.team_id
    WHERE tm.athlete_id=p_athlete AND t.sport_id=event_sport AND tm.joined_on<=event_day
      AND (tm.left_on IS NULL OR tm.left_on>event_day)
    ORDER BY tm.joined_on DESC,tm.id DESC LIMIT 1;
    IF NOT FOUND THEN RAISE EXCEPTION 'Спортшы жарыс күні осы спорт түрінің командасында болмаған.'; END IF;
    IF clearance_on(p_athlete,event_day)<>'approved' THEN
        RAISE EXCEPTION 'Жарыс күні жарамды медициналық рұқсат болмаған.';
    END IF;

    INSERT INTO results(category_id,athlete_id,team_member_id,place,score)
    VALUES(p_category,p_athlete,member_key,p_place,p_score) RETURNING id INTO result_key;
    IF p_place<=3 THEN
        INSERT INTO awards(result_id,medal,award_name,awarded_on)
        VALUES(result_key,(ARRAY['gold','silver','bronze'])[p_place],
            (ARRAY['Алтын медаль','Күміс медаль','Қола медаль'])[p_place],event_day);
    END IF;
    RETURN result_key;
END; $$;
COMMIT;
