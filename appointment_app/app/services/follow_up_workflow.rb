# Writes join the caller's app transaction; this class owns issue and case closure.
class FollowUpWorkflow
  def initialize(now:)
    @now = now
  end

  attr_reader :now

  def resolutions(clinic_id, case_id: nil)
    cases = FollowUpCase.for_clinic(clinic_id).where(state: "resolved")
    cases = cases.where(id: case_id) if case_id

    cases.includes(issues: :resolution_event).to_h do |follow_up|
      latest_issue = follow_up.issues.max_by do |issue|
        [issue.resolved_at || Time.at(0), issue.resolution_event_id || 0, issue.id]
      end
      event = latest_issue&.resolution_event
      summary = {
        "case_id" => follow_up.id,
        "at" => latest_issue&.resolved_at,
        "actor" => event&.actor,
        "kind" => event&.kind,
        "reason" => event&.body
      }
      [follow_up.id, summary]
    end
  end

  def finish_cases(clinic_id)
    open_case_ids = FollowUpIssue.open.select(:case_id)
    cases_without_open_issues = FollowUpCase.for_clinic(clinic_id)
      .where.not(state: "resolved").where.not(id: open_case_ids)

    cases_without_open_issues.each do |follow_up|
      follow_up.update!(state: "resolved", version: follow_up.version + 1, updated_at: now)
    end
  end

  def resolve_finished_follow_ups(clinic_id)
    open_visit_ids = FollowUpIssue.open.select(:visit_id)
    visits = Visit.for_clinic(clinic_id).where(id: open_visit_ids).includes(:appointment, :clinic_setting)

    visits.each do |visit|
      source = visit.appointment if visit.matches_appointment?(visit.appointment)
      starts_at_utc = visit.starts_at_utc
      obsolete = !visit.current || source&.status != "scheduled"
      next unless obsolete || (starts_at_utc && starts_at_utc <= now)

      reason = if source&.status == "complete"
        "The PMS marked this visit complete."
      elsif obsolete
        "The PMS changed or removed this appointment time."
      else
        "The appointment time passed. Follow-up was closed."
      end
      close_visit_follow_ups(visit, reason)
    end
  end

  def close_visit_follow_ups(visit, reason, codes: nil, event_id: nil, actor: "Appointment Flow", kind: "follow_up_resolved")
    issues = FollowUpIssue.open.where(visit_id: visit.id)
    issues = issues.where(code: codes) if codes
    issues_by_case = issues.to_a.group_by(&:case_id)
    return if issues_by_case.empty?

    issues_by_case.each do |case_id, closed_issues|
      resolution_event_id = event_id || ActivityEvent.record(
        actor: actor, kind: kind, body: reason, at: now, case_id: case_id, visit_id: visit.id
      )
      FollowUpIssue.where(id: closed_issues.map(&:id))
        .update_all(resolved_at: now, resolution_event_id: resolution_event_id)

      remaining_due = FollowUpIssue.open.where(case_id: case_id).minimum(:created_at)
      next unless remaining_due

      follow_up = FollowUpCase.find(case_id)
      follow_up.update!(due_at: remaining_due, version: follow_up.version + 1, updated_at: now)
    end
    finish_cases(visit.clinic_id)
  end

  def issue(visit, code, reason, reopen: false)
    # Sending and staff actions use the same lock to avoid duplicate cases.
    Database.lock_clinic(visit.clinic_id)
    existing_issue = FollowUpIssue.find_by(visit_id: visit.id, code: code)
    if %w[contact no_response].include?(code) && existing_issue
      reopen = existing_issue.resolved_at.present? || existing_issue.reason != reason
    end
    return existing_issue.case_id if existing_issue && !reopen

    follow_up = FollowUpCase.find_by(patient_id: visit.patient_id, clinic_id: visit.clinic_id)
    if follow_up
      reopening = follow_up.state == "resolved"
      follow_up.update!(
        state: "attention",
        owner_id: reopening ? nil : follow_up.owner_id,
        due_at: reopening ? now : [follow_up.due_at, now].min,
        updated_at: now,
        version: follow_up.version + 1
      )
    else
      follow_up = FollowUpCase.create!(
        patient_id: visit.patient_id, clinic_id: visit.clinic_id,
        state: "attention", due_at: now, updated_at: now
      )
    end

    if existing_issue
      existing_issue.update!(resolved_at: nil, resolution_event_id: nil, reason: reason)
    else
      FollowUpIssue.create!(
        case_id: follow_up.id, visit_id: visit.id, code: code, reason: reason, created_at: now
      )
    end
    follow_up.id
  end
end
