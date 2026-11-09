class PatientsController < ApplicationController
  REPLY_REQUEST_KEY_BYTES = 16

  def patient_inbox
    with_database_transaction do |flow|
      require_access(session[:patient])
      clinics = Clinic.messaging_enabled.map { |clinic| clinic.slice("id", "name") }
      clinic_id = params[:clinic].presence&.to_i
      patient_id = params[:patient].presence&.to_i
      require_access(clinics.any? { |clinic| clinic["id"] == clinic_id }) if clinic_id
      patients = ContactPermission.where(clinic_id: clinic_id).includes(:patient).order(:patient_id).map do |permission|
        { "clinic_id" => permission.clinic_id, "id" => permission.patient_id, "name" => permission.patient.display_name }
      end
      require_access(patients.any? { |patient| patient["id"] == patient_id }) if patient_id
      messages = Message.sent.conversation(clinic_id, patient_id).includes(:events).order(id: :desc)
      PatientInboxSerializer.new(messages).as_json.merge(clinics: clinics, patients: patients, key: SecureRandom.hex(REPLY_REQUEST_KEY_BYTES))
    end
  end

  def reply
    with_database_transaction(refresh_source: session[:patient] == true) do |flow|
      require_access(session[:patient])
      message = Message.sent.find_by(token: params[:token])
      require_access(message)
      flow.lock(message.clinic_id)
      target_id = message.items.order(:visit_id).pick(:visit_id)
      require_access(target_id)
      visit = flow.load_visits(message.clinic_id, current: false, ids: [target_id]).first
      require_access(visit&.patient)
      { message: ReceiveReply.new(now: flow.now).reply(
        visit: visit, text: params[:body].to_s.strip, receipt: message, request_key: params[:key].to_s
      ) }
    end
  end
end
