class RecordFollowUp
  NOTE_LENGTH = (3..1000).freeze

  # The controller owns the transaction covering reconciliation and this action.
  # Conflicts return a result so automatic closures from reconciliation can commit.
  def self.call(now:, follow_up:, staff_id:, staff_name:, version:, outcome:, issue_id:, note:)
    follow_up.lock!
    clinic_id = follow_up.clinic_id
    stale_form = follow_up.version != version.to_i
    claimed_by_someone_else = follow_up.owner_id && follow_up.owner_id != staff_id
    if stale_form || follow_up.state == "resolved" || claimed_by_someone_else
      # Returning an error preserves the refreshed source and automatic closures.
      return { error: "This case changed. Refresh it before acting." }
    end

    note = note.to_s.strip
    visit = nil
    event_id = nil

    if outcome == "claim"
      ActivityEvent.record(
        actor: staff_name, kind: "claim", body: "Claimed responsibility for this follow-up.",
        at: now, case_id: follow_up.id
      )
    else
      unless follow_up.owner_id == staff_id
        raise ReminderFlow::Conflict, "Open the appropriate workspace first."
      end
      valid_outcome = %w[attempted confirmed rescheduled canceled].include?(outcome)
      unless valid_outcome && NOTE_LENGTH.cover?(note.length)
        raise ReminderFlow::Conflict, "Choose an action and record what happened."
      end

      issue = FollowUpIssue.open.find_by(id: issue_id.to_i, case_id: follow_up.id)
      raise ReminderFlow::Conflict, "Choose an open issue." unless issue

      visit = Visit.current.for_clinic(clinic_id).where(id: issue.visit_id).with_context.first
      raise ReminderFlow::Conflict, "This appointment changed." unless visit

      visit.confirm!(actor: staff_name, at: now, agreement: true) if outcome == "confirmed"
      event_id = ActivityEvent.record(
        actor: staff_name, kind: outcome, body: note,
        at: now, case_id: follow_up.id, visit_id: visit.id
      )
      if outcome == "confirmed"
        issue.update!(resolved_at: now, resolution_event_id: event_id)
      end
    end

    follow_up.reload
    follow_up.update!(
      owner_id: staff_id, state: "progress", version: follow_up.version + 1, updated_at: now
    )
    workflow = FollowUpWorkflow.new(now: now)
    if %w[rescheduled canceled].include?(outcome)
      workflow.close_visit_follow_ups(visit, note, event_id: event_id)
    else
      workflow.finish_cases(clinic_id)
    end

    message = if outcome == "attempted"
      "Contact attempt recorded. Follow-up stays open."
    else
      "Follow-up saved."
    end
    { message: message }
  end
end
