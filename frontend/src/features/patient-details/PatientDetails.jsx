import React, { useState } from 'react';
import { path } from '../../shared/constants';
import { formatInstant } from '../../shared/format';
import { Frame } from '../../shared/ui';
import { usePage } from '../../shared/usePage';

const inputTypes = { birthdate: 'date', wireless_phone: 'tel', email: 'email' };

function PatientDetailEditor({ detail, timezone, page }) {
  const [draft, setDraft] = useState(null);
  const value = draft ?? (detail.conflict ? '' : detail.verified_value ?? detail.pms_value ?? '');
  const inputId = 'verified-' + detail.field;

  function verifyDetail(event) {
    event.preventDefault();
    page.submit(path, { field: detail.field, verified_value: value, token: detail.token }, () => setDraft(null));
  }

  return (
    <form className="panel contact" onSubmit={verifyDetail} aria-describedby={page.feedbackId}>
      <h2>{detail.label}</h2>
      <dl>
        <dt>Practice management system (PMS)</dt>
        <dd>{detail.pms_value || 'No value on file'}</dd>
        <dt>Verified in Appointment Flow</dt>
        <dd>
          {detail.verified_value || 'No local correction'}
          {detail.matches_pms && <small>Matches the PMS value</small>}
          {detail.verified_at && (
            <small>{detail.verified_by} · {formatInstant(detail.verified_at, timezone)}</small>
          )}
        </dd>
      </dl>
      {detail.conflict && (
        <p className="notice" id={inputId + '-help'}>
          The PMS value changed after verification. Automated reminders are on hold. Enter the value you have verified.
        </p>
      )}
      <label htmlFor={inputId}>Verified {detail.label.toLowerCase()}</label>
      <input
        id={inputId}
        type={inputTypes[detail.field] || 'text'}
        maxLength={254}
        value={value}
        onChange={(event) => setDraft(event.target.value)}
        aria-describedby={detail.conflict ? inputId + '-help' : undefined}
        required
      />
      <button className="primary" disabled={page.busy || page.canSubmit === false}>
        Verify and save {detail.label.toLowerCase()}
      </button>
    </form>
  );
}

export default function PatientDetails() {
  const page = usePage(path);
  const { patient_name: patientName, clinic, details = [] } = page.data || {};
  return (
    <Frame title="Patient details" eyebrow={clinic?.name} subtitle={patientName} page={page} clinic={clinic}>
      <p>Verify details for reminder use in Appointment Flow. The PMS stays read-only. Contact permissions and opt-outs still apply.</p>
      <div className="workspace-grid">
        {details.map((detail) => (
          <PatientDetailEditor key={detail.field} detail={detail} timezone={clinic.timezone} page={page} />
        ))}
      </div>
    </Frame>
  );
}
