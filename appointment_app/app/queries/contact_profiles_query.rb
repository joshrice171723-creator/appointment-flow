class ContactProfilesQuery
  def self.call(clinic_id, patient_id: nil)
    booked = Appointment.for_clinic(clinic_id).select(:patient_id)
    tracked = Visit.for_clinic(clinic_id).select(:patient_id)
    patients = Patient.where(id: booked).or(Patient.where(id: tracked))
    patients = patients.where(id: patient_id) if patient_id
    patients.includes(contact_permissions: :authorized_guarantor).to_a
  end
end
