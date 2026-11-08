require "securerandom"

class ReminderFlow
  NO_RESPONSE_LEAD_TIME = 48.hours
  RECEIPT_TOKEN_BYTES = 16
  # Source timestamps are clinic-local; these bounds include the UTC date offset.
  REMINDER_LOOKBACK_DAYS = 1
  REMINDER_LOOKAHEAD_DAYS = 9
  class Conflict < StandardError; end

  class FakeSender
    def deliver(db, channel:, destination:, body:, key:)
      failed = DemoState.where(id: 1, fail_next: true).update_all(fail_next: false).positive?
      failed ? ["failed", nil] : ["sent", "fake-#{key}"]
    end
  end

  def initialize(db, sender: FakeSender.new)
    @db = db
    @sender = sender
  end

  def execute_sql_rows(sql, *args)
    @db.exec_params(sql, args).to_a
  end

  def execute_sql_first_row(sql, *args)
    execute_sql_rows(sql, *args).first
  end

  def now
    @now ||= Time.current
  end

  def sync_status
    SourceSync.status
  end

  def clinics
    Clinic.joins(:setting).includes(:setting).order(:id).map do |clinic|
      clinic.attributes.slice("id", "name", "city", "state")
        .merge("timezone" => clinic.setting.timezone, "sender" => clinic.setting.sender)
    end
  end

  def lock(clinic_id)
    Database.lock_clinic(clinic_id)
  end

  def lock_snapshot
    Database.lock_snapshot
  end

  def import_snapshot
    PmsSnapshot.new(@db).refresh
  end

  def refresh_snapshot_if_stale
    return unless sync_status["stale"]

    lock_snapshot
    import_snapshot if sync_status["stale"]
  end

  def restore_demo
    lock_snapshot
    @now = nil
    @db.exec("DROP SCHEMA desk CASCADE")
    @db.exec("TRUNCATE pms.appointments,pms.patients,pms.clinics CASCADE")
    @db.exec(File.read(Rails.root.join("schema.sql"), encoding: "UTF-8"))
    import_snapshot
    DemoSeed.load(@db, now: now)
  end

  def reconcile_appointments(clinic_id)
    lock(clinic_id)
    resolve_finished_follow_ups(clinic_id)
    Appointment.needing_reconciliation(clinic_id, now: now).each do |appointment|
      Database.lock_appointment(appointment.id)
      previous_visit = Visit.current.find_by(appointment_id: appointment.id)
      revision = appointment.confirmation_revision

      if previous_visit && (previous_visit.revision != revision || appointment.status != "scheduled")
        previous_visit.update!(current: false)
        close_visit_follow_ups(previous_visit, "The PMS changed or removed this appointment time.")
        previous_visit = nil
      end
      next if previous_visit || appointment.status != "scheduled" || appointment.clinic_id != clinic_id

      Visit.create!(
        appointment_id: appointment.id,
        patient_id: appointment.patient_id,
        clinic_id: clinic_id,
        revision: revision,
        start_at: appointment.start_at
      )
    end
    nil
  end

  def load_visits(clinic, current: true, ids: nil, patient_id: nil, days: nil)
    records = Visit.for_clinic(clinic).joins(:clinic, :clinic_setting)
    records = records.current if current
    records = records.where(id: ids) unless ids.nil?
    records = records.for_patient(patient_id) unless patient_id.nil?
    records = records.within_window(days.begin, days.end) if days

    records.chronological.with_context.to_a
  end

  def appointment_start_utc(visit)
    visit.starts_at
  end

  delegate :phone, :address, :hold, :hold_code, to: :contact_policy
  delegate :english?, :message_language, :message_body, to: :message_templates

  def contact_policy
    @contact_policy ||= ContactPolicy.new(now)
  end

  def recipient(visit)
    contact_policy.for_visit(visit)
  end

  def message_templates
    @message_templates ||= MessageTemplates.new
  end

  delegate :resolutions, :finish_cases, :resolve_finished_follow_ups,
    :close_visit_follow_ups, :issue, to: :follow_ups

  def follow_ups
    FollowUpWorkflow.new(now: now)
  end

  def pending_pms_changes(clinic)
    current_visits = Visit.current.for_clinic(clinic).select(:id)
    ActivityEvent.where(visit_id: current_visits, kind: %w[rescheduled canceled]).pluck(:visit_id).to_set
  end

  def due_batches
    ClinicSetting.order(:clinic_id).filter_map do |setting|
      zone = Time.find_zone(setting.timezone)
      next unless zone

      local_time = now.in_time_zone(zone)
      today = local_time.to_date
      already_ran = setting.last_reminder_on && setting.last_reminder_on >= today
      [setting.clinic_id, today] if ReminderSchedule::SEND_HOURS.cover?(local_time.hour) && !already_ran
    end
  end

  # The daily marker and all fake deliveries succeed or roll back together.
  def run_daily_batch(clinic_id, day)
    @db.transaction do
      lock(clinic_id)
      settings = ClinicSetting.where(clinic_id: clinic_id)
      due = settings.where(last_reminder_on: nil).or(settings.where(last_reminder_on: ...day))
      next 0 if due.update_all(last_reminder_on: day).zero?

      count = run(clinic_id)
      raise Conflict, "Refresh the PMS before running reminders." if sync_status["stale"]

      count
    end
  end

  def run(clinic_id, send_reminders: true)
    @db.transaction do
      reconcile_appointments(clinic_id)
      today = now.utc.to_date
      current_visits = load_visits(clinic_id, days: (today - REMINDER_LOOKBACK_DAYS)...(today + REMINDER_LOOKAHEAD_DAYS))
      next 0 if current_visits.empty? || sync_status["stale"]

      process_visits(clinic_id, current_visits, send_reminders: send_reminders)
    end
  end

  def deliver(visit:, channel:, destination:, purposes:, recipient_id:)
    contact = recipient(visit)
    body = message_body(visit, channel, purposes, language: contact&.language)
    token = SecureRandom.hex(RECEIPT_TOKEN_BYTES)
    status, receipt = @sender.deliver(@db, channel: channel, destination: destination, body: body, key: token)
    message = Message.create!(
      patient_id: visit.patient_id, clinic_id: visit.clinic_id,
      clinic_name: visit.clinic.name, sender: visit.sender,
      channel: channel, destination: destination, body: body, token: token,
      created_at: now, status: status, receipt: receipt, recipient_id: recipient_id
    )
    MessageItem.insert_all!(purposes.map do |purpose|
      { message_id: message.id, visit_id: visit.id, purpose: purpose }
    end)
    record_activity(actor: "Fake #{channel}", kind: status, body: purposes.join(", "),
                    visit_id: visit.id, message_id: message.id)
    issue(visit, "delivery", "#{channel} delivery failed. Review contact details.") if status == "failed"
    status
  end

  def record_activity(actor:, kind:, body:, case_id: nil, visit_id: nil, message_id: nil, request_key: nil)
    ActivityEvent.record(
      actor: actor, kind: kind, body: body, at: now,
      case_id: case_id, visit_id: visit_id, message_id: message_id, request_key: request_key
    )
  end

  def confirm(visit, actor, agreement: false)
    visit.confirm!(actor: actor, at: now, agreement: agreement)
  end

  def reply(visit:, text:, receipt:, request_key:)
    ReceiveReply.new(now: now).reply(visit: visit, text: text, receipt: receipt, request_key: request_key)
  end

  private

  def process_visits(clinic_id, current_visits, send_reminders:)
    visit_ids = current_visits.map(&:id)
    issues = FollowUpIssue.where(visit_id: visit_ids).to_a
    # A handled reply still suppresses another confirmation request.
    historical_reply_issues = issues.select { |issue| %w[patient ambiguous_reply].include?(issue.code) }
    responded_visit_ids = historical_reply_issues.map(&:visit_id).to_set
    responded_visit_ids.merge(ActivityEvent.where(visit_id: visit_ids, kind: "opt_out").pluck(:visit_id))
    open_issues_by_visit = issues.select { |issue| issue.resolved_at.nil? }.group_by(&:visit_id)
    pending_changes = pending_pms_changes(clinic_id)
    opt_outs = OptOut.where(clinic_id: clinic_id).pluck(:destination).to_set
    attempts_by_visit = if send_reminders
      MessageItem.where(visit_id: visit_ids).includes(:message).group_by(&:visit_id)
    else
      {}
    end

    current_visits.sum do |visit|
      process_visit(
        visit, pending_change: pending_changes.include?(visit.id),
        responded: responded_visit_ids.include?(visit.id), open_issues: open_issues_by_visit.fetch(visit.id, []),
        opt_outs: opt_outs, attempts: attempts_by_visit.fetch(visit.id, []), send_reminders: send_reminders
      )
    end
  end

  def process_visit(visit, pending_change:, responded:, open_issues:, opt_outs:, attempts:, send_reminders:)
    return 0 if pending_change || !within_outreach_window?(visit)

    contact = recipient(visit)
    blocker = ContactPolicy::HOLD_MESSAGES[hold_code(visit, contact: contact)]
    destinations = blocker ? {} : contact_policy.destinations(visit, contact: contact, opt_outs: opt_outs)
    blocker ||= "No permitted SMS or email channel. Check permissions and opt-outs." if destinations.empty?
    reconcile_contact_work(visit, blocker: blocker, responded: responded, open_issues: open_issues)
    review_pending = open_issues.any? { |issue| %w[patient ambiguous_reply].include?(issue.code) }
    return 0 if blocker || !send_reminders || review_pending

    send_due_reminders(visit, contact: contact, destinations: destinations, attempts: attempts, responded: responded)
  end

  def within_outreach_window?(visit)
    start = visit.starts_at
    return true unless start # Invalid wall times need a visible hold.
    return false if start <= now

    initial_at = visit.reminder_at(days_before: ReminderSchedule::INITIAL_DAYS_BEFORE)
    initial_at.nil? || now >= initial_at
  end

  def reconcile_contact_work(visit, blocker:, responded:, open_issues:)
    needs_response = !blocker && !visit.confirmed_at && !responded && visit.starts_at <= now + NO_RESPONSE_LEAD_TIME
    codes = open_issues.map(&:code)
    if codes.include?("no_response") && !needs_response
      close_visit_follow_ups(visit, "The visit no longer needs a no-response follow-up.", codes: ["no_response"])
    end
    if blocker
      issue(visit, "contact", blocker)
      return
    end
    if codes.include?("contact")
      close_visit_follow_ups(visit, "A permitted reminder channel is available again.", codes: ["contact"])
    end
    if needs_response
      issue(visit, "no_response", "No reply and the appointment is within 48 hours. Contact the patient.")
    end
  end

  def send_due_reminders(visit, contact:, destinations:, attempts:, responded:)
    sent = attempts.to_h { |item| [item.purpose, item.message] }
    purposes = ReminderSchedule.new(
      visit: visit, now: now, sent: sent, responded: responded,
      email_available: destinations.key?("Email")
    ).purposes
    return 0 if purposes.empty?

    channel = purposes.include?("backup") ? "Email" : destinations.keys.first
    status = deliver(
      visit: visit, channel: channel, destination: destinations.fetch(channel),
      purposes: purposes, recipient_id: contact.id
    )
    initial_sms_failed = status == "failed" && channel == "SMS" && purposes.include?("initial")
    email_fallback_available = destinations.key?("Email")
    return 1 unless initial_sms_failed && email_fallback_available

    deliver(visit: visit, channel: "Email", destination: destinations.fetch("Email"),
            purposes: ["backup"], recipient_id: contact.id)
    2
  end
end
