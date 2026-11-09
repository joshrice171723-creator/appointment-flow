class DeskController < ApplicationController
  def appointments
    with_database_transaction do |flow|
      staff, clinic = staff_scope
      zone = Time.find_zone(clinic.setting.timezone) || "UTC"
      today = flow.now.in_time_zone(zone).to_date
      date = calendar_date(today) if params.key?(:date)
      week = date&.beginning_of_week
      visits = AppointmentsQuery.new(flow, clinic, date: date).call
      { staff: staff.attributes, clinic: ClinicSerializer.as_json(clinic), visits: visits, today: today, date: date, week: week,
        sync_status: flow.sync_status }
    end
  end

  def board
    with_database_transaction do |flow|
      staff, clinic = staff_scope
      cases = BoardQuery.call(flow, clinic.id)
      { staff: staff.attributes, clinic: ClinicSerializer.as_json(clinic), cases: cases, now: flow.now,
        sync_status: flow.sync_status }
    end
  end

  def case_detail
    with_database_transaction do |flow|
      entry, staff, clinic = scoped_case
      CaseDetailQuery.call(flow, entry, staff, clinic)
    end
  end

  def work
    final_action = %w[confirmed rescheduled canceled].include?(params[:outcome])
    with_database_transaction(refresh_source: final_action && session[:staff].present? ? :required : false) do |flow|
      entry, staff, clinic = scoped_case
      flow.reconcile_appointments(clinic.id)
      result = RecordFollowUp.call(
        now: flow.now, follow_up: entry,
        staff_id: staff.id, staff_name: staff.name,
        version: params[:version], outcome: params[:outcome],
        issue_id: params[:issue], note: params[:note]
      )
      render json: result, status: :conflict if result[:error]
      result
    end
  end

  private

  def calendar_date(today)
    return today if params[:date] == "today"
    Date.iso8601(params[:date].to_s)
  rescue ArgumentError
    raise ReminderFlow::Conflict, "Choose a valid appointment date."
  end

  def staff_scope(clinic_id: nil)
    staff = StaffMember.find_by(id: session[:staff])
    clinic_id = (clinic_id || params[:clinic].presence || staff&.clinic_id).to_i
    clinic = Clinic.messaging_enabled.find_by(id: clinic_id)
    require_access(staff && clinic && staff.clinic_id == clinic.id)
    [staff, clinic]
  end

  def scoped_case
    record = FollowUpCase.includes(:owner).find_by(id: params[:id].to_i)
    require_access(record)
    [record, *staff_scope(clinic_id: record.clinic_id)]
  end
end
