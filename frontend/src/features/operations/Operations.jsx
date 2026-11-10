import React, { useEffect, useState } from 'react';
import ClinicComparison from './ClinicComparison';
import { usePage } from '../../shared/usePage';
import { Frame } from '../../shared/ui';
import { monthName, percentage } from '../../shared/format';

const outcomeLabels = [
  ['completed', 'Completed visits'],
  ['rescheduled', 'Rescheduled'],
  ['canceled', 'Canceled'],
  ['unknown', 'Unknown result'],
];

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
  ['PMS fields on file and reminder recipients', [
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
    ['total', 'Issue records'],
    ['resolved', 'Currently resolved'],
    ['open', 'Currently open'],
    ['contact', 'Contact or permission holds'],
    ['no_response', 'No reply before appointment'],
    ['delivery', 'Delivery failures'],
    ['patient', 'Patient replies needing review'],
    ['ambiguous_reply', 'Replies needing an appointment match'],
    ['other', 'Other issues'],
  ]],
];

export default function Operations() {
  const [selectedMonth, setSelectedMonth] = useState('');
  const page = usePage('/operations?month=' + (selectedMonth || 'current'), { autoRefresh: true });
  const report = page.data || page.lastLoadedData;
  const rows = report?.rows || [];
  const months = [...new Set(rows.map((row) => row.outcome_month))];
  const activityMonth = report?.activity_month;
  const month = selectedMonth || (months.includes(activityMonth) ? activityMonth : months[0] || '');
  const periods = [...months].sort((first, second) => second.localeCompare(first));
  const clinics = report?.clinics || [];
  const detailReady = Boolean(page.data) && (selectedMonth || month === activityMonth);
  const fallbackMonth = !selectedMonth && page.data && month !== activityMonth ? month : '';

  useEffect(() => {
    if (fallbackMonth) setSelectedMonth(fallbackMonth);
  }, [fallbackMonth]);
  const monthRows = rows.filter((row) => row.outcome_month === month);
  const contactHolds = monthRows.flatMap((row) =>
    Object.entries(row.contact_holds || {}).map(([reason, counts]) => ({ clinic: row.clinic, reason, counts })),
  );
  const recordedVisits = monthRows.reduce((sum, row) => sum + row.total, 0);
  const outcomes = outcomeLabels.map(([status, label]) => ({
    status, label, count: monthRows.reduce((sum, row) => sum + row[status], 0),
  }));
  return (
    <Frame
      title="Appointment outcomes"
      eyebrow={report?.workspace}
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
                  {value === activityMonth ? ' so far' : ''}
                </option>
              ))}
            </select>
          </div>
        )
      }
    >
      {month && (
        <section className="outcomes-overview" aria-labelledby="outcomes-period">
          <div className="outcomes-overview-heading">
            <h2 id="outcomes-period">{monthName(month)}{month === activityMonth ? ' so far' : ''}</h2>
            <p>{recordedVisits.toLocaleString()} recorded visits</p>
          </div>
          {recordedVisits > 0 && (
            <div className="outcome-distribution" aria-hidden="true">
              {outcomes.map(({ status, count }) => count > 0 && (
                <span key={status} data-outcome={status} style={{ flexGrow: count }} />
              ))}
            </div>
          )}
          <dl className="outcome-totals">
            {outcomes.map(({ status, label, count }) => (
              <div key={status}>
                <dt><span className="outcome-key" data-outcome={status} aria-hidden="true" />{label}</dt>
                <dd>{count.toLocaleString()} <small>{recordedVisits > 0 && percentage(count, recordedVisits)}</small></dd>
              </div>
            ))}
          </dl>
        </section>
      )}
      <ClinicComparison clinics={clinics} rows={rows} periods={periods} month={month} activityMonth={activityMonth} />
      {month && !detailReady && page.loading && <p role="status">Loading month details…</p>}
      {detailReady && contactHolds.length > 0 && (
        <details className="panel operations-detail">
          <summary>Contact holds</summary>
          <p>Each hold appears in its current state. A verification conflict stays open until it clears or the appointment leaves outreach.</p>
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
        </details>
      )}
      {month && (
        <details className="panel operations-detail">
          <summary>Contact and follow-up</summary>
          {detailReady && (
            <>
              <p>Issue counts use each record’s latest state and its appointment month. Reopening changes the state of the existing record.</p>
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
            </>
          )}
        </details>
      )}
    </Frame>
  );
}
