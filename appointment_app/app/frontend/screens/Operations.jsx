import React, { useState } from 'react';
import { usePage } from '../usePage';
import { Frame } from '../ui';
import { monthName, percentage } from '../format';

const contactHoldLabels = {
  missing_age: 'Missing birthdate',
  conflicting_details: 'Conflicting PMS and local details',
  missing_phone: 'Missing phone with no usable email',
  invalid_phone: 'Invalid phone with no usable email',
  authorized_adult: 'Missing authorization for an adult contact',
  language: 'Language needs review',
  permission: 'No permitted reminder channel',
  opt_out: 'SMS opt-out with no permitted email',
  appointment_time: 'Appointment time needs review',
  patient_mapping: 'Patient mapping needs review',
  no_contact: 'No usable contact details',
  other: 'Other contact hold',
};

const followUpGroups = [
  ['Contact records and recipients', [
    ['missing_birthdate', 'Visits with no birthdate on file'],
    ['missing_phone', 'Visits with no phone number on file'],
    ['invalid_phone', 'Visits with an invalid phone number on file'],
    ['guardian_visits', 'Visits with a reminder sent to an authorized adult'],
  ]],
  ['Patient replies', [
    ['decline_replies', 'NO replies sent to front desk'],
    ['affirmative_review', 'YES-like replies sent to front desk'],
    ['yes_call_replies', 'YES replies asking for a call'],
    ['yes_call_with_follow_up', 'YES replies asking for a call that created front-desk work'],
  ]],
  ['Front-desk issues', [
    ['total', 'Issues recorded'],
    ['resolved', 'Issues resolved'],
    ['open', 'Issues still open'],
    ['contact', 'Contact or permission holds'],
    ['no_response', 'No reply before appointment'],
    ['delivery', 'Delivery failures'],
    ['patient', 'Patient replies needing review'],
    ['ambiguous_reply', 'Replies needing an appointment match'],
    ['other', 'Other issues'],
  ]],
];

export default function Operations() {
  const page = usePage('/operations', { autoRefresh: true });
  const [selectedMonth, setSelectedMonth] = useState('');
  const rows = page.data?.rows || [];
  const months = [...new Set(rows.map((row) => row.outcome_month))];
  const month = months.includes(selectedMonth)
    ? selectedMonth
    : months.find((value) => value === page.data?.activity_month) || months[0] || '';
  const periods = [...months].reverse();
  const clinics = page.data?.clinics || [];
  const monthRows = rows.filter((row) => row.outcome_month === month);
  const contactHolds = monthRows.flatMap((row) =>
    Object.entries(row.contact_holds || {}).map(([reason, counts]) => ({ clinic: row.clinic, reason, counts })),
  );
  const total = (field) => monthRows.reduce((sum, row) => sum + row[field], 0);
  const completed = total('completed');
  const appointments = total('total');
  return (
    <Frame
      title="Appointment outcomes"
      eyebrow={page.data?.workspace}
      page={page}
      area="ops"
      headingAction={
        months.length > 0 && (
          <div className="period-picker">
            <label htmlFor="month">Outcome month</label>
            <select
              id="month"
              value={month}
              onChange={(event) => setSelectedMonth(event.target.value)}
            >
              {months.map((value) => (
                <option key={value} value={value}>
                  {monthName(value)}
                  {value === page.data?.activity_month ? ' so far' : ''}
                </option>
              ))}
            </select>
          </div>
        )
      }
    >
      <div className="metrics">
        <div className="metric">
          <span>Completed visits</span>
          <strong>{percentage(completed, appointments)}</strong>
          <small>
            {completed} completed / {appointments} recorded visits
          </small>
        </div>
        {[
          ['rescheduled', 'Rescheduled'],
          ['canceled', 'Canceled'],
          ['unknown', 'Unknown result'],
        ].map(([status, label]) => (
          <div className="metric" key={status}>
            <span>{label}</span>
            <strong>{total(status)}</strong>
          </div>
        ))}
      </div>
      <section className="panel">
        <div className="section-heading">
          <div>
            <h2>Clinic comparison</h2>
          </div>
          <details className="explanation">
            <summary>How rates are calculated</summary>
            <p>
              Completed ÷ all recorded visits in this report. In the practice management system,
              complete means completed, broken means rescheduled, and unscheduled
              means canceled. Past visits still scheduled have an unknown result.
              Future scheduled visits are excluded. Each month shows reminders sent
              for its visits, matched replies per visit reached, and visits patients
              confirmed with YES or an equivalent reply. These
              statuses do not identify no-shows or arrival times.
            </p>
          </details>
        </div>
        {!month ? (
          <p>No appointment outcomes have been recorded.</p>
        ) : (
          <div
            className="table-wrap"
            role="region"
            aria-label="Clinic outcome comparison"
            tabIndex={0}
          >
            <table>
              <thead>
                <tr>
                  <th>Clinic</th>
                  {periods.map((period) => (
                    <th key={period}>
                      {monthName(period, true)}
                      {period === page.data?.activity_month ? ' so far' : ''}
                    </th>
                  ))}
                  <th>{monthName(month, true)} counts</th>
                  <th>Other results</th>
                </tr>
              </thead>
              <tbody>
                {clinics.map((clinic) => {
                  const clinicRows = rows.filter(
                    (row) => row.clinic_id === clinic.id,
                  );
                  const selectedPeriod = clinicRows.find(
                    (row) => row.outcome_month === month,
                  );
                  return (
                    <tr key={clinic.id}>
                      <td>
                        <strong>{clinic.name}</strong>
                        <small>
                          {clinic.messaging_available
                            ? 'Reminders clinic'
                            : 'Comparison clinic'}
                        </small>
                      </td>
                      {periods.map((period) => {
                        const row = clinicRows.find(
                          (item) => item.outcome_month === period,
                        );
                        return (
                          <td key={period}>
                            {row ? (
                              <>
                                <strong>
                                  {percentage(row.completed, row.total)} completed
                                </strong>
                                <small>
                                  {row.completed}/{row.total} completed
                                </small>
                                <small>
                                  {row.messaged
                                    ? `${row.replied}/${row.messaged} matched replies (${percentage(row.replied, row.messaged)})`
                                    : 'No reminders sent'}
                                </small>
                                {row.messaged > 0 && (
                                  <>
                                    <small>{row.messages_sent} messages sent</small>
                                    <small>{row.patient_confirmed} visits confirmed by YES</small>
                                  </>
                                )}
                              </>
                            ) : (
                              '—'
                            )}
                          </td>
                        );
                      })}
                      <td>
                        {selectedPeriod ? (
                          <>
                            {selectedPeriod.completed} / {selectedPeriod.total}
                            <small>completed / recorded visits</small>
                          </>
                        ) : (
                          '—'
                        )}
                      </td>
                      <td>
                        {selectedPeriod ? (
                          <>
                            {selectedPeriod.canceled} canceled
                            <br />
                            {selectedPeriod.rescheduled} rescheduled
                            <br />
                            {selectedPeriod.unknown} unknown
                          </>
                        ) : (
                          '—'
                        )}
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        )}
      </section>
      {contactHolds.length > 0 && (
        <section className="panel">
          <h2>Contact holds · {monthName(month)}</h2>
          <p>A recorded appointment outcome can close a hold for that visit. Patient details in the practice management system stay read-only.</p>
          <div className="table-wrap" role="region" aria-label="Contact holds by reason" tabIndex={0}>
            <table>
              <thead>
                <tr>
                  <th scope="col">Clinic</th>
                  <th scope="col">Reason</th>
                  <th scope="col">Still open</th>
                  <th scope="col">Appointment outcome recorded</th>
                  <th scope="col">Resolved another way</th>
                </tr>
              </thead>
              <tbody>
                {contactHolds.map(({ clinic, reason, counts }) => (
                  <tr key={clinic + reason}>
                    <td>{clinic}</td>
                    <th scope="row">{contactHoldLabels[reason] || contactHoldLabels.other}</th>
                    <td>{counts.open}</td>
                    <td>{counts.appointment_outcome}</td>
                    <td>{counts.otherwise_resolved}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </section>
      )}
      {month && (
        <section className="panel">
          <h2>Contact and follow-up · {monthName(month)}</h2>
          <p>Counts use the appointment month and include upcoming visits. The contact record counts reflect what is on file now. A visit can have more than one issue.</p>
          <div className="table-wrap" role="region" aria-label="Contact and follow-up counts" tabIndex={0}>
            <table>
              <thead>
                <tr>
                  <th scope="col">Measure</th>
                  {clinics.map((clinic) => <th key={clinic.id} scope="col">{clinic.name}</th>)}
                </tr>
              </thead>
              {followUpGroups.map(([group, measures]) => (
                <tbody key={group}>
                  <tr><th scope="rowgroup" colSpan={clinics.length + 1}>{group}</th></tr>
                  {measures.map(([key, label]) => (
                    <tr key={key}>
                      <th scope="row">{label}</th>
                      {clinics.map((clinic) => (
                        <td key={clinic.id}>
                          {monthRows.find((row) => row.clinic_id === clinic.id)?.follow_up?.[key] ?? '—'}
                        </td>
                      ))}
                    </tr>
                  ))}
                </tbody>
              ))}
            </table>
          </div>
        </section>
      )}
    </Frame>
  );
}
