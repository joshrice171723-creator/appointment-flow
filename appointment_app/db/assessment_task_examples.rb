# Assessment-only inputs and workflow replay. The running app never loads this file.
class AssessmentTaskExamples
  SCENARIOS = {
    "Missing birthdate" => "contact",
    "Missing guardian authorization" => "contact",
    "Missing phone and email" => "contact",
    "Invalid phone and no email" => "contact",
    "Unsupported language" => "contact",
    "No contact permission" => "contact",
    "SMS opt-out" => "contact",
    "Appointment outside clinic days" => "contact",
    "Delivery failure" => "delivery",
    "No response" => "no_response",
    "Patient declined" => "patient",
    "YES but please call me" => "patient",
    "Reply matches multiple appointments" => "ambiguous_reply"
  }.freeze
  FIRST_ID = 9_200_000

  class FailedDelivery
    def deliver(...)
      ["failed", nil]
    end
  end

  def self.each_example(clinic_id)
    SCENARIOS.each_with_index do |(name, code), index|
      [false, true].each do |resolved|
        id = FIRST_ID + clinic_id * 1_000 + index * 10 + (resolved ? 5 : 0)
        yield name, code, id, resolved
      end
    end
  end

  def self.seed_replica(now:, clinics:)
    ReplicaSeed::Record.transaction do
      clinics.each do |clinic|
        clinic_id = clinic.fetch("id")
        local_now = now.in_time_zone(clinic.fetch("timezone"))
        each_example(clinic_id) do |name, _, id, resolved|
          next if ReplicaSeed::Patient.exists?(id)

          create_source_example(name, id, resolved, clinic_id, local_now)
        end
      end
    end
  end

  def self.create_source_example(name, id, resolved, clinic_id, local_now)
    adult_id = id + 2 if name == "Missing guardian authorization"
    if adult_id
      ReplicaSeed::Patient.create!(id: adult_id, first_name: "Authorized", last_name: "Adult for example #{id}",
        birthdate: Date.new(1980, 1, 1), wireless_phone: example_phone(adult_id), preferred_language: "en")
    end
    birthdate = adult_id ? local_now.to_date.years_ago(12) : Date.new(1988, 1, 1)
    phone = case name
            when "Missing phone and email" then nil
            when "Invalid phone and no email" then "Old number: 512-555-0100"
            else example_phone(id)
            end
    ReplicaSeed::Patient.create!(
      id: id, first_name: name, last_name: resolved ? "(resolved example)" : "(open example)",
      birthdate: name == "Missing birthdate" ? nil : birthdate, guarantor_id: adult_id,
      wireless_phone: phone, preferred_language: name == "Unsupported language" ? "fr" : "en"
    )

    day = local_now.to_date + 1
    day += 1 if day.sunday?
    hour = 17
    if name == "Appointment outside clinic days"
      day = local_now.to_date
      day += 1 until day.sunday?
      hour = 23
      day += 7 if day == local_now.to_date && local_now.hour >= hour
    elsif name == "No response"
      soon = local_now + 36.hours
      day = soon.to_date
      hour = soon.hour
      if day.sunday?
        day -= 1
        hour = 23
      end
    end
    start_at = Time.utc(day.year, day.month, day.day, hour)
    starts = name == "Reply matches multiple appointments" ? [start_at - 1.hour, start_at] : [start_at]
    starts.each_with_index do |start, index|
      ReplicaSeed::Appointment.create!(id: id + index, patient_id: id, clinic_id: clinic_id,
        start_at: start, length_minutes: 30, status: "scheduled",
        provider_name: "Dr. Jordan Patel", procedure_note: name, updated_at: start - 7.days)
    end
  end

  def self.example_phone(id)
    format("(737) 556-%04d", id % 10_000)
  end

  def initialize(db, now:)
    @db = db
    @now = now
  end

  def replay
    ClinicSetting.find_each do |setting|
      staff = StaffMember.where(clinic_id: setting.clinic_id).order(:id).first
      next unless staff

      self.class.each_example(setting.clinic_id) do |name, code, id, resolved|
        appointments = Appointment.for_clinic(setting.clinic_id).where(patient_id: id).chronological.to_a
        next if appointments.empty? || FollowUpCase.exists?(patient_id: id, clinic_id: setting.clinic_id)

        run_example(name, code, appointments, setting, staff, resolved)
      end
    end
  end

  private

  def run_example(name, code, appointments, setting, staff, resolved)
    clinic_id = setting.clinic_id
    flow = ReminderFlow.new(@db, now: @now)
    appointments.each { |appointment| flow.reconcile_appointment(appointment, clinic_id: clinic_id) }
    visit_ids = Visit.current.where(appointment_id: appointments.map(&:id)).pluck(:id)
    visits = Visit.where(id: visit_ids).chronological.with_context.to_a
    visit = visits.first
    return if visit.starts_at_utc && visit.starts_at_utc <= @now

    if name == "No contact permission"
      visit.contact_permission.update!(sms: false, email: false)
      visits = Visit.where(id: visit_ids).chronological.with_context.to_a
    end

    if code == "contact" && name != "SMS opt-out"
      hold_flow = name == "Missing guardian authorization" && resolved ? ReminderFlow.new(@db, now: delivery_time(setting)) : flow
      send_batch(hold_flow, visits, send_reminders: false)
    else
      send_at = delivery_time(setting)
      transport = code == "delivery" ? FailedDelivery.new : ReminderFlow::FakeSender.new
      send_batch(ReminderFlow.new(@db, now: send_at, sender: transport), visits)
      text = {
        "SMS opt-out" => "STOP", "Patient declined" => "NO",
        "YES but please call me" => "Yes, but please call me.",
        "Reply matches multiple appointments" => "YES"
      }[name]
      if text
        receipt = visit.messages.sent.first!
        ReceiveReply.new(now: send_at + 5.minutes).reply(visit: visit, text: text, receipt: receipt,
          request_key: "assessment-task-#{visit.appointment_id}")
      end
      send_batch(flow, visits, send_reminders: false) if code.in?(%w[contact no_response])
    end

    issues = FollowUpIssue.open.where(visit_id: visit_ids, code: code).order(:id).to_a
    raise ReminderFlow::Conflict, "Assessment example did not create #{name} work." if issues.empty?
    return unless resolved

    if name == "Missing guardian authorization"
      visit.contact_permission.update!(authorized_guarantor_id: visit.patient.guarantor_id)
      visits = Visit.where(id: visit_ids).chronological.with_context.to_a
      send_batch(ReminderFlow.new(@db, now: delivery_time(setting) + 10.minutes), visits)
    else
      issues.each do |issue|
        outcome = code == "contact" || name == "Patient declined" ? "canceled" : "confirmed"
        resolve_issue(issue, staff, outcome)
      end
    end
    if FollowUpIssue.open.exists?(id: issues.map(&:id))
      raise ReminderFlow::Conflict, "Assessment example did not resolve #{name} work."
    end
  end

  def delivery_time(setting)
    local_now = @now.in_time_zone(setting.timezone)
    at = local_now.change(hour: ReminderSchedule::REMINDER_HOUR, min: 0, sec: 0, usec: 0)
    at > local_now - 15.minutes ? at - 1.day : at
  end

  def send_batch(flow, visits, send_reminders: true)
    flow.reminder_sender.call(visits: visits, clinic_id: visits.first.clinic_id,
      pending_change_ids: Set.new, send_reminders: send_reminders)
  end

  def resolve_issue(issue, staff, outcome)
    follow_up = issue.follow_up_case
    actions = []
    actions << { outcome: "claim" } unless follow_up.owner_id
    note = outcome == "canceled" ? "Reviewed the issue and recorded cancellation." : "Spoke with the patient and confirmed the appointment."
    actions << { outcome: outcome, issue_id: issue.id, note: note }

    actions.each do |action|
      result = RecordFollowUp.call(now: @now, follow_up: follow_up.reload, staff_id: staff.id,
        staff_name: staff.name, version: follow_up.version, issue_id: nil, note: nil, **action)
      raise ReminderFlow::Conflict, result.fetch(:error) if result.key?(:error)
    end
  end
end
