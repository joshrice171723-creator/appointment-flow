import React, { useState } from 'react';
import { path, states } from '../../shared/constants';
import { formatInstant, formatWallTime } from '../../shared/format';
import { Frame, IssuePill, ResolutionSummary } from '../../shared/ui';
import { usePage } from '../../shared/usePage';
import { FollowUpForm } from './FollowUpForm';
import { PatientDetails } from './PatientDetails';
import { HistoryResults, PatientActivity, PatientAppointments } from './PatientHistory';

function FollowUpItem({ item, showAppointment, timezone }) {
  return (
    <div className="issue">
      <div>
        {!item.resolved_at && <IssuePill code={item.code} appointmentAt={item.start_at_utc} />}
        <p><strong>{item.reason}</strong></p>
        {item.appointment_id && (
          showAppointment ? (
            <button type="button" onClick={() => showAppointment(item.appointment_id)}>Appointment #{item.appointment_id}</button>
          ) : <small>Appointment #{item.appointment_id}</small>
        )}
        {item.start_at && <small>{formatWallTime(item.start_at)} · {timezone}</small>}
        {item.resolved_at && (
          <details>
            <summary>Resolved · {formatInstant(item.resolved_at, timezone)}</summary>
            {item.resolution ? (
              <p>{item.resolution.actor} · {formatInstant(item.resolution.created_at, timezone)} · {item.resolution.body}</p>
            ) : <p>Resolution details unavailable in recorded history.</p>}
          </details>
        )}
      </div>
    </div>
  );
}

function FollowUp({ followUp, issues, staff, personId, page, submit, timezone, showAppointment }) {
  const [showHistory, setShowHistory] = useState(false);
  const active = followUp && followUp.state !== 'resolved';
  const assigned = staff?.id && followUp?.owner_id === staff.id;
  const openIssues = issues.filter((item) => !item.resolved_at);
  const target = followUp ? '/work/' + followUp.id : null;

  function saveFollowUp(fields, clearDraft) {
    submit(target, { ...fields, version: followUp.version }, clearDraft);
  }

  return (
    <section className="panel">
      <h2 id="follow-up" tabIndex={-1}>{followUp?.state === 'resolved' ? 'Follow-up history' : 'Follow-up items'}</h2>
      {!followUp && <p>No follow-up recorded.</p>}
      {active && !followUp.owner_id && (
        <button className="primary" disabled={!page.canSubmit} onClick={() => saveFollowUp({ outcome: 'claim' })}>Claim work</button>
      )}
      {active && followUp.owner_id && !assigned && <p>Assigned to {followUp.owner || 'another team member'}.</p>}
      {openIssues.map((item) => <FollowUpItem key={item.id} item={item} showAppointment={showAppointment} timezone={timezone} />)}
      {followUp && (
        <FollowUpForm
          key={followUp.id}
          issues={active && assigned ? openIssues : []}
          canSave={page.canSubmit && active && assigned}
          saving={page.busy}
          feedbackId={page.feedbackId}
          save={saveFollowUp}
        />
      )}
      {followUp && (personId || issues.some((item) => item.resolved_at)) && (
        <details className="patient-workspace-history" onToggle={(event) => setShowHistory(event.currentTarget.open)}>
          <summary>Resolved follow-up records</summary>
          {showHistory && <FollowUpHistory personId={personId} page={page} issues={issues} showAppointment={showAppointment} timezone={timezone} />}
        </details>
      )}
    </section>
  );
}

function FollowUpHistory({ personId, page, issues, showAppointment, timezone }) {
  return (
    <HistoryResults personId={personId} section="follow_up" filter="resolved" refreshKey={page.data} initialRows={issues.filter((item) => item.resolved_at)}>
      {(rows) => rows.length ? rows.map((item) => (
        <FollowUpItem key={item.id} item={item} showAppointment={showAppointment} timezone={timezone} />
      )) : <p>No follow-up records.</p>}
    </HistoryResults>
  );
}

export default function PatientWorkspace() {
  const page = usePage(path, { autoRefresh: true });
  const [selectedAppointment, selectAppointment] = useState(null);
  const [selectedMessage, selectMessage] = useState(null);
  const caseEntry = path.startsWith('/work/');
  const {
    case: followUp, person, clinic, staff, guardian, guardian_review_required: guardianReviewRequired,
    details = [], visits = [], issues = [], history = [], hold, next_appointment: nextAppointment,
  } = page.data || {};
  const personId = person?.id;

  function showAppointment(id) {
    selectAppointment(id);
    const heading = document.getElementById('appointments');
    heading?.focus();
    heading?.scrollIntoView({ block: 'start' });
  }

  function showMessage(id) {
    selectMessage(id);
    const heading = document.getElementById('activity');
    heading?.focus();
    heading?.scrollIntoView({ block: 'start' });
  }

  function showDetails() {
    const field = document.querySelector('.patient-detail-field[data-conflict]');
    if (field) field.open = true;
    const target = field?.querySelector('summary') || document.getElementById('patient-details');
    target?.focus();
    target?.scrollIntoView({ block: 'start' });
  }

  const appointmentLink = personId ? showAppointment : undefined;
  const verification = personId && (
    <PatientDetails person={person} details={details} guardian={guardian} guardianReviewRequired={guardianReviewRequired} timezone={clinic.timezone} page={page} submit={page.submit} />
  );
  const followUpSection = page.data && (
    <FollowUp followUp={followUp} issues={issues} staff={staff} personId={personId} page={page} submit={page.submit} timezone={clinic.timezone} showAppointment={appointmentLink} />
  );

  return (
    <Frame
      title={person?.name || (caseEntry ? 'Follow-up details' : 'Patient details')}
      eyebrow={clinic?.name}
      subtitle={followUp && ((person ? 'Patient follow-up' : 'Patient details are restricted') + ' · ' + states[followUp.state])}
      page={page}
      clinic={clinic}
      headingAction={followUp && (
        <div className="owner-panel">
          {followUp.state === 'resolved' ? <ResolutionSummary resolution={followUp.resolution} timezone={clinic.timezone} /> : (
            <><span className="hint">Responsible team member</span><strong>{followUp.owner || 'Unassigned'}</strong></>
          )}
        </div>
      )}
    >
      {clinic && <a className="back" href={'/front-desk?clinic=' + clinic.id}>← Patient flow / {clinic.name}</a>}
      {personId && (
        <>
          <div className="panel patient-workspace-summary">
            <div>
              <strong>Next scheduled appointment</strong>
              {nextAppointment ? (
                <button type="button" onClick={() => showAppointment(nextAppointment.appointment_id)}>
                  {formatWallTime(nextAppointment.start_at)} · #{nextAppointment.appointment_id}
                </button>
              ) : <p>No upcoming appointment recorded.</p>}
              {nextAppointment && person.allowed_channels && (
                <p>Reminder channels for this appointment: {person.allowed_channels.join(', ') || 'None available'}</p>
              )}
            </div>
            {hold && <div className="notice"><p>{hold}</p><button type="button" onClick={showDetails}>Review patient details</button></div>}
          </div>
          <nav className="patient-workspace-nav" aria-label="Patient workspace">
            <a href="#follow-up">Follow-up</a>
            <a href="#patient-details">Patient details</a>
            <a href="#appointments">Appointments</a>
            <a href="#activity">Activity log</a>
          </nav>
        </>
      )}
      {caseEntry ? <>{followUpSection}{verification}</> : <>{verification}{followUpSection}</>}
      {personId && (
        <PatientAppointments personId={personId} timezone={clinic.timezone} appointments={visits} selectedId={selectedAppointment} selectAppointment={selectAppointment} refreshKey={page.data} showMessage={showMessage} />
      )}
      {(personId || history.length > 0) && (
        <PatientActivity personId={personId} refreshKey={page.data} history={history} timezone={clinic.timezone} showAppointment={appointmentLink} messageId={selectedMessage} showMessage={showMessage} clearMessage={() => selectMessage(null)} />
      )}
    </Frame>
  );
}
