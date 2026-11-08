-- Setup chooses real time once. Tests can supply SEED_AT to reproduce a fixture.
CREATE TEMP TABLE seed_context ON COMMIT DROP AS
WITH clock AS (
  SELECT current_setting('pms.seed_at')::timestamptz AT TIME ZONE 'America/Chicago' AS local_now
), dates AS (
  SELECT local_now, local_now::date + CASE WHEN local_now::time >= time '11:00' THEN 1 ELSE 0 END AS candidate
  FROM clock
)
SELECT local_now, (date_trunc('month',local_now)-interval '1 month')::date AS first_day,
  (date_trunc('month',local_now)+interval '1 month'-interval '1 day')::date AS month_end,
  candidate + CASE WHEN extract(isodow FROM candidate)=7 THEN 1 ELSE 0 END AS outreach_day
FROM dates;

CREATE FUNCTION pg_temp.open_day(base date, offset_days int) RETURNS date LANGUAGE sql AS $$
  SELECT base + (CASE WHEN offset_days<0 THEN -1 ELSE 1 END)*n
  FROM generate_series(0,abs(offset_days)*2+7) n
  WHERE extract(isodow FROM base + (CASE WHEN offset_days<0 THEN -1 ELSE 1 END)*n)<7
  ORDER BY n OFFSET abs(offset_days) LIMIT 1
$$;

INSERT INTO pms.clinics(id,name,address_line,city,state,phone) VALUES
  (1,'Austin','101 Cedar Lane','Austin','TX','(512) 555-0100'),
  (5,'Phoenix','105 Cedar Lane','Phoenix','AZ','(602) 555-0100');

-- Mondays through Saturdays, with one patient returning on Monday, Wednesday and Friday.
CREATE TEMP TABLE demo_schedule ON COMMIT DROP AS
WITH slots AS (
  SELECT c.id AS clinic_id, day::date AS day, slot,
    row_number() OVER (PARTITION BY c.id ORDER BY day,slot)::int AS number,
    (row_number() OVER (PARTITION BY c.id,date_trunc('week',day) ORDER BY day,slot)-1)/5+1 AS day_in_week,
    count(*) OVER (PARTITION BY c.id,date_trunc('week',day))/5 AS days_in_week
  FROM pms.clinics c CROSS JOIN seed_context context
  CROSS JOIN generate_series(context.first_day,
    CASE WHEN c.id=1 THEN greatest(context.month_end,context.outreach_day+10)
      ELSE (date_trunc('month',context.local_now)-interval '1 day')::date END, interval '1 day') day
  CROSS JOIN generate_series(1,5) slot
  WHERE extract(isodow FROM day)<=6
), numbered AS (
  SELECT *, CASE WHEN slot=1 AND (
    (days_in_week>=5 AND day_in_week IN (1,3,5)) OR (days_in_week<5 AND day_in_week<=3)
  ) THEN 500 + ((date_trunc('week',day)::date-date_trunc('week',(SELECT first_day FROM seed_context))::date)/7)
    ELSE number END AS patient_number
  FROM slots
), scenarios(day_offset,slot,appointment_id,patient_id) AS (
  VALUES
    (-1,2,109,109), (-1,5,101155,155),
    (0,2,104,104), (0,3,103,103), (0,5,123,111),
    (1,2,102,102), (1,4,107,107), (2,4,106,106), (6,3,110,110),
    (2,2,101161,161), (2,3,101162,162), (3,4,101163,163),
    (4,2,101165,165), (3,2,101167,167), (3,3,101168,168)
), walkthrough AS (
  SELECT pg_temp.open_day(outreach_day,day_offset) AS day,scenarios.*
  FROM scenarios CROSS JOIN seed_context
), scheduled_slots AS (
  SELECT n.*,100000+n.clinic_id*1000+n.number AS generated_appointment_id,
    w.appointment_id,w.patient_id
  FROM numbered n LEFT JOIN walkthrough w ON n.clinic_id=1 AND n.day=w.day AND n.slot=w.slot
), generated_patients AS (
  SELECT clinic_id,patient_number,row_number() OVER (ORDER BY clinic_id,patient_number) AS position
  FROM (SELECT DISTINCT clinic_id,patient_number FROM scheduled_slots WHERE patient_id IS NULL) patients
), reserved_ids AS (
  SELECT patient_id FROM scenarios
  UNION VALUES (190),(191) -- Guardians used by the walkthrough.
), available_ids AS (
  SELECT id,row_number() OVER (ORDER BY id) AS position
  FROM generate_series(1,(SELECT count(*) FROM generated_patients)+(SELECT count(*) FROM reserved_ids)) ids(id)
  WHERE id NOT IN (SELECT patient_id FROM reserved_ids)
)
SELECT n.clinic_id,n.day,n.slot,n.number,n.patient_number,
  coalesce(n.appointment_id,n.generated_appointment_id + CASE WHEN n.generated_appointment_id IN (SELECT appointment_id FROM scenarios)
    THEN 9000000 ELSE 0 END) AS appointment_id,
  coalesce(n.patient_id,a.id) AS patient_id
FROM scheduled_slots n
LEFT JOIN generated_patients p USING (clinic_id,patient_number)
LEFT JOIN available_ids a ON a.position=p.position;

INSERT INTO pms.patients(id,first_name,last_name,birthdate,wireless_phone,email,preferred_language) VALUES
  (102,'Demo','Patient','1988-04-18','(512) 555-0102','maya.102@example.test','en'),
  (104,'Demo','Patient','1976-02-12',NULL,NULL,'en'),
  (103,'Demo','Patient','1983-06-03','Old number: 512-555-0103','noah.103@example.test','es-MX'),
  (106,'Demo','Patient','1993-08-08','(512) 555-0106','alex.106@example.test','en'),
  (107,'Demo','Patient','1990-12-18','5125550106','jamie.107@example.test','en'),
  (109,'Demo','Patient','1967-09-21',U&'512 555\20130109','grace.109@example.test','en'),
  (110,'Demo','Patient','1984-03-17','(512) 555-0110','robin.110@example.test','en'),
  (111,'Demo','Patient','1999-05-23','512.555.0111','kelly.111@example.test','en'),
  (190,'Demo','Patient','1985-02-19','1 512 555 0191','morgan.brooks@example.test','en'),
  (191,'Demo','Patient','1987-10-16','Ask for new number',' Casey.Reed@EXAMPLE.TEST ','en');

WITH patients AS (
  SELECT DISTINCT s.patient_id,s.clinic_id FROM demo_schedule s
  WHERE NOT EXISTS (SELECT 1 FROM pms.patients p WHERE p.id=s.patient_id)
), contacts AS (
  SELECT *, row_number() OVER (PARTITION BY clinic_id ORDER BY patient_id)::int AS number
  FROM patients
)
INSERT INTO pms.patients(id,first_name,last_name,birthdate,wireless_phone,email,preferred_language)
SELECT patient_id,'Demo','Patient',((SELECT local_now FROM seed_context)-interval '65 years')::date + ((patient_id * 7919) % 15000)::int,
  -- Selected upcoming Austin visits exercise the live reminder path.
  format(CASE patient_id
      WHEN 154 THEN '+1 %s 555 %s'
      WHEN 160 THEN '1-%s-555-%s'
      WHEN 162 THEN '%s-555-%s x204'
      WHEN 163 THEN '%s-555-%s or 512-555-0199'
      WHEN 165 THEN 'LQ nine five - 32'
      ELSE '(%s) 555-%s'
    END,
    CASE WHEN clinic_id=1 THEN (ARRAY['737','210','214','469'])[1+(number-1)/100]
      ELSE (ARRAY['602','480','623','520'])[1+(number-1)/100] END,
    lpad((100+(number-1)%100)::text,4,'0')),
  CASE patient_id
    WHEN 162 THEN ' Pat.162+Visits@EXAMPLE.TEST '
    WHEN 163 THEN 'pat..163@example.test'
    WHEN 165 THEN 'first@example.test; second@example.test'
    ELSE 'patient.' || patient_id || '@example.test'
  END,'en'
FROM contacts;

-- Future Austin visits exercise adult routing with and without authorization.
UPDATE pms.patients SET birthdate=((SELECT local_now FROM seed_context)-interval '12 years')::date,guarantor_id=190 WHERE id=161;
UPDATE pms.patients SET birthdate=((SELECT local_now FROM seed_context)-interval '10 years')::date,guarantor_id=191,
  wireless_phone=NULL,email=NULL WHERE id=167;
UPDATE pms.patients SET birthdate=((SELECT local_now FROM seed_context)-interval '11 years')::date,guarantor_id=190 WHERE id=168;

WITH visits AS (
  SELECT *,
    day + (ARRAY[time '09:00',time '11:00',time '12:00',time '15:00',time '17:00'])[slot] AS start_at
  FROM demo_schedule
), appointments AS (
  SELECT *,
    percent_rank() OVER (
      PARTITION BY clinic_id,date_trunc('month',day),start_at < (SELECT local_now FROM seed_context)
      ORDER BY md5('attendance-' || appointment_id)
    ) AS outcome_rank
  FROM visits
)
INSERT INTO pms.appointments(id,patient_id,clinic_id,provider_name,start_at,length_minutes,procedure_note,status,updated_at)
SELECT appointment_id,patient_id,clinic_id,CASE WHEN slot%2=0 THEN 'Dr. Avery Lee' ELSE 'Dr. Jordan Patel' END,
  start_at,30,'Synthetic demo',
  CASE WHEN start_at + interval '35 minutes' >= (SELECT local_now FROM seed_context) THEN 'scheduled'
       WHEN appointment_id IN (109,101148) THEN 'complete'
       WHEN outcome_rank < (CASE WHEN clinic_id=1 THEN 0.05 ELSE 0.15 END) THEN 'broken'
       WHEN outcome_rank < (CASE WHEN clinic_id=1 THEN 0.10 ELSE 0.28 END) THEN 'unscheduled'
       ELSE 'complete' END,
  CASE WHEN start_at < (SELECT local_now FROM seed_context)
    THEN least(start_at + interval '1 hour', (SELECT local_now FROM seed_context))
    ELSE day - interval '14 days' END
FROM appointments;
