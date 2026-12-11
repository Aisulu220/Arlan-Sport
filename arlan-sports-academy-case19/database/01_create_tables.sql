BEGIN;
CREATE SCHEMA academy19;
SET LOCAL search_path TO academy19, public;

CREATE TABLE sports (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL UNIQUE,
    format text NOT NULL CHECK (format IN ('team','individual','mixed')),
    olympic boolean NOT NULL DEFAULT true,
    description text NOT NULL
);
CREATE TABLE athletes (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name text NOT NULL CHECK (btrim(full_name)<>''),
    birth_date date NOT NULL,
    city text NOT NULL,
    email text NOT NULL UNIQUE CHECK (email=lower(email)),
    joined_on date NOT NULL DEFAULT CURRENT_DATE,
    active boolean NOT NULL DEFAULT true
);
CREATE TABLE coaches (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sport_id integer NOT NULL REFERENCES sports(id),
    full_name text NOT NULL,
    qualification text NOT NULL,
    years_experience smallint NOT NULL CHECK (years_experience BETWEEN 0 AND 60),
    active boolean NOT NULL DEFAULT true,
    UNIQUE(id,sport_id)
);
CREATE TABLE facilities (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL UNIQUE,
    city text NOT NULL,
    capacity integer NOT NULL CHECK (capacity>0),
    indoor boolean NOT NULL,
    active boolean NOT NULL DEFAULT true
);
CREATE TABLE teams (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sport_id integer NOT NULL REFERENCES sports(id),
    coach_id integer NOT NULL,
    name text NOT NULL UNIQUE,
    level text NOT NULL CHECK (level IN ('junior','senior','reserve')),
    capacity integer NOT NULL,
    active boolean NOT NULL DEFAULT true,
    UNIQUE(id,coach_id),
    FOREIGN KEY(coach_id,sport_id) REFERENCES coaches(id,sport_id)
);

-- Спортшы мен команда арасындағы M:N байланысы.
CREATE TABLE team_members (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    team_id integer NOT NULL REFERENCES teams(id),
    athlete_id integer NOT NULL REFERENCES athletes(id),
    joined_on date NOT NULL DEFAULT CURRENT_DATE,
    left_on date CHECK (left_on>joined_on),
    role text NOT NULL DEFAULT 'member' CHECK (role IN ('member','captain')),
    UNIQUE(team_id,athlete_id,joined_on),
    UNIQUE(id,athlete_id)
);

CREATE TABLE competitions (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sport_id integer NOT NULL REFERENCES sports(id),
    facility_id integer NOT NULL REFERENCES facilities(id),
    name text NOT NULL,
    starts_on date NOT NULL,
    level text NOT NULL CHECK (level IN ('city','regional','national')),
    UNIQUE(sport_id,name,starts_on)
);
CREATE TABLE competition_categories (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    competition_id integer NOT NULL REFERENCES competitions(id),
    name text NOT NULL,
    min_age smallint NOT NULL CHECK (min_age>=0),
    max_age smallint NOT NULL CHECK (max_age>=min_age),
    scoring_rule text NOT NULL DEFAULT 'points',
    UNIQUE(competition_id,name)
);
CREATE TABLE results (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    category_id integer NOT NULL REFERENCES competition_categories(id),
    athlete_id integer NOT NULL REFERENCES athletes(id),
    team_member_id integer NOT NULL,
    place smallint NOT NULL CHECK (place>0),
    score numeric(9,2) NOT NULL,
    recorded_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(category_id,athlete_id),
    UNIQUE(category_id,place),
    FOREIGN KEY(team_member_id,athlete_id) REFERENCES team_members(id,athlete_id)
);
CREATE TABLE awards (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    result_id integer NOT NULL UNIQUE REFERENCES results(id),
    medal text NOT NULL CHECK (medal IN ('gold','silver','bronze')),
    award_name text NOT NULL,
    awarded_on date NOT NULL,
    notes text NOT NULL DEFAULT ''
);
CREATE TABLE training_sessions (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    team_id integer NOT NULL,
    coach_id integer NOT NULL,
    facility_id integer NOT NULL REFERENCES facilities(id),
    starts_at timestamp NOT NULL,
    duration_min smallint NOT NULL CHECK (duration_min BETWEEN 30 AND 240),
    topic text NOT NULL CHECK (btrim(topic)<>''),
    status text NOT NULL DEFAULT 'scheduled'
        CHECK (status IN ('scheduled','completed','cancelled')),
    UNIQUE(team_id,starts_at),
    FOREIGN KEY(team_id,coach_id) REFERENCES teams(id,coach_id)
);

CREATE TABLE attendance (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    session_id integer NOT NULL REFERENCES training_sessions(id),
    athlete_id integer NOT NULL REFERENCES athletes(id),
    status text NOT NULL DEFAULT 'expected'
        CHECK (status IN ('expected','present','absent','excused')),
    marked_at timestamptz,
    notes text NOT NULL DEFAULT '',
    UNIQUE(session_id,athlete_id)
);
CREATE TABLE memberships (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    athlete_id integer NOT NULL REFERENCES athletes(id),
    plan_name text NOT NULL,
    starts_on date NOT NULL,
    ends_on date NOT NULL CHECK (ends_on>=starts_on),
    fee_kzt numeric(12,2) NOT NULL CHECK (fee_kzt>=0),
    status text NOT NULL CHECK (status IN ('active','expired','cancelled')),
    UNIQUE(athlete_id,starts_on)
);
CREATE TABLE payments (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    membership_id integer NOT NULL REFERENCES memberships(id),
    amount_kzt numeric(12,2) NOT NULL CHECK (amount_kzt>0),
    paid_on date NOT NULL DEFAULT CURRENT_DATE,
    method text NOT NULL CHECK (method IN ('card','cash','transfer')),
    reference text NOT NULL UNIQUE
);
CREATE TABLE medical_clearances (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    athlete_id integer NOT NULL REFERENCES athletes(id),
    valid_from date NOT NULL,
    valid_until date NOT NULL CHECK (valid_until>=valid_from),
    status text NOT NULL CHECK(status IN ('approved','restricted','revoked')),
    reference text NOT NULL UNIQUE,
    issued_by text NOT NULL,
    recorded_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP
);
COMMIT;
