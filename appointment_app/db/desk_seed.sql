CREATE TEMP TABLE seed_context ON COMMIT DROP AS
SELECT current_setting('app.seed_at')::timestamptz AS seeded_at,
  ((current_setting('app.seed_at')::timestamptz AT TIME ZONE 'America/Chicago')::date
    -- 10:00 matches the start of the sending window, so the seeded outreach
    -- cap never places a fixture receipt before the stated policy allows.
    - CASE WHEN (current_setting('app.seed_at')::timestamptz AT TIME ZONE 'America/Chicago')::time < time '10:00'
      THEN 1 ELSE 0 END + time '10:00') AT TIME ZONE 'America/Chicago' AS outreach_at;

INSERT INTO desk.clinic_settings(clinic_id,timezone,sender) VALUES
  (1,'America/Chicago','+15125550100');
INSERT INTO desk.reporting_clinic_zones(clinic_id,timezone) VALUES
  (1,'America/Chicago'), (5,'America/Phoenix');
INSERT INTO desk.staff(id,clinic_id,name) VALUES
  (11,1,'Taylor Morgan'), (12,1,'Sam Rivera');

INSERT INTO desk.people(patient_id,clinic_id,sms,email)
SELECT DISTINCT p.id,a.clinic_id,true,true
FROM pms.appointments a JOIN pms.patients p ON p.id=a.patient_id
WHERE a.clinic_id=1;

-- Synthetic authorization is recorded for two specific minors and channels.
UPDATE desk.people AS p SET authorized_guarantor_id=grant_row.guarantor_id,sms=true,email=true
FROM (VALUES (161,190),(167,191)) AS grant_row(patient_id,guarantor_id)
WHERE p.clinic_id=1 AND p.patient_id=grant_row.patient_id;

INSERT INTO desk.demo(id,seeded_at,dataset) SELECT 1,seeded_at,'apex-flow' FROM seed_context;
