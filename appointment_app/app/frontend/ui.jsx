import React, { useEffect, useState } from 'react';
import { path, MAX_FOLLOW_UP_NOTE_LENGTH } from './constants';
import { formatInstant } from './format';

const issuePills = {
  patient: ['reply-review', 'Reply needs review'],
  no_response: ['reply-missing', 'No reply'],
  contact: ['urgent', 'Reminders blocked'],
  delivery: ['neutral', 'Delivery failed'],
};

export function IssuePill({ code, appointmentAt }) {
  const [now, setNow] = useState(Date.now);
  useEffect(() => {
    if (code !== 'no_response' || !appointmentAt) return;
    setNow(Date.now());
    const timer = window.setInterval(() => setNow(Date.now()), 60_000);
    return () => window.clearInterval(timer);
  }, [code, appointmentAt]);
  const issueType = code === 'ambiguous_reply' ? 'patient' : code;
  const [tone, label] = issuePills[issueType] || ['neutral', 'Appointment follow-up'];
  let text = label;
  if (code === 'no_response') {
    const remaining = new Date(appointmentAt).getTime() - now;
    if (!appointmentAt || !Number.isFinite(remaining)) text += ' · appointment time unavailable';
    else if (remaining <= 0) text += ' · appointment time passed';
    else {
      const hours = Math.ceil(remaining / 3_600_000);
      text += ` · appointment in ${hours} ${hours === 1 ? 'hr' : 'hrs'}`;
    }
  }
  return <span className={'pill ' + tone}>{text}</span>;
}

export function Frame({
  title,
  subtitle,
  eyebrow,
  headingAction,
  introduction,
  page,
  clinic,
  area = 'desk',
  children,
}) {
  const sync = page.data?.sync_status;
  return (
    <div className={area}>
      <a className="skip" href="#main">
        Skip to content
      </a>
      {area !== 'patient' && (
        <header className="topbar">
          <a className="brand" href="/">
            <span className="brandmark">
              A<span>↗</span>
            </span>
            <span>
              APEX<small>APPOINTMENT FLOW</small>
            </span>
          </a>
          <nav aria-label="Workspace navigation">
            {clinic && (
              <>
                <a
                  className={path === '/front-desk' ? 'selected' : undefined}
                  aria-current={path === '/front-desk' ? 'page' : undefined}
                  href={'/front-desk?clinic=' + clinic.id}
                >
                  Patient flow
                </a>
                <a
                  className={path === '/appointments' ? 'selected' : undefined}
                  aria-current={path === '/appointments' ? 'page' : undefined}
                  href={'/appointments?clinic=' + clinic.id}
                >
                  Appointments
                </a>
              </>
            )}
            {area === 'ops' && (
              <span className="workspace-name">{eyebrow}</span>
            )}
            {area === 'demo' && (
              <span className="workspace-name">Demo controls</span>
            )}
            <a href="/">Workspaces ↗</a>
          </nav>
        </header>
      )}
      <main id="main" tabIndex={-1}>
        {page.error && (
          <div className="flash error" role="alert">
            {page.error}
          </div>
        )}
        {page.notice && (
          <div className="flash success" role="status">
            {page.notice}
          </div>
        )}
        {introduction || (
          <section className="page-heading">
            <div>
              {eyebrow && <p className="eyebrow">{eyebrow}</p>}
              <h1>{title}</h1>
              {subtitle && <p>{subtitle}</p>}
            </div>
            {headingAction}
          </section>
        )}
        {sync && (
          <div
            className={sync.stale ? 'notice sync-status' : 'sync-status'}
            role={sync.stale ? 'status' : undefined}
          >
            {sync.stale && (
              <strong>
                {sync.message || 'Appointment data may be stale.'}
              </strong>
            )}
            <span>
              {sync.last_synced_at ? (
                <>
                  Last PMS sync:{' '}
                  <time dateTime={sync.last_synced_at}>
                    {formatInstant(
                      sync.last_synced_at,
                      clinic?.timezone || 'UTC',
                    )}
                  </time>
                  {' · '}
                  {clinic?.timezone || 'UTC'}
                </>
              ) : (
                'No successful PMS sync recorded.'
              )}
            </span>
          </div>
        )}
        {page.data ? children : !page.error && <p role="status">Loading…</p>}
      </main>
    </div>
  );
}

export function ResolutionSummary({ resolution, timezone }) {
  let label = 'Resolver not recorded';
  if (resolution?.actor) {
    if (resolution.kind === 'follow_up_resolved') label = 'Automatically closed';
    else if (resolution.actor === 'Patient') label = 'Confirmed by patient reply';
    else label = `Resolved by ${resolution.actor}`;
  }
  return (
    <div>
      <strong>{label}</strong>
      {resolution?.at && (
        <div className="card-meta">
          {formatInstant(resolution.at, timezone)}
        </div>
      )}
    </div>
  );
}

export function FollowUpForm({ issues, page, version }) {
  const [outcome, setOutcome] = useState('');
  const recordsScheduleChange = outcome === 'rescheduled' || outcome === 'canceled';

  function saveFollowUp(event) {
    event.preventDefault();
    const form = event.currentTarget;
    const fields = Object.fromEntries(new FormData(form));
    page.submit(path, { ...fields, version }, () => {
      form.reset();
      setOutcome('');
    });
  }

  return (
    <form onSubmit={saveFollowUp}>
      <label htmlFor="follow-up-result">Result</label>
      <select
        id="follow-up-result"
        name="outcome"
        required
        value={outcome}
        onChange={(event) => setOutcome(event.target.value)}
      >
        <option disabled value="">Choose a result</option>
        <option value="attempted">Contact attempted (keep open)</option>
        <option value="confirmed">Confirmed</option>
        <option value="rescheduled">Rescheduled</option>
        <option value="canceled">Canceled</option>
      </select>
      <label htmlFor="follow-up-issue">Follow-up item</label>
      <select id="follow-up-issue" name="issue">
        {issues.map((issue) => (
          <option key={issue.id} value={issue.id}>
            #{issue.appointment_id} · {issue.reason}
          </option>
        ))}
      </select>
      {recordsScheduleChange && (
        <p className="hint">
          Make the change in the practice management system before saving it here.
        </p>
      )}
      <label htmlFor="follow-up-note">What happened?</label>
      <textarea
        id="follow-up-note"
        name="note"
        required
        minLength={3}
        maxLength={MAX_FOLLOW_UP_NOTE_LENGTH}
      />
      <button className="primary wide" disabled={page.busy}>
        Save follow-up
      </button>
    </form>
  );
}
