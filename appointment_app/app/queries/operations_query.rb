class OperationsQuery
  COUNTS = %w[total completed canceled rescheduled unknown messaged replied].freeze

  def self.call(flow)
    new(flow.now).call
  end

  def initialize(now)
    @now = now
    @rows = {}
    @clinics = Clinic.includes(:setting, :reporting_zone).index_by(&:id)
  end

  def call
    replies_by_revision = message_replies_by_revision

    Appointment.find_each do |appointment|
      revision = revision_key(record: appointment, appointment_id: appointment.id)
      message_sent = replies_by_revision.key?(revision)
      patient_replied = replies_by_revision.delete(revision)
      next unless reportable?(
        clinic_id: appointment.clinic_id,
        start_at: appointment.start_at,
        status: appointment.status
      )

      row = row_for(clinic_id: appointment.clinic_id, start_at: appointment.start_at)
      row["total"] += 1
      row[appointment.outcome] += 1
      count_message(row, replied: patient_replied) if message_sent
    end

    # Moved or removed visits keep their message history in the original clinic and month.
    replies_by_revision.each do |(_appointment_id, _patient_id, clinic_id, start_at), patient_replied|
      next unless reportable?(clinic_id: clinic_id, start_at: start_at)

      row = row_for(clinic_id: clinic_id, start_at: start_at)
      count_message(row, replied: patient_replied)
    end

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
      rows: rows,
      clinics: clinics,
      month: @now.utc.to_date.beginning_of_month
    ).as_json
  end

  private

  def message_replies_by_revision
    replies = {}
    sent_items = MessageItem.where(message_id: Message.sent.select(:id))
      .includes(:visit, message: :events)

    sent_items.find_each do |item|
      revision = revision_key(record: item.visit, appointment_id: item.visit.appointment_id)
      patient_replied = item.message.events.any? do |event|
        event.visit_id == item.visit_id &&
          event.actor == "Patient" &&
          %w[confirmation reply].include?(event.kind)
      end
      replies[revision] = replies.fetch(revision, false) || patient_replied
    end
    replies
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
      "outcome_month" => month
    )
  end

  def count_message(row, replied:)
    row["messaged"] += 1
    row["replied"] += 1 if replied
  end
end
