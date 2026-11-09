class ReminderFlow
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

  def initialize(db, sender: FakeSender.new, now: nil)
    @db = db
    @sender = sender
    @now = now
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
    @contact_policy = @follow_ups = @reminder_sender = nil
    DemoSeed.clear
    import_snapshot
    DemoSeed.load(@db, now: now)
  end

  # Call inside the app transaction that also records the staff action or batch.
  def reconcile_appointments(clinic_id)
    lock(clinic_id)
    follow_ups.resolve_finished_follow_ups(clinic_id)
    Appointment.needing_reconciliation(clinic_id, now: now).each do |appointment|
      Database.lock_appointment(appointment.id)
      previous_visit = Visit.current.find_by(appointment_id: appointment.id)
      revision = appointment.confirmation_revision

      if previous_visit && (previous_visit.revision != revision || appointment.status != "scheduled")
        previous_visit.update!(current: false)
        follow_ups.close_visit_follow_ups(previous_visit, "The PMS changed or removed this appointment time.")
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

  def contact_policy
    @contact_policy ||= ContactPolicy.new(now)
  end

  def message_templates
    @message_templates ||= MessageTemplates.new
  end

  def follow_ups
    @follow_ups ||= FollowUpWorkflow.new(now: now)
  end

  def reminder_sender
    @reminder_sender ||= ReminderSender.new(
      db: @db, transport: @sender, now: now, contact_policy: contact_policy,
      message_templates: message_templates, follow_ups: follow_ups
    )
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

      reminder_sender.call(
        visits: current_visits, clinic_id: clinic_id,
        pending_change_ids: pending_pms_changes(clinic_id), send_reminders: send_reminders
      )
    end
  end

end
