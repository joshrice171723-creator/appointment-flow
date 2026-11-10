import React from 'react';
import { monthName, percentage } from '../../shared/format';

export default function ClinicComparison({ clinics, rows, periods, month, activityMonth }) {
  return (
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
                    {period === activityMonth ? ' so far' : ''}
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
  );
}
