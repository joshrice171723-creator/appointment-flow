class OperationsQuery
  COUNTS = %w[total completed canceled rescheduled unknown messaged replied patient_confirmed].freeze

  def self.call(flow)
    new(flow.now).call
  end

  def initialize(now)
    @now = now
    @rows = {}
    @clinics = Clinic.includes(:setting, :reporting_zone).index_by(&:id)
  end

  def call
    outreach_by_revision = message_outreach_by_revision

    Appointment.find_each do |appointment|
      revision = revision_key(record: appointment, appointment_id: appointment.id)
      outreach = outreach_by_revision.delete(revision)
      next unless reportable?(
        clinic_id: appointment.clinic_id,
        start_at: appointment.start_at,
        status: appointment.status
      )

      row = row_for(clinic_id: appointment.clinic_id, start_at: appointment.start_at)
      row["total"] += 1
      row[appointment.outcome] += 1
      count_outreach(row, outreach) if outreach
    end

    # Moved or removed visits keep their message history in the original clinic and month.
    outreach_by_revision.each do |(_appointment_id, _patient_id, clinic_id, start_at), outreach|
      next unless reportable?(clinic_id: clinic_id, start_at: start_at)

      row = row_for(clinic_id: clinic_id, start_at: start_at)
      count_outreach(row, outreach)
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
      rows: rows.map { |row| row.merge("messages_sent" => row.fetch("message_ids").size) },
      clinics: clinics,
      month: @now.utc.to_date.beginning_of_month
    ).as_json
  end

  private

  def message_outreach_by_revision
    outreach_by_revision = {}
    sent_items = MessageItem.where(message_id: Message.sent.select(:id))
      .includes(:visit, message: :events)

    sent_items.find_each do |item|
      revision = revision_key(record: item.visit, appointment_id: item.visit.appointment_id)
      outreach = outreach_by_revision[revision] ||= { message_ids: Set.new, replied: false, confirmed: false }
      outreach.fetch(:message_ids).add(item.message_id)
      item.message.events.each do |event|
        next unless event.visit_id == item.visit_id && event.actor == "Patient"

        outreach[:replied] = true if %w[confirmation reply].include?(event.kind)
        outreach[:confirmed] = true if event.kind == "confirmation"
      end
    end
    outreach_by_revision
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
      "message_ids" => Set.new
    )
  end

  def count_outreach(row, outreach)
    row.fetch("message_ids").merge(outreach.fetch(:message_ids))
    row["messaged"] += 1
    row["replied"] += 1 if outreach.fetch(:replied)
    row["patient_confirmed"] += 1 if outreach.fetch(:confirmed)
  end
end
