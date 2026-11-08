class BoardCaseSerializer
  def initialize(entry, resolution:)
    @entry = entry
    @resolution = resolution
  end

  def as_json
    open_issues = @entry.issues.select { |issue| issue.resolved_at.nil? }.sort_by(&:id)
    unanswered_starts = open_issues.select { |issue| issue.code == "no_response" }.filter_map { |issue| issue.visit.starts_at }
    issue_codes = open_issues.map(&:code)
    has_open_issues = open_issues.any?
    patient_available = @entry.patient.present?
    reason = if patient_available
      open_issues.map(&:reason).join(" · ") if has_open_issues
    else
      "Restricted data issue"
    end

    @entry.attributes.slice("id", "state", "due_at").merge(
      "owner" => @entry.owner&.name,
      "name" => patient_available ? @entry.patient.display_name : "Patient mapping needs review",
      "reason" => reason,
      "latest" => patient_available ? @entry.events.max_by(&:id)&.body : nil,
      "visits" => patient_available ? open_issues.map(&:visit_id).uniq.length : nil,
      "first_visit" => patient_available ? open_issues.map { |issue| issue.visit.start_at }.min : nil,
      "reminders_blocked" => has_open_issues ? issue_codes.include?("contact") : nil,
      "reply_review" => has_open_issues ? issue_codes.intersect?(%w[patient ambiguous_reply]) : nil,
      "no_response_start_at" => patient_available ? unanswered_starts.min&.iso8601 : nil,
      "no_response" => has_open_issues ? issue_codes.include?("no_response") : nil,
      "delivery_failed" => has_open_issues ? issue_codes.include?("delivery") : nil,
      "resolution" => @resolution
    )
  end
end
