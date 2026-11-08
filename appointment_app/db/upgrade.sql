-- Retire fields from older local demos without changing retained messages or outcomes.
ALTER TABLE desk.demo ADD COLUMN IF NOT EXISTS seeded_at timestamptz NOT NULL DEFAULT current_timestamp;
ALTER TABLE desk.demo DROP COLUMN IF EXISTS now_at;
UPDATE desk.demo SET dataset='apex-flow' WHERE dataset='apex-flow-october';

ALTER TABLE desk.cases DROP CONSTRAINT IF EXISTS cases_state_check;
UPDATE desk.cases SET state=CASE WHEN owner_id IS NULL THEN 'attention' ELSE 'progress' END,
  version=version+1 WHERE state='waiting';
ALTER TABLE desk.cases ADD CONSTRAINT cases_state_check CHECK(state IN ('attention','progress','resolved'));
ALTER TABLE desk.cases DROP COLUMN IF EXISTS next_at;
ALTER TABLE desk.visits DROP COLUMN IF EXISTS token;
ALTER TABLE desk.events DROP COLUMN IF EXISTS minutes;

DROP TABLE IF EXISTS desk.rollouts;
DROP TABLE IF EXISTS desk.features;
ALTER TABLE desk.messages DROP COLUMN IF EXISTS units, DROP COLUMN IF EXISTS cost;

-- Day-three SMS requests are distinct from early email follow-up.
ALTER TABLE desk.message_items DROP CONSTRAINT IF EXISTS message_items_purpose_check;
ALTER TABLE desk.message_items ADD CONSTRAINT message_items_purpose_check
  CHECK(purpose IN ('initial','backup','follow_up','courtesy'));

-- Outcomes now come directly from the supplied appointment status.
DROP TABLE IF EXISTS desk.outcomes;
