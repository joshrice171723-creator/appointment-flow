import React, { useState } from 'react';
import { usePage } from '../usePage';
import { Frame } from '../ui';
import { params, outcomes } from '../constants';
import { formatWallTime, moveDate, calendarLabel, confirmationLabel } from '../format';

const appointmentFilters = {
  all: {
    label: 'All appointments',
    help: 'Every appointment on the selected date, including past and canceled visits.',
    matches: () => true,
  },
  confirmed: {
    label: 'Confirmed',
    help: 'Confirmation is recorded and no reply needs review. This does not mean the patient attended.',
    matches: (visit) => !!visit.confirmed_at && !visit.reply,
  },
  unconfirmed: {
    label: 'Unconfirmed',
    help: 'Scheduled visits without confirmation or a recorded NO or reply awaiting review.',
    matches: (visit) => visit.status === 'scheduled'
      && !visit.confirmed_at
      && !visit.reply
      && !visit.patient_reply,
  },
  review: {
    label: 'Replies to review',
    help: 'Replies that still need staff review, including NO and unclear responses.',
    matches: (visit) => !!visit.reply,
  },
};

export default function Appointments() {
  const [date, setDate] = useState(params.get('date') || 'today');
  const query = new URLSearchParams(params);
  query.set('date', date);
  const page = usePage('/appointments?' + query, { autoRefresh: true });
  const {
    clinic,
    visits = [],
    week,
    date: selectedDay,
    today,
  } = page.data || {};
  const requestedDay = date === 'today' ? selectedDay : date;
  const changingDate = requestedDay !== selectedDay;
  const dailyVisits = visits.filter(
    (visit) => visit.start_at.slice(0, 10) === selectedDay,
  );
  const days = week
    ? Array.from({ length: 7 }, (_, offset) => moveDate(week, offset))
    : [];
  const [filter, setFilter] = useState(params.get('status') || 'all');
  const selectedFilter = appointmentFilters[filter] || appointmentFilters.all;
  const matching = changingDate ? [] : dailyVisits.filter(selectedFilter.matches);
  return (
    <Frame
      title="Appointments"
      eyebrow={clinic?.name}
      subtitle="A clear YES can confirm a current visit. A NO needs review. Schedule changes are recorded in the practice management system."
      page={page}
      clinic={clinic}
      headingAction={
        clinic && (
          <a className="button" href={'/front-desk?clinic=' + clinic.id}>
            Open patient flow →
          </a>
        )
      }
    >
      {selectedDay && (
        <section
          className="panel appointment-calendar"
          aria-label="Appointment calendar"
        >
          <div className="calendar-controls">
            <div className="actions">
              <button onClick={() => setDate(moveDate(requestedDay, -7))}>
                ← Previous week
              </button>
              <button onClick={() => setDate(today)}>Today</button>
              <button onClick={() => setDate(moveDate(requestedDay, 7))}>
                Next week →
              </button>
            </div>
            <label htmlFor="appointment-date">Jump to date</label>
            <input
              id="appointment-date"
              type="date"
              value={requestedDay}
              onChange={(event) => {
                if (event.target.value) setDate(event.target.value);
              }}
            />
          </div>
          <div className="calendar-days">
            {days.map((day) => (
              <button
                key={day}
                aria-pressed={day === requestedDay}
                onClick={() => setDate(day)}
              >
                <strong>{calendarLabel(day)}</strong>
                <small>
                  {
                    visits.filter(
                      (visit) => visit.start_at.slice(0, 10) === day,
                    ).length
                  }{' '}
                  visits
                </small>
              </button>
            ))}
          </div>
        </section>
      )}
      <div className="tabs appointment-tabs">
        {Object.entries(appointmentFilters).map(([id, option]) => (
          <button
            key={id}
            title={option.help}
            aria-description={option.help}
            aria-pressed={filter === id}
            onClick={() => setFilter(id)}
          >
            {option.label}{' '}
            {!changingDate && (
              <strong>{dailyVisits.filter(option.matches).length}</strong>
            )}
          </button>
        ))}
      </div>
      <div
        className="panel table-wrap"
        role="region"
        aria-label="Appointments for selected date"
        aria-busy={changingDate && page.loading}
        tabIndex={0}
      >
        <table>
          <thead>
            <tr>
              <th>Patient</th>
              <th title="Appointment times use the clinic's local time zone.">
                Appointment · {clinic?.timezone}
              </th>
              <th title="What the patient replied or staff confirmed. A NO requires follow-up; it does not cancel the PMS booking.">
                Confirmation or reply
              </th>
              <th title="Attendance or scheduling outcome from the PMS. A reply alone cannot establish whether someone attended.">
                Visit outcome
              </th>
              <th title="Open current follow-up or review the history of a handled reply. Scheduling changes happen in the PMS.">
                Next step
              </th>
            </tr>
          </thead>
          <tbody>
            {matching.map((visit) => {
              const followUp = visit.reply || visit.follow_up;
              const isConfirmed = visit.confirmed_at && !visit.reply;
              return (
                <tr key={visit.appointment_id}>
                  <td>
                    <strong>{visit.name}</strong>
                    <small>Appointment #{visit.appointment_id}</small>
                    {visit.patient_id && <small><a href={'/patient-details/' + visit.patient_id}>Patient details</a></small>}
                  </td>
                  <td>
                    {formatWallTime(visit.start_at)}
                    <small>{visit.provider_name || 'Provider not recorded'}</small>
                  </td>
                  <td>
                    <span className={'pill ' + (isConfirmed ? 'positive' : 'neutral')}>
                      {confirmationLabel(visit, visit.status === 'scheduled' ? 'Unconfirmed' : '—')}
                    </span>
                    {visit.declined_reply && isConfirmed && (
                      <small>Previously replied NO</small>
                    )}
                    {visit.patient_reply && (
                      <small>{visit.patient_reply.body}</small>
                    )}
                    {visit.hold && <small>{visit.hold}</small>}
                  </td>
                  <td>
                    {outcomes[visit.outcome] || '—'}
                    {visit.status && visit.status !== 'scheduled' && (
                      <small>PMS status · {visit.status}</small>
                    )}
                  </td>
                  <td>
                    <div className="table-actions">
                      {followUp && (
                        <a
                          title="Open the reply, affected appointment, and staff follow-up actions."
                          href={'/work/' + followUp.case_id}
                        >
                          {visit.reply
                            ? 'Review patient reply →'
                            : 'Review follow-up →'}
                        </a>
                      )}
                      {!followUp && visit.patient_reply?.case_id && (
                        <a
                          title="See the earlier reply and how its follow-up was handled."
                          href={'/work/' + visit.patient_reply.case_id}
                        >
                          View reply history →
                        </a>
                      )}
                    </div>
                  </td>
                </tr>
              );
            })}
            {changingDate ? (
              <tr>
                <td colSpan="5" role="status">
                  {page.error
                    ? 'Appointments for this date are unavailable.'
                    : 'Loading appointments…'}
                </td>
              </tr>
            ) : (
              !matching.length && (
                <tr>
                  <td colSpan="5">
                    {filter === 'review'
                      ? 'No replies to review for this date.'
                      : 'No matching appointments for this date.'}
                  </td>
                </tr>
              )
            )}
          </tbody>
        </table>
      </div>
    </Frame>
  );
}
