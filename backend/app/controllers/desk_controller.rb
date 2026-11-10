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

  def patient_details
    _, clinic = staff_scope
    patient = scoped_patient(clinic.id)
    active = patient.active_detail_verifications.includes(:staff).index_by(&:field)
    details = PatientDetailVerification::FIELDS.map do |field, label|
      verification = active[field]
      {
        field: field, label: label, pms_value: patient.read_attribute(field),
        verified_value: verification&.verified_value, verified_at: verification&.verified_at,
        verified_by: verification&.staff&.name, conflict: verification&.conflicted_at.present?,
        matches_pms: verification&.aligned_at.present? && !verification.conflicted_at,
        token: PatientDetailVerification.review_token(patient, field, verification)
      }
    end
    render json: { patient_name: patient.display_name, clinic: ClinicSerializer.as_json(clinic), details: details }
  end

  def verify_patient_detail
    staff, clinic = staff_scope
    scoped_patient(clinic.id)
    fields = params.permit(:field, :verified_value, :token)
    PmsSnapshot.new.refresh

    ApplicationRecord.transaction do
      Database.lock_snapshot
      staff, clinic = staff_scope(clinic_id: clinic.id)
      patient = scoped_patient(clinic.id)
      PatientDetailVerification.record!(patient: patient, staff: staff, field: fields[:field],
        value: fields[:verified_value], token: fields[:token])
    end
    render json: { message: "Patient detail verified in Appointment Flow." }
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

  def scoped_patient(clinic_id)
    patients = ContactProfilesQuery.scope(clinic_id)
    guardians = ContactPermission.where(clinic_id: clinic_id, patient_id: patients.select(:id))
      .joins(:patient).where("desk.people.authorized_guarantor_id = pms.patients.guarantor_id")
      .select(:authorized_guarantor_id)
    patient = patients.or(Patient.where(id: guardians)).find_by(id: params[:id])
    require_access(patient)
    patient
  end
end
