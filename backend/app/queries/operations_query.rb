class OperationsQuery
  COUNTS = %w[total completed canceled rescheduled unknown messaged replied patient_confirmed].freeze
  FOLLOW_UP_COUNTS = %w[
    missing_birthdate missing_phone invalid_phone guardian_visits contact no_response delivery
    patient ambiguous_reply other resolved open total decline_replies affirmative_review
    yes_call_replies yes_call_with_follow_up
  ].freeze

  def self.call(now: Time.current, month: nil)
    new(now, month).call
  end

  def initialize(now, month)
    @now = now
    @detail_month = month == "current" ? now.utc.strftime("%Y-%m") : month
    @detail_start = Date.iso8601("#{@detail_month}-01") if @detail_month
    @contact_policy = ContactPolicy.new(now)
    @rows = {}
    @clinics = Clinic.includes(:setting, :reporting_zone).index_by(&:id)
  end

  def call
    outreach_by_revision = message_outreach_by_revision

    Appointment.find_in_batches do |appointments|
      details = appointments.select { |appointment| detailed?(appointment.start_at) }
      ActiveRecord::Associations::Preloader.new(records: details, associations: :patient).call
      appointments.each { |appointment| count_appointment(appointment, outreach_by_revision) }
    end

    # Moved or removed visits keep their message history in the original clinic and month.
    outreach_by_revision.each do |(_appointment_id, _patient_id, clinic_id, start_at), outreach|
      next unless reportable?(clinic_id: clinic_id, start_at: start_at)

      row = row_for(clinic_id: clinic_id, start_at: start_at)
      count_outreach(row, outreach)
    end

    count_follow_up_issues
    clinics = @clinics.values.sort_by(&:name).map do |clinic|
      {
        "id" => clinic.id,
        "name" => clinic.name,
        "messaging_available" => clinic.setting.present?
      }
    end
    rows = @rows.values.sort_by do |row|
      [-Date.parse(row["outcome_month"] + "-01").jd, row["clinic"]]
    end

    OperationsSerializer.new(
      rows: rows.map do |row|
        row.fetch("reply_events").each_value { |event| count_review_reply(row.fetch("follow_up"), event) }
        row.merge("messages_sent" => row.fetch("message_ids").size)
      end,
      clinics: clinics,
      month: @now.utc.to_date.beginning_of_month
    ).as_json
  end

  private

  def detailed?(start_at)
    @detail_month.nil? || start_at.strftime("%Y-%m") == @detail_month
  end

  def count_appointment(appointment, outreach_by_revision)
    revision = revision_key(record: appointment, appointment_id: appointment.id)
    outreach = outreach_by_revision.delete(revision)
    recorded = reportable?(clinic_id: appointment.clinic_id, start_at: appointment.start_at, status: appointment.status)
    row = row_for(clinic_id: appointment.clinic_id, start_at: appointment.start_at)
    if recorded
      row["total"] += 1
      row[appointment.outcome] += 1
    end
    count_source_fields(row.fetch("follow_up"), appointment.patient) if detailed?(appointment.start_at) && appointment.patient
    count_outreach(row, outreach, recorded: recorded) if outreach
  end

  def count_source_fields(counts, patient)
    counts["missing_birthdate"] += 1 if patient.birthdate.nil?
    phone = patient.wireless_phone
    if phone.blank?
      counts["missing_phone"] += 1
    elsif !@contact_policy.phone(phone)
      counts["invalid_phone"] += 1
    end
  end

  def message_outreach_by_revision
    outreach_by_revision = {}
    sent_items = MessageItem.where(message_id: Message.sent.select(:id))
      .includes(:visit, message: :events)

    sent_items.find_each do |item|
      revision = revision_key(record: item.visit, appointment_id: item.visit.appointment_id)
      outreach = outreach_by_revision[revision] ||= {
        message_ids: Set.new, reply_events: {}, replied: false, confirmed: false, guardian: false
      }
      outreach.fetch(:message_ids).add(item.message_id)
      include_details = detailed?(item.visit.start_at)
      recipient_id = item.message.recipient_id
      if include_details
        outreach[:guardian] ||= recipient_id.present? && recipient_id != item.visit.patient_id
      end
      item.message.events.each do |event|
        next unless event.actor == "Patient"

        if include_details && %w[reply ambiguous_reply late_reply].include?(event.kind) &&
           (event.visit_id.nil? || event.visit_id == item.visit_id)
          outreach.fetch(:reply_events)[event.id] = event
        end
        next unless event.visit_id == item.visit_id

        outreach[:replied] = true if %w[confirmation reply].include?(event.kind)
        outreach[:confirmed] = true if event.kind == "confirmation"
      end
    end
    outreach_by_revision
  end

  def count_follow_up_issues
    issues = FollowUpIssue.all
    if @detail_start
      # Keep months represented only by older issues in the comparison.
      issues.joins(:visit).distinct.pluck("desk.visits.clinic_id", Arel.sql("date_trunc('month', desk.visits.start_at)"))
        .each { |clinic_id, start_at| row_for(clinic_id: clinic_id, start_at: start_at) }
      visits = Visit.within_window(@detail_start, @detail_start.next_month)
      issues = issues.where(visit_id: visits.select(:id))
    end
    issues.includes(:visit, :resolution_event).find_each do |issue|
      visit = issue.visit
      row = row_for(clinic_id: visit.clinic_id, start_at: visit.start_at)
      counts = row.fetch("follow_up")
      category = %w[contact no_response delivery patient ambiguous_reply].include?(issue.code) ? issue.code : "other"
      counts[category] += 1
      counts["total"] += 1
      counts[issue.resolved_at ? "resolved" : "open"] += 1
      if issue.code == "contact"
        reason = issue.reason_code.presence || "other"
        holds = row.fetch("contact_holds")[reason] ||= { "open" => 0, "appointment_outcome" => 0, "otherwise_resolved" => 0 }
        resolution = if !issue.resolved_at
          "open"
        elsif %w[confirmed rescheduled canceled].include?(issue.resolution_event&.kind)
          "appointment_outcome"
        else
          "otherwise_resolved"
        end
        holds[resolution] += 1
      end
    end
  end

  def count_review_reply(counts, event)
    text = event.body.to_s
    classification = ReplyClassification.call(text)
    had_follow_up = event.case_id.present? || event.kind == "ambiguous_reply"
    counts["decline_replies"] += 1 if had_follow_up && classification == :decline
    counts["affirmative_review"] += 1 if had_follow_up && ReplyClassification.affirmative_lead?(text)
    return unless classification == :call_request

    counts["yes_call_replies"] += 1
    counts["yes_call_with_follow_up"] += 1 if had_follow_up
  end

  def revision_key(record:, appointment_id:)
    [appointment_id, record.patient_id, record.clinic_id, record.start_at]
  end

  def reportable?(clinic_id:, start_at:, status: nil)
    return true if %w[complete broken unscheduled].include?(status)

    clinic = @clinics.fetch(clinic_id)
    zone = Time.find_zone(clinic.setting&.timezone || clinic.reporting_zone&.timezone)
    return false unless zone

    # PostgreSQL resolves a repeated wall time using standard time.
    zone.tzinfo.local_to_utc(start_at, false) <= @now
  rescue TZInfo::PeriodNotFound
    zone.local(
      start_at.year, start_at.month, start_at.day,
      start_at.hour, start_at.min, start_at.sec + start_at.subsec
    ) <= @now
  end

  def row_for(clinic_id:, start_at:)
    month = start_at.strftime("%Y-%m")
    @rows[[clinic_id, month]] ||= COUNTS.index_with(0).merge(
      "clinic_id" => clinic_id,
      "clinic" => @clinics.fetch(clinic_id).name,
      "outcome_month" => month,
      "message_ids" => Set.new,
      "reply_events" => {},
      "contact_holds" => {},
      "follow_up" => FOLLOW_UP_COUNTS.index_with(0)
    )
  end

  def count_outreach(row, outreach, recorded: true)
    row.fetch("reply_events").merge!(outreach.fetch(:reply_events))
    row.fetch("follow_up")["guardian_visits"] += 1 if outreach.fetch(:guardian)
    return unless recorded

    row.fetch("message_ids").merge(outreach.fetch(:message_ids))
    row["messaged"] += 1
    row["replied"] += 1 if outreach.fetch(:replied)
    row["patient_confirmed"] += 1 if outreach.fetch(:confirmed)
  end
end
