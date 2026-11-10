import React, { useState } from 'react';
import { formatInstant } from '../../shared/format';

const inputTypes = { birthdate: 'date', wireless_phone: 'tel', email: 'email' };

function PatientDetailEditor({ detail, personId, originatingPatientId, timezone, page, submit }) {
  const [draft, setDraft] = useState(null);
  const storedValue = detail.conflict ? detail.pms_value : detail.verified_value ?? detail.pms_value;
  const value = draft ?? (detail.conflict ? '' : storedValue ?? '');
  const inputId = `verified-${personId}-${detail.field}`;

  function verifyDetail(event) {
    event.preventDefault();
    submit(`/patient-details/${personId}`, {
      field: detail.field,
      verified_value: value,
      token: detail.token,
      ...(originatingPatientId ? { originating_patient_id: originatingPatientId } : {}),
    }, () => setDraft(null));
  }

  return (
    <details className="patient-detail-field" data-conflict={detail.conflict ? true : undefined}>
      <summary>{detail.label} · {storedValue || 'No value on file'} · {detail.conflict ? 'Review required' : detail.verified_at ? 'Verified' : 'Not verified'}</summary>
      <form onSubmit={verifyDetail} aria-describedby={page.feedbackId}>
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
          readOnly={page.busy}
        />
        <button className="primary" disabled={page.busy || page.canSubmit === false}>
          Verify and save {detail.label.toLowerCase()}
        </button>
      </form>
    </details>
  );
}

export function PatientDetails({ person, details, guardian, guardianReviewRequired, timezone, page, submit }) {
  const contact = person.contact;

  function fieldsFor(personId, fields, originatingPatientId) {
    return fields.map((detail) => (
      <PatientDetailEditor
        key={`${personId}-${detail.field}`}
        detail={detail}
        personId={personId}
        originatingPatientId={originatingPatientId}
        timezone={timezone}
        page={page}
        submit={submit}
      />
    ));
  }

  return (
    <section className="panel contact">
      <h2 id="patient-details" tabIndex={-1}>Patient details</h2>
      <p>Verification updates Appointment Flow. The practice management system (PMS) stays read-only. Contact permissions and opt-outs still apply.</p>
      {contact && (
        <dl>
          <dt>Contact on file</dt>
          <dd>{contact.name || person.name}</dd>
          <dt>Mobile phone</dt>
          <dd>{contact.phone || 'No valid mobile phone'}</dd>
          <dt>Email</dt>
          <dd>{contact.email || 'No valid email'}</dd>
          <dt>Preferred language</dt>
          <dd>{contact.language || 'English assumed'}</dd>
        </dl>
      )}
      {fieldsFor(person.id, details)}
      {guardian && (
        <div className="patient-workspace-adult">
          <h3>Authorized adult · {guardian.name}</h3>
          {fieldsFor(guardian.id, guardian.details, person.id)}
        </div>
      )}
      {guardianReviewRequired && <p className="notice">Review the PMS guarantor link and contact authorization.</p>}
    </section>
  );
}
