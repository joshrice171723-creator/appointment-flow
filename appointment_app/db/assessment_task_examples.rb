# Assessment setup only. The replica stores final source records. Replay shows
# earlier source values in the app cache inside the setup transaction.
class AssessmentTaskExamples
  SCENARIOS = {
    missing_birthdate: ["Missing birthdate", "contact"],
    guardian: ["Missing guardian authorization", "contact"],
    missing_phone: ["Missing phone and email", "contact"],
    invalid_phone: ["Invalid phone and no email", "contact"],
    language: ["Unsupported language", "contact"],
    permission: ["No contact permission", "contact"],
    opt_out: ["SMS opt-out", "contact"],
    appointment_time: ["Appointment outside clinic days", "contact"],
    delivery: ["Delivery failure", "delivery"],
    no_response: ["No response", "no_response"],
    decline: ["Patient declined", "patient"],
    call_me: ["YES but please call me", "patient"],
    ambiguous: ["Reply matches multiple appointments", "ambiguous_reply"]
  }.freeze
  NOVEMBER_CORRECTIONS = %i[missing_birthdate invalid_phone permission delivery].freeze
  REPLIES = {
    opt_out: "STOP", decline: "NO", call_me: "Yes, but please call me.", ambiguous: "YES"
  }.freeze
  FIRST_ID = 9_200_000
  HISTORICAL_ID_OFFSET = 100_000
  Example = Data.define(:scenario, :name, :code, :id, :cohort)

  class FailedDelivery
    def deliver(...)
      ["failed", nil]
    end
  end

  def self.examples(clinic_id)
    SCENARIOS.each_with_index.flat_map do |(scenario, (name, code)), index|
      id = FIRST_ID + clinic_id * 1_000 + index * 10
      history_id = id + HISTORICAL_ID_OFFSET
      rows = [Example.new(scenario, name, code, id, :open),
              Example.new(scenario, name, code, history_id, :launch_month)]
      rows << Example.new(scenario, name, code, history_id + 5, :next_month) if NOVEMBER_CORRECTIONS.include?(scenario)
      rows
    end
  end

  def self.seed_replica(now:, clinics:, launch:)
    ReplicaSeed::Record.transaction do
      clinics.each do |clinic|
        clinic_id = clinic.fetch("id")
        local_now = now.in_time_zone(clinic.fetch("timezone"))
        examples(clinic_id).each do |example|
          next if ReplicaSeed::Patient.exists?(example.id)

          start = appointment_time(example, local_now, launch)
          next unless start

          create_source_example(example, clinic_id, start)
        end
      end
    end
  end

  def self.appointment_time(example, now, launch)
    if example.cohort == :open
      slot = SCENARIOS.keys.index(example.scenario)
      day = now.to_date + 1 + slot % 4
      hour = [9, 11, 13, 15, 16].fetch(slot % 5)
      if example.scenario == :appointment_time
        day = now.to_date
        day += 1 until day.sunday?
        hour = 15
        day += 7 if day == now.to_date && now.hour >= hour
      elsif example.scenario == :no_response
        soon = now + 36.hours
        day = soon.to_date
        hour = soon.hour
        if day.sunday?
          day -= 1
          hour = 23
        end
      else
        day += 1 if day.sunday?
      end
    else
      month = example.cohort == :launch_month ? launch : launch.next_month.beginning_of_month
      offset = example.cohort == :launch_month ? 7 + SCENARIOS.keys.index(example.scenario) :
        2 + NOVEMBER_CORRECTIONS.index(example.scenario)
      day = month + offset
      day += 1 if day.sunday?
      return if day >= now.to_date

      hour = 15
    end
    Time.utc(day.year, day.month, day.day, hour)
  end

  def self.create_source_example(example, clinic_id, start)
    id = example.id
    historical = example.cohort != :open
    guardian_id = id + 2 if example.scenario == :guardian
    if guardian_id
      ReplicaSeed::Patient.create!(id: guardian_id, first_name: "Authorized", last_name: "Adult for example #{id}",
        birthdate: Date.new(1980, 1, 1), wireless_phone: phone(guardian_id), preferred_language: "en")
    end

    fields = {
      id: id, first_name: example.name, last_name: historical ? "(#{start.strftime('%b')} follow-up)" : "(open example)",
      birthdate: guardian_id ? start.to_date.years_ago(12) : Date.new(1988, 1, 1),
      guarantor_id: guardian_id, wireless_phone: phone(id), preferred_language: "en"
    }
    fields.merge!(contact_problem(example.scenario)) unless historical
    fields[:email] = "patient.#{id}@example.test" if historical && example.scenario == :opt_out
    ReplicaSeed::Patient.create!(fields)

    starts = example.scenario == :ambiguous ? [start - 1.hour, start] : [start]
    starts.each_with_index do |at, index|
      declined = example.scenario == :decline || index == 1
      status = historical ? (declined ? "unscheduled" : "complete") : "scheduled"
      ReplicaSeed::Appointment.create!(id: id + index, patient_id: id, clinic_id: clinic_id,
        start_at: at, length_minutes: 30, status: status, provider_name: "Dr. Jordan Patel",
        procedure_note: example.name, updated_at: historical ? at + 1.hour : at - 7.days)
    end
  end

  def self.contact_problem(scenario)
    case scenario
    when :missing_birthdate then { birthdate: nil }
    when :missing_phone then { wireless_phone: nil }
    when :invalid_phone then { wireless_phone: "Old number: 512-555-0100" }
    when :language then { preferred_language: "fr" }
    when :opt_out then { email: nil }
    else {}
    end
  end

  def self.phone(id)
    exchange = id >= FIRST_ID + HISTORICAL_ID_OFFSET ? 557 : 556
    format("(737) %d-%04d", exchange, id % 10_000)
  end

  def initialize(db, now:)
    @db = db
    @now = now
  end

  def replay
    ClinicSetting.find_each do |setting|
      staff = StaffMember.where(clinic_id: setting.clinic_id).order(:id).first
      next unless staff

      self.class.examples(setting.clinic_id).each do |example|
        appointments = Appointment.for_clinic(setting.clinic_id).where(patient_id: example.id).chronological.to_a
        next if appointments.empty? || FollowUpCase.exists?(patient_id: example.id, clinic_id: setting.clinic_id)

        replay_example(example, appointments, setting, staff)
      end
    end
  end

  private

  def replay_example(example, appointments, setting, staff)
    historical = example.cohort != :open
    clinic_id = setting.clinic_id
    final_appointments = appointments.to_h do |appointment|
      [appointment.id, { status: appointment.status, start_at: appointment.start_at }]
    end
    if historical
      Appointment.where(id: final_appointments.keys).update_all(status: "scheduled")
      patient = Patient.find(example.id)
      earlier_fields = self.class.contact_problem(example.scenario)
      final_fields = patient.attributes.slice(*earlier_fields.keys.map(&:to_s))
      Patient.where(id: patient.id).update_all(earlier_fields) if earlier_fields.any?
      if example.scenario == :appointment_time
        day = appointments.first.start_at.to_date.prev_occurring(:sunday)
        Appointment.where(id: appointments.first.id).update_all(start_at: Time.utc(day.year, day.month, day.day, 15))
      end
    end

    visits = reconcile(final_appointments.keys, clinic_id, @now)
    first = visits.first
    return if !historical && first.starts_at_utc && first.starts_at_utc <= @now

    send_at = historical ? first.reminder_at(days_before: ReminderSchedule::INITIAL_DAYS_BEFORE) : delivery_time(setting)
    if example.scenario == :permission
      first.contact_permission.update!(sms: false, email: false)
      visits = reload_visits(visits)
    end
    hold_at = historical ? send_at + 15.minutes : @now
    if example.code == "contact" && example.scenario != :opt_out
      run_batch(visits, at: hold_at, send_reminders: false)
    else
      transport = example.scenario == :delivery ? FailedDelivery.new : ReminderFlow::FakeSender.new
      run_batch(visits, at: send_at, transport: transport)
      if (text = REPLIES[example.scenario])
        receive_reply(first, first.messages.sent.first!, text, at: send_at + 5.minutes, stage: "initial")
      end
      if example.scenario == :no_response
        hold_at = first.reminder_at(days_before: 1) if historical
        run_batch(visits, at: hold_at, send_reminders: false)
      elsif example.scenario == :opt_out
        run_batch(visits, at: hold_at, send_reminders: false)
      end
    end

    issues = FollowUpIssue.open.where(visit_id: visits.map(&:id), code: example.code).order(:id).to_a
    raise ReminderFlow::Conflict, "Assessment example did not create #{example.name} work." if issues.empty?
    return unless historical

    correction_delay = case example.scenario
                       when :guardian then 2.days
                       when :missing_birthdate, :invalid_phone then 1.day
                       else 30.minutes
                       end
    corrected_at = hold_at + correction_delay
    case example.code
    when "contact"
      restore_contact(example, visits, final_fields, final_appointments, at: corrected_at)
    when "delivery"
      retry_at = first.reminder_at(days_before: ReminderSchedule::FOLLOW_UP_DAYS_BEFORE)
      run_batch(visits, at: retry_at)
      receive_reply(first, first.messages.sent.order(:id).last!, "YES", at: retry_at + 5.minutes, stage: "retry")
    else
      issues.each do |issue|
        canceled = final_appointments.fetch(issue.visit.appointment_id).fetch(:status) == "unscheduled"
        resolve_issue(issue, staff, canceled ? "canceled" : "confirmed", at: corrected_at)
      end
    end
    if FollowUpIssue.open.exists?(id: issues.map(&:id))
      raise ReminderFlow::Conflict, "Assessment example did not resolve #{example.name} work."
    end

    final_appointments.each { |id, fields| Appointment.where(id: id).update_all(fields) }
    recorded_at = Visit.clinic_wall_time_to_utc(appointments.last.updated_at, setting.timezone)
    reconcile(final_appointments.keys, clinic_id, recorded_at)
  end

  def restore_contact(example, visits, final_fields, final_appointments, at:)
    visit = visits.first
    Patient.where(id: example.id).update_all(final_fields) if final_fields.any?
    if example.scenario == :guardian
      visit.contact_permission.update!(authorized_guarantor_id: visit.patient.guarantor_id)
    elsif example.scenario == :permission
      visit.contact_permission.update!(sms: true)
    elsif example.scenario == :appointment_time
      start_at = final_appointments.fetch(visit.appointment_id).fetch(:start_at)
      Appointment.where(id: visit.appointment_id).update_all(start_at: start_at)
      visits = reconcile(final_appointments.keys, visit.clinic_id, at)
      at = [at, visits.first.reminder_at(days_before: ReminderSchedule::INITIAL_DAYS_BEFORE)].max
    elsif example.scenario == :opt_out
      # STOP remains effective for SMS. The updated PMS email allows the next reminder.
      at = visit.reminder_at(days_before: 1)
    end

    visits = reload_visits(visits)
    run_batch(visits, at: at)
    corrected_visit = visits.first
    receipt = corrected_visit.messages.sent.order(:id).last!
    if receipt.created_at < at || (example.scenario == :opt_out && receipt.channel != "Email")
      raise ReminderFlow::Conflict, "Assessment example did not deliver a reminder after #{example.name} was corrected."
    end
    receive_reply(corrected_visit, receipt, "YES", at: at + 5.minutes, stage: "corrected")
  end

  def reconcile(ids, clinic_id, at)
    flow = ReminderFlow.new(@db, now: at)
    Appointment.where(id: ids).each { |appointment| flow.reconcile_appointment(appointment, clinic_id: clinic_id) }
    Visit.current.where(appointment_id: ids).chronological.with_context.to_a
  end

  def reload_visits(visits)
    Visit.where(id: visits.map(&:id)).chronological.with_context.to_a
  end

  def delivery_time(setting)
    local_now = @now.in_time_zone(setting.timezone)
    at = local_now.change(hour: ReminderSchedule::REMINDER_HOUR, min: 0, sec: 0, usec: 0)
    at > local_now - 15.minutes ? at - 1.day : at
  end

  def run_batch(visits, at:, send_reminders: true, transport: ReminderFlow::FakeSender.new)
    flow = ReminderFlow.new(@db, now: at, sender: transport)
    flow.reminder_sender.call(visits: visits, clinic_id: visits.first.clinic_id,
      pending_change_ids: Set.new, send_reminders: send_reminders)
  end

  def receive_reply(visit, receipt, text, at:, stage:)
    ReceiveReply.new(now: at).reply(visit: visit, text: text, receipt: receipt,
      request_key: "assessment-task-#{visit.appointment_id}-#{stage}")
  end

  def resolve_issue(issue, staff, outcome, at:)
    follow_up = issue.follow_up_case
    actions = []
    actions << { outcome: "claim" } unless follow_up.owner_id
    note = outcome == "canceled" ? "Spoke with the patient and recorded the cancellation." :
      "Spoke with the patient and confirmed the appointment."
    actions << { outcome: outcome, issue_id: issue.id, note: note }
    actions.each do |action|
      result = RecordFollowUp.call(now: at, follow_up: follow_up.reload, staff_id: staff.id,
        staff_name: staff.name, version: follow_up.version, issue_id: nil, note: nil, **action)
      raise ReminderFlow::Conflict, result.fetch(:error) if result.key?(:error)
    end
  end
end
