-- One-time backfill for recorded history; runtime attribution follows the event ID.
UPDATE desk.issues issue SET resolution_event_id = (
  SELECT event.id FROM desk.events event
  WHERE event.visit_id=issue.visit_id AND event.created_at=issue.resolved_at
    AND (event.case_id=issue.case_id OR event.case_id IS NULL)
    AND event.kind IN ('confirmed','confirmation','canceled','rescheduled','follow_up_resolved')
  ORDER BY (event.kind='follow_up_resolved' AND event.body IN (
    'Staff recorded this appointment as canceled.','Staff recorded this appointment as rescheduled.'
  )), event.id DESC
  LIMIT 1
)
WHERE issue.resolved_at IS NOT NULL AND issue.resolution_event_id IS NULL;
