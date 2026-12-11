BEGIN;
SET LOCAL search_path TO academy19, public;

ALTER TABLE teams ADD CONSTRAINT teams_capacity_range CHECK (capacity BETWEEN 1 AND 60);
ALTER TABLE results ADD CONSTRAINT results_score_nonnegative CHECK (score >= 0);

CREATE UNIQUE INDEX team_members_one_active ON team_members(team_id,athlete_id) WHERE left_on IS NULL;
CREATE INDEX team_members_by_athlete ON team_members(athlete_id,team_id);
CREATE INDEX training_by_facility ON training_sessions(facility_id,starts_at);
CREATE INDEX training_by_coach ON training_sessions(coach_id,starts_at);
CREATE INDEX payments_membership ON payments(membership_id);
CREATE INDEX clearance_athlete ON medical_clearances(athlete_id,valid_from DESC,id DESC);

-- Белгіленген қатысу жолдары ғана пайыздың бөлімін құрайды.
CREATE VIEW attendance_rates AS
SELECT a.id AS athlete_id, a.full_name,
       count(*) FILTER (WHERE s.status='completed' AND x.status='present') AS attended,
       count(*) FILTER (WHERE s.status='completed' AND x.status IN ('present','absent','excused')) AS marked,
       round(100.0*count(*) FILTER (WHERE s.status='completed' AND x.status='present')
         /nullif(count(*) FILTER (WHERE s.status='completed' AND x.status IN ('present','absent','excused')),0),2)
         AS attendance_pct
FROM athletes a
LEFT JOIN attendance x ON x.athlete_id=a.id
LEFT JOIN training_sessions s ON s.id=x.session_id
GROUP BY a.id;

-- Ақшалай түсім әр абонементке алдын ала топталады.
CREATE VIEW membership_balance AS
SELECT m.*,coalesce(p.paid_kzt,0) AS paid_kzt,m.fee_kzt-coalesce(p.paid_kzt,0) AS balance_kzt
FROM memberships m
LEFT JOIN (SELECT membership_id,sum(amount_kzt) AS paid_kzt FROM payments GROUP BY membership_id) p
  ON p.membership_id=m.id;
COMMIT;
