class CaseDetailQuery
  def self.call(entry, staff, clinic, now: Time.current)
    case_fields = entry.attributes.merge("owner" => entry.owner&.name)
    if entry.state == "resolved"
      case_fields["resolution"] = FollowUpResolutionsQuery.call(clinic.id, case_id: entry.id)[entry.id]
    end
    patient = ContactProfilesQuery.call(clinic.id, patient_id: entry.patient_id).first
    if patient
      permission = patient.contact_permission_for(clinic.id)
      contact = ContactPolicy.new(now).recipient(
        patient: patient, permission: permission, timezone: clinic.setting.timezone
      )
      phone_on_file = contact ? contact.phone_on_file : patient.wireless_phone
      contact_fields = contact&.to_h&.slice(:phone, :email, :language)
      contact_fields[:name] = contact.name if contact&.name
      person = {
        "id" => patient.id,
        "name" => patient.display_name,
        "authorized_guardian_id" => (patient.guarantor_id if permission&.authorized_guarantor_id == patient.guarantor_id),
        "contact" => contact_fields,
        "phone_on_file" => phone_on_file.presence
      }
    end

    issues = FollowUpIssue.where(case_id: entry.id).includes(visit: :appointment)
      .order(Arel.sql("resolved_at NULLS FIRST"), :id)
      .map { |issue| FollowUpIssueSerializer.new(issue, visible: person.present?).as_json }
    history = person ? ActivityHistoryQuery.call(entry, clinic) : []
    visits = if person
      patient_visits = Visit.current.for_clinic(clinic.id).for_patient(entry.patient_id)
        .chronological.with_context.includes(:events).to_a
      open_issues = FollowUpIssue.open.where(visit_id: patient_visits.map(&:id)).order(:id).group_by(&:visit_id)
      patient_visits.map do |visit|
        AppointmentSerializer.new(
          visit: visit, hold: nil, issues: open_issues.fetch(visit.id, []),
          patient_reply: visit.latest_patient_reply
        ).as_json
      end
    else
      []
    end
    {
      case: case_fields, staff: staff.attributes, clinic: ClinicSerializer.as_json(clinic), person: person,
      history: history, visits: visits, sync_status: SourceSync.status, issues: issues
    }
  end
end
