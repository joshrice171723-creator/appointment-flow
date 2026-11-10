import React, { useState } from 'react';
import ClinicComparison from './ClinicComparison';
import { usePage } from '../../shared/usePage';
import { Frame } from '../../shared/ui';
import { monthName, percentage } from '../../shared/format';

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
      <ClinicComparison clinics={clinics} rows={rows} periods={periods} month={month} activityMonth={page.data?.activity_month} />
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
