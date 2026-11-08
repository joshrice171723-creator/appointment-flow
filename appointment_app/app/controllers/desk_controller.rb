class DeskController < ActionController::Base
  REPLY_REQUEST_KEY_BYTES = 16
  protect_from_forgery with: :exception
  rescue_from ReminderFlow::Conflict do |error|
    render json: { error: error.message }, status: :conflict
  end
  rescue_from ActionController::InvalidAuthenticityToken do
    render json: { error: "Refresh this page and try again." }, status: :unprocessable_entity
  end

  def index
    render html: <<~HTML.html_safe
      <!doctype html><html lang="en"><head><meta charset="utf-8">
      <meta name="viewport" content="width=device-width,initial-scale=1">
      <title>Appointment Flow</title>#{view_context.csrf_meta_tags}
      <link rel="stylesheet" href="/flow.css"></head>
      <body><div id="root"></div><script defer src="/application.js"></script></body></html>
    HTML
  end

  def workspaces
    query do |flow|
      { clinics: flow.clinics, staff: StaffMember.order(:id).map(&:attributes),
        reporting_clinic_count: Clinic.count,
        now: flow.now }
    end
  end

  def enter
    query do |flow|
      case params[:workspace]
      when "desk"
        clinic = flow.clinics.find { |clinic| clinic["id"] == params[:clinic].to_i }
        staff = StaffMember.find_by(id: params[:staff].to_i)&.attributes
        require_access(clinic && staff && clinic["id"] == staff["clinic_id"])
        switch_workspace
        session[:staff] = staff["id"]
        { path: "/front-desk?clinic=#{clinic['id']}" }
      when "apex"
        switch_workspace
        session[:operations] = true
        { path: "/operations" }
      when "patient"
        switch_workspace
        session[:patient] = true
        { path: "/patient" }
      when "demo"
        switch_workspace
        session[:demo] = true
        { path: "/demo" }
      else
        raise ReminderFlow::Conflict, "Choose a workspace."
      end
    end
  end

  def appointments
    query do |flow|
      staff, clinic = staff_scope(flow)
      zone = Time.find_zone(clinic["timezone"]) || "UTC"
      today = flow.now.in_time_zone(zone).to_date
      date = calendar_date(today) if params.key?(:date)
      week = date&.beginning_of_week
      visits = AppointmentsQuery.new(flow, clinic, date: date).call
      { staff: staff, clinic: clinic, visits: visits, today: today, date: date, week: week,
        sync_status: flow.sync_status }
    end
  end

  def board
    query do |flow|
      staff, clinic = staff_scope(flow)
      cases = BoardQuery.call(flow, clinic["id"])
      { staff: staff, clinic: clinic, cases: cases, now: flow.now,
        sync_status: flow.sync_status }
    end
  end

  def case_detail
    query do |flow|
      entry, staff, clinic = scoped_case(flow)
      CaseDetailQuery.call(flow, entry, staff, clinic)
    end
  end

  def work
    final_action = %w[confirmed rescheduled canceled].include?(params[:outcome])
    query(refresh: final_action && session[:staff].present? ? :required : false) do |flow|
      entry, staff, clinic = scoped_case(flow)
      flow.reconcile_appointments(clinic.fetch("id"))
      result = RecordFollowUp.call(
        now: flow.now, follow_up: entry,
        staff_id: staff.fetch("id"), staff_name: staff.fetch("name"),
        version: params[:version], outcome: params[:outcome],
        issue_id: params[:issue], note: params[:note]
      )
      render json: result, status: :conflict if result[:error]
      result
    end
  end

  def patient_inbox
    query do |flow|
      require_access(session[:patient])
      clinics = flow.clinics.map { |clinic| clinic.slice("id", "name") }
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
    query(refresh: session[:patient] == true) do |flow|
      require_access(session[:patient])
      message = Message.sent.find_by(token: params[:token])
      require_access(message)
      flow.lock(message.clinic_id)
      target_id = message.items.order(:visit_id).pick(:visit_id)
      require_access(target_id)
      visit = flow.load_visits(message.clinic_id, current: false, ids: [target_id]).first
      require_access(visit&.patient)
      { message: flow.reply(
        visit: visit, text: params[:body].to_s.strip, receipt: message, request_key: params[:key].to_s
      ) }
    end
  end

  def operations
    query do |flow|
      require_access(session[:operations] == true)
      OperationsQuery.call(flow)
    end
  end

  def demo
    query do |flow|
      require_access(session[:demo])
      DemoState.find(1).attributes.slice("seeded_at")
    end
  end

  def demo_action
    query do |flow|
      require_access(session[:demo])
      raise ReminderFlow::Conflict, "Choose Reset demo to restore examples." unless params[:action_name] == "reset"

      dataset = DemoState.find_by(id: 1)&.dataset
      raise ReminderFlow::Conflict, "Reset is only available for the synthetic demo." unless dataset == "apex-flow"

      flow.restore_demo
      { message: "Synthetic walkthrough restored." }
    end
  end

  private

  def calendar_date(today)
    return today if params[:date] == "today"
    Date.iso8601(params[:date].to_s)
  rescue ArgumentError
    raise ReminderFlow::Conflict, "Choose a valid appointment date."
  end

  def query(refresh: false)
    result = Database.open do |db|
      flow = ReminderFlow.new(db)
      if refresh
        begin
          db.transaction do
            refresh == :required ? flow.import_snapshot : flow.refresh_snapshot_if_stale
          end
        rescue ReminderFlow::Conflict => error
          if refresh == :required
            raise ReminderFlow::Conflict, "Appointment data could not be refreshed. You can still claim work or record a contact attempt."
          end
          Rails.logger.warn(error.message)
        end
      end
      db.transaction { yield flow }
    end
    render json: result unless performed?
  end

  def require_access(value)
    raise ReminderFlow::Conflict, "Open the appropriate workspace first." unless value
  end

  def staff_scope(flow, clinic = nil)
    staff = StaffMember.find_by(id: session[:staff])&.attributes
    clinic_id = (clinic || params[:clinic].presence || staff&.fetch("clinic_id")).to_i
    clinic = flow.clinics.find { |item| item["id"] == clinic_id }
    require_access(staff && clinic && staff["clinic_id"] == clinic["id"])
    [staff, clinic]
  end

  def scoped_case(flow)
    record = FollowUpCase.includes(:owner).find_by(id: params[:id].to_i)
    require_access(record)
    [record, *staff_scope(flow, record.clinic_id)]
  end

  def switch_workspace
    %i[staff operations patient demo].each { |role| session.delete(role) }
  end
end
