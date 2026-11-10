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

  def for_case(follow_up)
    clinic_id = follow_up.clinic_id
    @follow_ups.resolve_finished_follow_ups(clinic_id, case_id: follow_up.id)
    clinic_visits = Visit.for_clinic(clinic_id)
    affected_visits = clinic_visits.where(id: follow_up.issues.select(:visit_id))
      .or(clinic_visits.current.for_patient(follow_up.patient_id))
    Appointment.needing_reconciliation(clinic_id, now: @now, appointment_ids: affected_visits.select(:appointment_id))
      .each { |appointment| reconcile_appointment(appointment, clinic_id: clinic_id) }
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
