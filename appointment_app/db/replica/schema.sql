CREATE SCHEMA IF NOT EXISTS pms;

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

CREATE INDEX IF NOT EXISTS appointment_window
  ON pms.appointments(clinic_id, start_at);
