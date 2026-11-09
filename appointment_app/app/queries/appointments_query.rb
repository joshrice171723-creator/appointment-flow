class AppointmentsQuery
  def initialize(flow, clinic, date: nil)
    @flow = flow
    @clinic_id = clinic.id
    @date = date
  end

  def call
    visits = @flow.load_visits(@clinic_id)
    @issues = FollowUpIssue.open.for_clinic(@clinic_id).order(:id).group_by(&:visit_id)
    @pending_changes = @flow.pending_pms_changes(@clinic_id)
    return calendar_visits(visits) if @date

    visits.filter_map do |visit|
      next if visit.starts_at_utc && visit.starts_at_utc <= @flow.now

      AppointmentSerializer.new(visit: visit, hold: hold_reason(visit), issues: visible_issues(visit)).as_json
    end
  end

  private

  def hold_reason(visit)
    return "Awaiting PMS update. Reminders paused for this time." if @pending_changes.include?(visit.id)
    return if visit.starts_at_utc && visit.starts_at_utc <= @flow.now

    @flow.contact_policy.hold(visit) || ("No automated contact permission." unless visit.sms_permitted? || visit.email_permitted?)
  end

  def visible_issues(visit)
    @issues.fetch(visit.id, []) if visit.patient
  end

  def calendar_visits(current_visits)
    week = @date.beginning_of_week
    active = current_visits.index_by(&:appointment_id)
    appointments = Appointment.for_clinic(@clinic_id).within_window(week, week + 7)
      .chronological.includes(:patient, visits: [:events, :appointment, :patient])

    appointments.map do |appointment|
      matching = appointment.visits.select do |visit|
        visit.matches_appointment?(appointment) && (appointment.status != "scheduled" || visit.current)
      end
      history = matching.max_by { |visit| [visit.current ? 1 : 0, visit.id] }
      reply = history&.latest_patient_reply
      current = active[appointment.id]
      current = nil unless current&.matches_appointment?(appointment)
      AppointmentSerializer.new(
        appointment: appointment, visit: current || history, patient_reply: reply,
        hold: current && hold_reason(current), issues: current ? visible_issues(current) : []
      ).as_json
    end
  end
end
