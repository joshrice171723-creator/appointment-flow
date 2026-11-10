class ReconcileAppointments
  def initialize(now:)
    @now = now
    @follow_ups = FollowUpWorkflow.new(now: now)
  end

  # The caller holds the clinic lock until its related writes commit.
  def for_clinic(clinic_id)
    @follow_ups.resolve_finished_follow_ups(clinic_id)
    Appointment.needing_reconciliation(clinic_id, now: @now).each do |appointment|
      reconcile_appointment(appointment, clinic_id: clinic_id)
    end
    nil
  end

  # The caller holds the clinic lock or the exclusive snapshot lock.
  def reconcile_appointment(appointment, clinic_id:)
    Database.lock_appointment(appointment.id)
    previous_visit = Visit.current.find_by(appointment_id: appointment.id)
    revision = appointment.confirmation_revision

    if previous_visit && (previous_visit.revision != revision || appointment.status != "scheduled")
      previous_visit.update!(current: false)
      @follow_ups.close_visit_follow_ups(previous_visit, "The PMS changed or removed this appointment time.")
      previous_visit = nil
    end
    return if previous_visit || appointment.status != "scheduled" || appointment.clinic_id != clinic_id

    Visit.create!(
      appointment_id: appointment.id, patient_id: appointment.patient_id,
      clinic_id: clinic_id, revision: revision, start_at: appointment.start_at
    )
  end
end
