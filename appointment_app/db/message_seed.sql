-- Seed sent examples for the patient inbox, including a receipt for a superseded visit.
WITH examples(id,channel) AS (
  SELECT a.id,example.channel FROM (
    VALUES (102,'SMS'),(102,'Email'),(103,'Email'),(106,'SMS'),(107,'SMS'),(110,'SMS'),(123,'SMS'),
      (101161,'SMS'),(101162,'Email'),(101167,'Email')
  ) example(id,channel) JOIN pms.appointments a ON a.id=example.id
  WHERE a.status='scheduled'
  UNION
  SELECT a.id,CASE WHEN contact.phone IS NULL THEN 'Email' ELSE 'SMS' END
  FROM pms.appointments a JOIN seed_contacts contact ON contact.patient_id=a.patient_id AND contact.clinic_id=a.clinic_id
  WHERE a.clinic_id=1 AND (a.id=109 OR a.status IN ('complete','broken','unscheduled'))
), starts AS (
  SELECT DISTINCT a.id,a.patient_id,a.clinic_id,
    CASE WHEN a.id=110 THEN a.start_at - interval '1 day' ELSE a.start_at END AS start_at,
    a.status='scheduled' AND a.id<>110 AS current
  FROM examples e JOIN pms.appointments a ON a.id=e.id
), visits AS (
  INSERT INTO desk.visits(appointment_id,patient_id,clinic_id,revision,start_at,current)
  SELECT id,patient_id,clinic_id,
    encode(sha256(convert_to(concat_ws('|',id,patient_id,clinic_id,to_char(start_at,'YYYY-MM-DD HH24:MI:SS'),'scheduled'),'UTF8')),'hex'),
    start_at,current
  FROM starts RETURNING id,appointment_id,patient_id,clinic_id,start_at
), messages AS (
  INSERT INTO desk.messages(patient_id,clinic_id,clinic_name,sender,channel,destination,body,token,created_at,status,receipt,recipient_id)
  SELECT v.patient_id,v.clinic_id,c.name,s.sender,e.channel,
    CASE WHEN e.channel='SMS' THEN contact.phone ELSE contact.email END,
    '', -- DemoSeed renders the shared language templates inside this transaction.
    md5('demo-message-' || e.id || e.channel),
    -- Seeded sends keep the appointment's day offset but are clamped into
    -- the 10:00-18:00 clinic-local sending window, like real sends.
    least(((v.start_at-CASE WHEN e.id=102 AND e.channel='Email' THEN interval '6 days'
      ELSE interval '7 days' END)::date
      + CASE WHEN v.start_at::time < time '10:00' THEN time '10:00'
             WHEN v.start_at::time >= time '18:00' THEN time '17:00'
             ELSE v.start_at::time END) AT TIME ZONE s.timezone,
      (SELECT outreach_at FROM seed_context)),'sent',
    'fake-' || e.id || '-' || e.channel,contact.recipient_id
  FROM examples e JOIN visits v ON v.appointment_id=e.id
  JOIN pms.clinics c ON c.id=v.clinic_id JOIN desk.clinic_settings s ON s.clinic_id=c.id
  JOIN seed_contacts contact ON contact.patient_id=v.patient_id AND contact.clinic_id=v.clinic_id
  JOIN pms.appointments a ON a.id=e.id
  WHERE (e.channel='SMS' AND contact.phone IS NOT NULL) OR (e.channel='Email' AND contact.email IS NOT NULL)
  RETURNING id,token
)
INSERT INTO desk.message_items(message_id,visit_id,purpose)
SELECT m.id,v.id,CASE WHEN e.channel='Email' AND e.id=102 THEN 'backup' ELSE 'initial' END
FROM examples e JOIN visits v ON v.appointment_id=e.id
JOIN messages m ON m.token=md5('demo-message-' || e.id || e.channel);

-- Historical NO replies have a rescheduled or canceled status in the PMS fixture.
WITH historical AS (
  SELECT v.appointment_id,v.id AS visit_id,m.id AS message_id,m.created_at,
    a.status IN ('broken','unscheduled') AS replied_no,
    substring(md5('reply-' || v.appointment_id),1,1) AS reply_bucket
  FROM desk.message_items i JOIN desk.messages m ON m.id=i.message_id JOIN desk.visits v ON v.id=i.visit_id
  JOIN pms.appointments a ON a.id=v.appointment_id
  WHERE v.appointment_id<>109 AND a.status<>'scheduled'
)
INSERT INTO desk.events(visit_id,message_id,created_at,actor,kind,body)
SELECT visit_id,message_id,created_at + interval '2 hours','Patient',
  CASE WHEN replied_no OR reply_bucket IN ('0','1') THEN 'reply' ELSE 'confirmation' END,
  CASE WHEN replied_no THEN (ARRAY['NO','No, please call me.','No, I need to check.'])[1+(appointment_id%3)::int]
    WHEN reply_bucket IN ('0','1') THEN 'Please call me.' ELSE 'YES' END
FROM historical
WHERE replied_no OR reply_bucket NOT IN ('c','d','e','f');

UPDATE desk.visits v SET confirmed_at=e.created_at,confirmed_by='Patient'
FROM desk.events e WHERE e.visit_id=v.id AND e.kind='confirmation';

-- Give reviewers three distinct reply decisions on upcoming appointments.
WITH incoming(appointment_id,channel,body) AS (
  VALUES (102,'SMS','NO'),
    (101162,'Email','Maybe? Which visit is this for?'),
    (101167,'Email','Yes, but call me.')
), examples AS (
  SELECT v.id AS visit_id,v.patient_id,v.clinic_id,m.id AS message_id,incoming.body,
    greatest(m.created_at,context.seeded_at-interval '1 hour') AS replied_at
  FROM incoming JOIN desk.visits v ON v.appointment_id=incoming.appointment_id AND v.current
  JOIN desk.message_items i ON i.visit_id=v.id AND i.purpose='initial'
  JOIN desk.messages m ON m.id=i.message_id AND m.channel=incoming.channel
  JOIN desk.clinic_settings s ON s.clinic_id=v.clinic_id
  CROSS JOIN seed_context context
  WHERE (v.start_at AT TIME ZONE s.timezone)>context.seeded_at
), follow_up AS (
  INSERT INTO desk.cases(patient_id,clinic_id,state,due_at,updated_at)
  SELECT patient_id,clinic_id,'attention',replied_at,replied_at FROM examples
  RETURNING id,patient_id,clinic_id
), reviews AS (
  INSERT INTO desk.issues(case_id,visit_id,code,reason,created_at)
  SELECT f.id,e.visit_id,'patient','Review patient reply: ' || e.body,e.replied_at
  FROM examples e JOIN follow_up f USING (patient_id,clinic_id)
  RETURNING case_id,visit_id
)
INSERT INTO desk.events(case_id,visit_id,message_id,created_at,actor,kind,body)
SELECT r.case_id,e.visit_id,e.message_id,e.replied_at,'Patient','reply',e.body
FROM examples e JOIN reviews r USING (visit_id);

WITH confirmed AS (
  UPDATE desk.visits SET confirmed_at=(start_at-interval '1 day') AT TIME ZONE 'America/Chicago',confirmed_by='Patient'
  WHERE appointment_id=109 RETURNING id,patient_id,clinic_id,confirmed_at
), follow_up AS (
  INSERT INTO desk.cases(patient_id,clinic_id,state,due_at,updated_at)
  SELECT patient_id,clinic_id,'resolved',confirmed_at-interval '1 hour',confirmed_at FROM confirmed
  RETURNING id,patient_id
), resolved AS (
  INSERT INTO desk.issues(case_id,visit_id,code,reason,created_at,resolved_at)
  SELECT f.id,v.id,'no_response','Confirmation was needed. Patient replied YES.',
    v.confirmed_at-interval '1 hour',v.confirmed_at
  FROM confirmed v JOIN follow_up f ON f.patient_id=v.patient_id
  RETURNING case_id,visit_id
)
INSERT INTO desk.events(case_id,visit_id,message_id,created_at,actor,kind,body)
SELECT r.case_id,r.visit_id,i.message_id,v.confirmed_at,'Patient','confirmation','YES'
FROM resolved r JOIN confirmed v ON v.id=r.visit_id
JOIN desk.message_items i ON i.visit_id=r.visit_id AND i.purpose='initial';

-- Past replies are visible in history without adding work to the active queue.
WITH replies AS (
  SELECT e.id AS event_id,e.visit_id,e.created_at,e.body,v.patient_id,v.clinic_id
  FROM desk.events e JOIN desk.visits v ON v.id=e.visit_id
  WHERE e.kind='reply' AND e.case_id IS NULL
), follow_ups AS (
  INSERT INTO desk.cases(patient_id,clinic_id,state,due_at,updated_at)
  SELECT patient_id,clinic_id,'resolved',min(created_at),max(created_at) + interval '1 hour'
  FROM replies GROUP BY patient_id,clinic_id
  RETURNING id,patient_id,clinic_id,due_at,updated_at
), issues AS (
  INSERT INTO desk.issues(case_id,visit_id,code,reason,created_at,resolved_at)
  SELECT f.id,r.visit_id,'patient','Patient replied: ' || r.body,r.created_at,r.created_at + interval '1 hour'
  FROM replies r JOIN follow_ups f USING (patient_id,clinic_id)
  RETURNING case_id,visit_id
)
UPDATE desk.events e SET case_id=i.case_id
FROM replies r JOIN issues i USING (visit_id)
WHERE e.id=r.event_id;

INSERT INTO desk.events(case_id,visit_id,created_at,actor,kind,body)
SELECT i.case_id,v.id,i.resolved_at,'Taylor Morgan',CASE a.status WHEN 'broken' THEN 'rescheduled' ELSE 'canceled' END,
  CASE a.status WHEN 'unscheduled' THEN 'Canceled after the patient declined.'
    ELSE 'Rescheduled after the patient declined.' END
FROM desk.issues i JOIN desk.visits v ON v.id=i.visit_id
JOIN pms.appointments a ON a.id=v.appointment_id
WHERE i.code='patient' AND i.resolved_at IS NOT NULL AND a.status IN ('broken','unscheduled')
  AND EXISTS (SELECT 1 FROM desk.events e WHERE e.case_id=i.case_id AND e.visit_id=v.id
    AND e.kind='reply' AND e.request_key IS NULL AND e.body ~* '^no\M')
  AND NOT EXISTS (SELECT 1 FROM desk.events e WHERE e.case_id=i.case_id AND e.visit_id=v.id
    AND e.kind IN ('canceled','rescheduled'));

-- A requested call can confirm attendance without guaranteeing the patient will show up.
WITH calls AS (
  SELECT i.case_id,i.visit_id,i.resolved_at
  FROM desk.issues i JOIN desk.events e ON e.case_id=i.case_id AND e.visit_id=i.visit_id
  WHERE i.resolved_at IS NOT NULL AND e.kind='reply' AND e.body='Please call me.'
), confirmations AS (
  UPDATE desk.visits v SET confirmed_at=c.resolved_at,confirmed_by='Taylor Morgan'
  FROM calls c WHERE v.id=c.visit_id RETURNING v.id
)
INSERT INTO desk.events(case_id,visit_id,created_at,actor,kind,body)
SELECT c.case_id,c.visit_id,c.resolved_at,'Taylor Morgan','confirmed',
  'Called the patient, answered their question, and confirmed this visit.'
FROM calls c JOIN confirmations v ON v.id=c.visit_id;
