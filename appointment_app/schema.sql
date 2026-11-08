CREATE SCHEMA IF NOT EXISTS pms;
CREATE SCHEMA IF NOT EXISTS desk;
CREATE TABLE IF NOT EXISTS pms.clinics (
  id bigint PRIMARY KEY,
  name text NOT NULL,
  address_line text,
  city text,
  state char(2),
  phone text
);

CREATE TABLE IF NOT EXISTS pms.patients (
  id bigint PRIMARY KEY,
  first_name text NOT NULL,
  last_name text NOT NULL,
  birthdate date,
  wireless_phone text,
  email text,
  preferred_language text,
  guarantor_id bigint REFERENCES pms.patients
);

CREATE TABLE IF NOT EXISTS pms.appointments (
  id bigint PRIMARY KEY,
  patient_id bigint NOT NULL REFERENCES pms.patients,
  clinic_id bigint NOT NULL REFERENCES pms.clinics,
  provider_name text,
  start_at timestamp NOT NULL,
  length_minutes int,
  procedure_note text,
  status text NOT NULL,
  updated_at timestamp
);

CREATE INDEX IF NOT EXISTS appointment_window ON pms.appointments(clinic_id, start_at);
CREATE TABLE IF NOT EXISTS desk.clinic_settings (
  clinic_id bigint PRIMARY KEY REFERENCES pms.clinics,
  timezone text NOT NULL,
  sender text NOT NULL UNIQUE
);

ALTER TABLE desk.clinic_settings ADD COLUMN IF NOT EXISTS last_reminder_on date;

CREATE TABLE IF NOT EXISTS desk.reporting_clinic_zones (
  clinic_id bigint PRIMARY KEY REFERENCES pms.clinics,
  timezone text NOT NULL
);

CREATE TABLE IF NOT EXISTS desk.people (
  patient_id bigint NOT NULL REFERENCES pms.patients,
  clinic_id bigint NOT NULL REFERENCES pms.clinics,
  sms boolean NOT NULL DEFAULT false,
  email boolean NOT NULL DEFAULT false,
  PRIMARY KEY(patient_id,clinic_id)
);

ALTER TABLE desk.people ADD COLUMN IF NOT EXISTS authorized_guarantor_id bigint REFERENCES pms.patients;

CREATE TABLE IF NOT EXISTS desk.staff (
  id bigint PRIMARY KEY,
  clinic_id bigint NOT NULL REFERENCES pms.clinics,
  name text NOT NULL
);

CREATE TABLE IF NOT EXISTS desk.demo (
  id int PRIMARY KEY CHECK(id=1),
  seeded_at timestamptz NOT NULL,
  fail_next boolean NOT NULL DEFAULT false,
  dataset text NOT NULL
);

CREATE TABLE IF NOT EXISTS desk.source_sync (
  id int PRIMARY KEY CHECK (id=1),
  last_synced_at timestamptz NOT NULL
);

CREATE TABLE IF NOT EXISTS desk.visits (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  appointment_id bigint NOT NULL,
  patient_id bigint NOT NULL,
  clinic_id bigint NOT NULL REFERENCES pms.clinics,
  revision text NOT NULL,
  start_at timestamp NOT NULL,
  current boolean NOT NULL DEFAULT true,
  confirmed_at timestamptz,
  confirmed_by text,
  agreed_at timestamptz
);

CREATE UNIQUE INDEX IF NOT EXISTS visit_current ON desk.visits(appointment_id) WHERE current;
CREATE INDEX IF NOT EXISTS visit_clinic ON desk.visits(clinic_id,start_at);

-- Remove the old SQL projection; contact selection now lives in Ruby.
DROP VIEW IF EXISTS desk.contact_profiles;
DROP FUNCTION IF EXISTS desk.patient_label(text, text, bigint);

CREATE TABLE IF NOT EXISTS desk.cases (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  patient_id bigint NOT NULL,
  clinic_id bigint NOT NULL REFERENCES pms.clinics,
  state text NOT NULL CHECK(state IN ('attention','progress','resolved')),
  owner_id bigint REFERENCES desk.staff,
  due_at timestamptz NOT NULL,
  version int NOT NULL DEFAULT 1,
  updated_at timestamptz NOT NULL,
  UNIQUE(patient_id,clinic_id)
);


CREATE TABLE IF NOT EXISTS desk.issues (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  case_id bigint NOT NULL REFERENCES desk.cases,
  visit_id bigint NOT NULL REFERENCES desk.visits,
  code text NOT NULL,
  reason text NOT NULL,
  created_at timestamptz NOT NULL,
  resolved_at timestamptz,
  UNIQUE(visit_id,code)
);

CREATE INDEX IF NOT EXISTS issue_open ON desk.issues(case_id) WHERE resolved_at IS NULL;
CREATE TABLE IF NOT EXISTS desk.messages (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  patient_id bigint NOT NULL,
  clinic_id bigint NOT NULL,
  clinic_name text NOT NULL,
  sender text NOT NULL,
  channel text NOT NULL CHECK(channel IN ('SMS','Email')),
  destination text NOT NULL,
  body text NOT NULL,
  token text NOT NULL UNIQUE,
  created_at timestamptz NOT NULL,
  status text NOT NULL CHECK(status IN ('sent','failed')),
  receipt text
);

CREATE INDEX IF NOT EXISTS message_clinic ON desk.messages(clinic_id,created_at);
ALTER TABLE desk.messages ADD COLUMN IF NOT EXISTS recipient_id bigint REFERENCES pms.patients;
CREATE TABLE IF NOT EXISTS desk.message_items (
  message_id bigint NOT NULL REFERENCES desk.messages,
  visit_id bigint NOT NULL REFERENCES desk.visits,
  purpose text NOT NULL CHECK(purpose IN ('initial','backup','follow_up','courtesy')),
  PRIMARY KEY(visit_id,purpose)
);

CREATE TABLE IF NOT EXISTS desk.events (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  case_id bigint REFERENCES desk.cases,
  visit_id bigint REFERENCES desk.visits,
  message_id bigint REFERENCES desk.messages,
  created_at timestamptz NOT NULL,
  actor text NOT NULL,
  kind text NOT NULL,
  body text NOT NULL,
  request_key text UNIQUE
);

ALTER TABLE desk.issues ADD COLUMN IF NOT EXISTS resolution_event_id bigint REFERENCES desk.events;

CREATE INDEX IF NOT EXISTS event_case ON desk.events(case_id,id);
CREATE INDEX IF NOT EXISTS event_pms_change ON desk.events(visit_id)
 WHERE kind IN ('rescheduled','canceled');
CREATE TABLE IF NOT EXISTS desk.opt_outs (
  clinic_id bigint NOT NULL REFERENCES pms.clinics,
  destination text NOT NULL,
  PRIMARY KEY(clinic_id,destination)
);
