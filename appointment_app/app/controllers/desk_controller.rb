class DeskController < ApplicationController
  def appointments
    staff, clinic = staff_scope
    zone = Time.find_zone(clinic.setting.timezone) || "UTC"
    today = Time.current.in_time_zone(zone).to_date
    date = calendar_date(today) if params.key?(:date)
    visits = AppointmentsQuery.new(clinic, date: date).call
    render json: { staff: staff.attributes, clinic: ClinicSerializer.as_json(clinic), visits: visits,
      today: today, date: date, week: date&.beginning_of_week, sync_status: SourceSync.status }
  end

  def board
    staff, clinic = staff_scope
    render json: { staff: staff.attributes, clinic: ClinicSerializer.as_json(clinic),
      cases: BoardQuery.call(clinic.id), now: Time.current, sync_status: SourceSync.status }
  end

  def case_detail
    entry, staff, clinic = scoped_case
    render json: CaseDetailQuery.call(entry, staff, clinic)
  end

  def work
    entry, staff = scoped_case
    action = RecordFollowUp.new(
      outcome: params[:outcome], version: params[:version], issue_id: params[:issue], note: params[:note]
    )
    refresh_source_for_final_outcome if action.requires_source_refresh?

    result = action.reconcile_and_record(follow_up: entry, staff_id: staff.id)
    render json: result, status: result[:error] ? :conflict : :ok
  end

  private

  def refresh_source_for_final_outcome
    PmsSnapshot.new.refresh
  rescue ReminderFlow::Conflict
    raise ReminderFlow::Conflict, "Appointment data could not be refreshed. You can still claim work or record a contact attempt."
  end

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
