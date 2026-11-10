import React from 'react';
import { usePage } from '../../shared/usePage';
import { Frame, IssuePill, ResolutionSummary, FollowUpForm } from '../../shared/ui';
import { path, states, outcomes } from '../../shared/constants';
import { formatInstant, formatWallTime, confirmationLabel } from '../../shared/format';

function sourceStatusLabel(issue) {
  if (issue.pms_status) return 'PMS status: ' + issue.pms_status;
  return issue.current ? 'Current' : 'Changed in PMS';
}

export default function Case() {
  const page = usePage(path, { autoRefresh: true });
  const {
    case: followUp,
    person,
    clinic,
    staff,
    issues = [],
    visits = [],
    history = [],
  } = page.data || {};
  const openIssues = issues.filter((issue) => !issue.resolved_at);
  const isActive = followUp && followUp.state !== 'resolved';
  const isAssignedToCurrentStaff = followUp?.owner_id === staff?.id;

  function claimWork() {
    page.submit(path, { outcome: 'claim', version: followUp.version });
  }

  return (
    <Frame
      title={person ? person.name : 'Follow-up details'}
      eyebrow={clinic?.name}
      subtitle={
        followUp &&
        (person ? 'Patient follow-up' : 'Patient details are restricted') +
          ' · ' +
          states[followUp.state]
      }
      page={page}
      clinic={clinic}
      headingAction={
        followUp && (
          <div className="owner-panel">
            {isActive ? (
              <>
                <span className="hint">Responsible team member</span>
                <strong>{followUp.owner || 'Unassigned'}</strong>
              </>
            ) : (
              <ResolutionSummary
                resolution={followUp.resolution}
                timezone={clinic.timezone}
              />
            )}
            <small>{staff.name} is signed in</small>
            {isActive && !followUp.owner_id && (
              <button
                className="primary"
                disabled={page.busy}
                onClick={claimWork}
              >
                Claim work
              </button>
            )}
          </div>
        )
      }
    >
      {followUp && (
        <>
          <a className="back" href={'/front-desk?clinic=' + clinic.id}>
            ← Patient flow / {clinic.name}
          </a>
          <div className="case-grid">
            <div>
              <section className="panel">
                <div className="section-heading">
                  <h2>{isActive ? 'Follow-up items' : 'Follow-up history'}</h2>
                </div>
                {issues.map((issue) => (
                  <div
                    className={'issue' + (issue.resolved_at ? ' complete' : '')}
                    key={issue.id}
                  >
                    <span
                      className={
                        'dot ' + (issue.resolved_at ? 'green' : 'amber')
                      }
                    />
                    <div>
                      {!issue.resolved_at && <IssuePill code={issue.code} appointmentAt={issue.start_at_utc} />}
                      <strong>{issue.reason}</strong>
                      <p>
                        {formatWallTime(issue.start_at)} · Appointment #
                        {issue.appointment_id} ·{' '}
                        {sourceStatusLabel(issue)}
                        {' · ' + (issue.provider_name || 'Provider not recorded')}
                        {issue.outcome && ' · ' + outcomes[issue.outcome]}
                        {issue.resolved_at && ' · Resolved'}
                      </p>
                    </div>
                  </div>
                ))}
              </section>
              {person && (
                <section className="panel">
                  <h2>Appointments at {clinic.name}</h2>
                  {visits.map((visit) => (
                    <div className="visit-row" key={visit.appointment_id}>
                      <div>
                        <strong>{formatWallTime(visit.start_at)}</strong>
                        <small>{visit.provider_name || 'Provider not recorded'}</small>
                        <small>
                          {clinic.timezone} · {confirmationLabel(visit, 'Confirmation needed')}
                        </small>
                      </div>
                    </div>
                  ))}
                  {!visits.length && (
                    <p>No current appointments at this clinic.</p>
                  )}
                </section>
              )}
              <section className="panel">
                <h2>Activity log</h2>
                <p className="hint">Messages, replies, and staff actions.</p>
                <ol className="timeline">
                  {history.map((event) => (
                    <li key={`${event.entry_type}-${event.id}`}>
                      <span className="timeline-dot" />
                      <div className="timeline-top">
                        <strong>
                          {event.actor} ·{' '}
                          {event.kind === 'attempted'
                            ? 'contact attempt'
                            : event.kind.replaceAll('_', ' ')}
                        </strong>
                        <time dateTime={event.created_at}>
                          {formatInstant(
                            event.created_at,
                            clinic.timezone,
                          )}
                        </time>
                      </div>
                      {event.entry_type === 'receipt' && event.purposes && (
                        <small className="hint">
                          {event.purposes}
                        </small>
                      )}
                      <p>{event.body}</p>
                    </li>
                  ))}
                  {!history.length && <li>No activity available.</li>}
                </ol>
              </section>
            </div>
            <aside>
              {person && (
                <section className="panel contact">
                  <h2>Contact</h2>
                  {person.id && <p><a href={'/patient-details/' + person.id}>Verify patient details</a></p>}
                  {person.authorized_guardian_id && (
                    <p><a href={'/patient-details/' + person.authorized_guardian_id}>Verify authorized adult details</a></p>
                  )}
                  <dl>
                    {person.contact?.name && (
                      <>
                        <dt>Authorized adult</dt>
                        <dd>{person.contact.name}</dd>
                      </>
                    )}
                    <dt>Phone on file</dt>
                    <dd className="break">
                      {person.phone_on_file || 'No phone on file'}
                      {person.phone_on_file &&
                        person.contact &&
                        !person.contact.phone && (
                          <small>Unavailable for SMS</small>
                        )}
                    </dd>
                    {person.contact && (
                      <>
                        <dt>Email</dt>
                        <dd className="break">
                          {person.contact.email || 'No valid email'}
                        </dd>
                        <dt>Language</dt>
                        <dd>
                          {person.contact.language || 'English assumed'}
                        </dd>
                      </>
                    )}
                  </dl>
                  {!person.contact && (
                    <p className="notice">
                      Verify the authorized contact before reaching out.
                    </p>
                  )}
                </section>
              )}
              {isActive && !isAssignedToCurrentStaff && (
                <section className="panel">
                  <h2>
                    {followUp.owner
                      ? 'Assigned follow-up'
                      : 'Unassigned follow-up'}
                  </h2>
                  <p>
                    {followUp.owner
                      ? 'Another teammate owns this work. Review their history before making a duplicate call.'
                      : 'Claim this follow-up to record a contact attempt or outcome.'}
                  </p>
                </section>
              )}
              {isActive && isAssignedToCurrentStaff && openIssues.length > 0 && (
                <section className="panel action-panel">
                  <h2>Record follow-up</h2>
                  <p>Record a contact attempt or appointment outcome here. The practice management system is read-only.</p>
                  <FollowUpForm
                    issues={openIssues}
                    page={page}
                    version={followUp.version}
                  />
                </section>
              )}
            </aside>
          </div>
        </>
      )}
    </Frame>
  );
}
