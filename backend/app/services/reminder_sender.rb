require "securerandom"

# Runs inside ReminderFlow's batch transaction. ContactPolicy selects recipients;
# ReminderSchedule selects due purposes; this class records delivery and contact work.
class ReminderSender
  NO_RESPONSE_LEAD_TIME = 48.hours
  RECEIPT_TOKEN_BYTES = 16

  def initialize(transport:, now:, contact_policy:, message_templates:, follow_ups:)
    @transport = transport
    @now = now
    @contact_policy = contact_policy
    @message_templates = message_templates
    @follow_ups = follow_ups
  end

  def call(visits:, clinic_id:, send_reminders:)
    visit_ids = visits.map(&:id)
    pending_change_ids = Visit.current.where(id: visit_ids).with_pending_pms_change.pluck(:id).to_set
    issues = FollowUpIssue.for_visits(visit_ids).to_a
    # A handled reply still suppresses another confirmation request.
    responded_visit_ids = issues.select { |issue| %w[patient ambiguous_reply].include?(issue.code) }.flat_map(&:affected_visit_ids).to_set
    responded_visit_ids.merge(ActivityEvent.where(visit_id: visit_ids, kind: "opt_out").pluck(:visit_id))
    open_issues_by_visit = FollowUpIssue.group_by_visit(issues.select { |issue| issue.resolved_at.nil? })
    opt_outs = OptOut.where(clinic_id: clinic_id).pluck(:destination).to_set
    attempts_by_visit = if send_reminders
      MessageItem.where(visit_id: visit_ids).includes(:message).group_by(&:visit_id)
    else
      {}
    end

    visits.sum do |visit|
      process_visit(
        visit, pending_change: pending_change_ids.include?(visit.id),
        responded: responded_visit_ids.include?(visit.id), open_issues: open_issues_by_visit.fetch(visit.id, []),
        opt_outs: opt_outs, attempts: attempts_by_visit.fetch(visit.id, []), send_reminders: send_reminders
      )
    end
  end

  def deliver(visit:, channel:, destination:, purposes:, recipient_id:)
    contact = @contact_policy.for_visit(visit)
    body = @message_templates.message_body(visit, channel, purposes, language: contact&.language)
    token = SecureRandom.hex(RECEIPT_TOKEN_BYTES)
    status, receipt = @transport.deliver(channel: channel, destination: destination, body: body, key: token)
    message = Message.create!(
      patient_id: visit.patient_id, clinic_id: visit.clinic_id,
      clinic_name: visit.clinic.name, sender: visit.sender,
      channel: channel, destination: destination, body: body, token: token,
      created_at: @now, status: status, receipt: receipt, recipient_id: recipient_id
    )
    MessageItem.insert_all!(purposes.map do |purpose|
      { message_id: message.id, visit_id: visit.id, purpose: purpose }
    end)
    ActivityEvent.record(
      actor: "Fake #{channel}", kind: status, body: purposes.join(", "), at: @now,
      visit_id: visit.id, message_id: message.id
    )
    @follow_ups.issue(visit, "delivery", "#{channel} delivery failed. Review contact details.") if status == "failed"
    status
  end

  private

  def process_visit(visit, pending_change:, responded:, open_issues:, opt_outs:, attempts:, send_reminders:)
    return 0 if pending_change || !within_outreach_window?(visit)

    decision = @contact_policy.decision(visit, opt_outs: opt_outs)
    reconcile_contact_work(visit, decision: decision, responded: responded, open_issues: open_issues)
    review_pending = open_issues.any? { |issue| %w[patient ambiguous_reply].include?(issue.code) }
    return 0 if decision.reason_code || !send_reminders || review_pending

    send_due_reminders(visit, contact: decision.recipient, destinations: decision.destinations,
      attempts: attempts, responded: responded)
  end

  def within_outreach_window?(visit)
    start = visit.starts_at_utc
    return true unless start # Invalid wall times need a visible hold.
    return false if start <= @now

    initial_at = visit.reminder_at(days_before: ReminderSchedule::INITIAL_DAYS_BEFORE)
    initial_at.nil? || @now >= initial_at
  end

  def reconcile_contact_work(visit, decision:, responded:, open_issues:)
    needs_response = !decision.reason_code && !visit.confirmed_at && !responded && visit.starts_at_utc <= @now + NO_RESPONSE_LEAD_TIME
    codes = open_issues.map(&:code)
    if codes.include?("no_response") && !needs_response
      @follow_ups.close_visit_follow_ups(visit, "The visit no longer needs a no-response follow-up.", codes: ["no_response"])
    end
    if decision.reason_code
      if decision.reason_code == :conflicting_details || !visit.confirmed_at
        @follow_ups.issue(visit, "contact", decision.reason, reason_code: decision.reason_code)
      elsif open_issues.any? { |issue| issue.reason_code == "conflicting_details" } &&
            !@contact_policy.verification_conflict?(visit)
        @follow_ups.close_visit_follow_ups(visit, "The verified details conflict cleared.", codes: ["contact"])
      end
      return
    end
    if codes.include?("contact")
      @follow_ups.close_visit_follow_ups(visit, ContactPolicy::CHANNEL_RESTORED, codes: ["contact"])
    end
    if needs_response
      @follow_ups.issue(visit, "no_response", "No reply and the appointment is within 48 hours. Contact the patient.")
    end
  end

  def send_due_reminders(visit, contact:, destinations:, attempts:, responded:)
    attempts_by_purpose = attempts.to_h { |item| [item.purpose, item.message] }
    purposes = ReminderSchedule.new(
      visit: visit, now: @now, attempts_by_purpose: attempts_by_purpose, responded: responded,
      email_available: destinations.key?(ContactPolicy::EMAIL_CHANNEL)
    ).purposes
    return 0 if purposes.empty?

    channel = purposes.include?("backup") ? ContactPolicy::EMAIL_CHANNEL : destinations.keys.first
    status = deliver(
      visit: visit, channel: channel, destination: destinations.fetch(channel),
      purposes: purposes, recipient_id: contact.id
    )
    initial_sms_failed = status == "failed" && channel == ContactPolicy::SMS_CHANNEL && purposes.include?("initial")
    email_fallback_available = destinations.key?(ContactPolicy::EMAIL_CHANNEL)
    return 1 unless initial_sms_failed && email_fallback_available

    deliver(visit: visit, channel: ContactPolicy::EMAIL_CHANNEL, destination: destinations.fetch(ContactPolicy::EMAIL_CHANNEL),
            purposes: ["backup"], recipient_id: contact.id)
    2
  end
end
