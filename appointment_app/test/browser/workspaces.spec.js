const { test, expect } = require('@playwright/test');

async function stubSpanishEmail(page) {
  await page.route('**/api/patient?clinic=1&patient=103', async (route) => {
    const response = await route.fetch();
    const data = await response.json();
    data.messages = [{
      token: 'spanish-email',
      clinic_id: 1,
      patient_id: 103,
      channel: 'Email',
      body: 'Responda SÍ para confirmar.',
      created_at: '2026-11-05T16:00:00Z',
    }];
    data.replies = [];
    await route.fulfill({ response, json: data });
  });
}


test('active work filters reasons and counts down unanswered appointments', async ({ page }) => {
  await page.clock.install({ time: new Date('2030-01-10T12:00:00Z') });
  await page.route('**/api/board?*', async (route) => {
    const response = await route.fetch();
    const data = await response.json();
    const base = { state: 'attention', visits: 1, reason: 'Follow up', owner: null };
    data.cases = [
      { ...base, id: 901, name: 'Later unanswered', no_response: true, no_response_start_at: '2030-01-11T12:00:00Z' },
      { ...base, id: 902, name: 'Patient concern', reply_review: true },
      { ...base, id: 903, name: 'Blocked contact', reminders_blocked: true },
      { ...base, id: 904, name: 'Sooner unanswered', no_response: true, no_response_start_at: '2030-01-11T00:00:00Z' },
    ];
    await route.fulfill({ response, json: data });
  });
  await page.goto('/');
  await page.getByRole('button', { name: 'Open front desk' }).click();
  const type = page.getByLabel('Follow-up type', { exact: true });
  await type.selectOption('reply_review');
  await expect(page.locator('.work-card')).toHaveCount(1);
  await expect(page.locator('.work-card')).toContainText('Patient concern');
  await type.selectOption('reminders_blocked');
  await expect(page.locator('.work-card')).toHaveCount(1);
  await expect(page.locator('.work-card')).toContainText('Blocked contact');
  await type.selectOption('no_response');
  await expect(page.locator('.work-card h3')).toHaveText(['Sooner unanswered', 'Later unanswered']);
  await expect(page.locator('.work-card').first()).toContainText('No reply · appointment in 12 hrs');
  await page.clock.fastForward(60 * 60 * 1000);
  await expect(page.locator('.work-card').first()).toContainText('No reply · appointment in 11 hrs');
  await type.selectOption('all');
  await expect(page.locator('.work-card')).toHaveCount(4);
  await page.unrouteAll({ behavior: 'wait' });
});

test('patient inbox keeps clinic selection, numeric patient order, and free-text replies', async ({ page }) => {
  await stubSpanishEmail(page);
  await page.goto('/');
  await page.getByRole('button', { name: 'Open patient workspace' }).click();
  await expect(page.getByRole('heading', { name: 'Patient inbox' })).toBeVisible();
  await page.getByLabel('Clinic', { exact: true }).selectOption('1');
  const patients = page.getByLabel('Patient', { exact: true });
  await expect(patients.locator('option[value="103"]')).toHaveCount(1);
  const ids = await patients.locator('option').evaluateAll((options) =>
    options.map((option) => Number(option.value)).filter(Boolean),
  );
  expect(ids).toEqual([...ids].sort((a, b) => a - b));
  await patients.selectOption('103');
  await page.getByRole('button', { name: 'Email', exact: true }).click();
  await expect(page.locator('.message-history')).toContainText('Responda SÍ');
  await page.getByLabel('Your reply').fill('Sí, pero llámame mañana.');
  await expect(page.getByLabel('Your reply')).toHaveValue('Sí, pero llámame mañana.');
  await expect(page.getByRole('button', { name: 'Send reply', exact: true })).toBeEnabled();
  // Do not submit: backend tests cover classification without modifying the reviewer's demo.
  await page.unrouteAll({ behavior: 'wait' });
});

test('staff calendar pages dates and keeps patient messaging in its own workspace', async ({ page }) => {
  await page.goto('/');
  await page.getByRole('button', { name: 'Open front desk' }).click();
  await expect(page).toHaveURL(/front-desk/);
  const initialCalendar = page.waitForResponse((response) =>
    response.url().includes('/api/appointments?') && response.ok(),
  );
  await page.getByRole('link', { name: 'Appointments', exact: true }).click();
  const initialData = await (await initialCalendar).json();
  const date = page.getByLabel('Jump to date');
  await expect(date).not.toHaveValue('');
  // The current date can be Sunday; choose an actual source appointment in this week.
  const appointment = initialData.visits.find((visit) => visit.provider_name);
  expect(appointment).toBeTruthy();
  await date.fill(appointment.start_at.slice(0, 10));
  await expect(page.locator('tbody')).toContainText(appointment.provider_name);
  const before = await date.inputValue();
  const refreshed = page.waitForResponse((response) =>
    response.url().includes('/api/appointments?') && response.ok(),
  );
  await page.getByRole('button', { name: 'Next week' }).click();
  const data = await (await refreshed).json();
  expect(data.date).not.toBe(before);
  await expect(date).not.toHaveValue(before);
  await page.getByRole('button', { name: 'Previous week' }).click();
  await expect(date).toHaveValue(before);
  await expect(page.getByRole('link', { name: /message simulator|patient inbox/i })).toHaveCount(0);
  await expect(page.getByText('Unexpected end of JSON input')).toHaveCount(0);
});

test('leadership reports supplied statuses without invented attendance fields', async ({ page }) => {
  await page.goto('/');
  const report = page.waitForResponse((response) =>
    response.url().endsWith('/api/operations') && response.ok(),
  );
  await page.getByRole('button', { name: 'Open Apex leadership' }).click();
  await report;
  await expect(page.getByText('Completed visits', { exact: true })).toBeVisible();
  await expect(page.getByText('On-time arrivals', { exact: true })).toHaveCount(0);
  await expect(page.getByText('No-show rate', { exact: true })).toHaveCount(0);
  await page.getByText('How rates are calculated', { exact: true }).click();
  await expect(page.getByText(/broken means rescheduled/)).toBeVisible();
});

test('a later decline stays in review rather than the confirmed count', async ({ page }) => {
  await page.route('**/api/appointments?*', async (route) => {
    const response = await route.fetch();
    const data = await response.json();
    const visit = {
      appointment_id: 900001,
      start_at: `${data.date}T12:00:00`,
      name: 'Confirmed fixture',
      status: 'scheduled',
      outcome: 'unknown',
      confirmed_at: '2026-11-05T16:00:00Z',
    };
    data.visits = [visit, {
      ...visit,
      appointment_id: 900002,
      name: 'Declined fixture',
      declined_reply: { body: 'NO' },
      reply: { case_id: 1, code: 'patient' },
    }];
    await route.fulfill({ response, json: data });
  });
  await page.goto('/');
  await page.getByRole('button', { name: 'Open front desk' }).click();
  await expect(page).toHaveURL(/front-desk/);
  await page.getByRole('link', { name: 'Appointments', exact: true }).click();
  await expect(page.getByRole('button', { name: 'Confirmed 1', exact: true })).toBeVisible();
  await page.getByRole('button', { name: 'Confirmed 1', exact: true }).click();
  await expect(page.locator('tbody')).toContainText('Confirmed fixture');
  await expect(page.locator('tbody')).not.toContainText('Declined fixture');
  await page.getByRole('button', { name: 'Replies to review 1', exact: true }).click();
  await expect(page.locator('tbody')).toContainText('Declined fixture');
  await expect(page.locator('tbody')).toContainText('Replied NO');
});

test('resolved follow-ups keep their outcome and readable activity history', async ({ page }) => {
  const resolution = { kind: 'confirmed', actor: 'Front desk', reason: 'Patient confirmed by phone.' };
  const followUp = { id: 901, state: 'resolved', name: 'Resolved fixture', owner: 'Front desk', visits: 1, resolution };
  await page.route('**/api/board?*', async (route) => {
    const response = await route.fetch();
    const data = await response.json();
    data.cases = [followUp];
    await route.fulfill({ response, json: data });
  });
  await page.route('**/api/work/901', (route) => route.fulfill({
    json: {
      case: followUp,
      clinic: { id: 1, name: 'Austin', timezone: 'America/Chicago' },
      staff: { name: 'Front desk' },
      history: [{
        id: 1,
        entry_type: 'event',
        kind: 'confirmed',
        actor: resolution.actor,
        body: resolution.reason,
        created_at: '2026-11-05T16:00:00Z',
      }],
    },
  }));
  await page.goto('/');
  await page.getByRole('button', { name: 'Open front desk' }).click();
  await page.getByRole('button', { name: 'Resolved', exact: true }).click();
  const card = page.locator('.work-card').first();
  await expect(card).toBeVisible();
  await expect(card.locator('.pill')).toHaveText(/Confirmed|Canceled|Rescheduled|Closed/);
  await expect(card).not.toContainText('Unassigned');
  await card.click();
  await expect(page.getByRole('heading', { name: 'Activity log', exact: true })).toBeVisible();
  await expect(page.locator('.timeline li').first()).toBeVisible();
  await page.unrouteAll({ behavior: 'wait' });
});

test('an empty API response shows a readable error', async ({ page }) => {
  await page.route('**/api/workspaces', (route) => route.fulfill({
    status: 200,
    contentType: 'application/json',
    body: '',
  }));
  await page.goto('/');
  await expect(page.getByRole('alert')).toHaveText(
    'Appointment Flow returned an invalid response. Refresh to try again.',
  );
  await expect(page.getByText('Unexpected end of JSON input')).toHaveCount(0);
});

test('changing patient clears the selected conversation and reply draft', async ({ page }) => {
  await stubSpanishEmail(page);
  await page.goto('/');
  await page.getByRole('button', { name: 'Open patient workspace' }).click();
  await expect(page.getByRole('heading', { name: 'Patient inbox' })).toBeVisible();
  await page.getByLabel('Clinic', { exact: true }).selectOption('1');
  const patients = page.getByLabel('Patient', { exact: true });
  await patients.selectOption('103');
  await page.getByRole('button', { name: 'Email', exact: true }).click();
  await page.getByLabel('Your reply').fill('A draft for this patient only');
  await patients.selectOption('');
  await expect(page.getByLabel('Your reply')).toHaveCount(0);
  await expect(page.locator('.message-history')).toHaveCount(0);
  await patients.selectOption('103');
  await expect(page.getByLabel('Your reply')).toHaveValue('');
  await expect(page.locator('.message-history')).toContainText('Responda SÍ');
  await page.unrouteAll({ behavior: 'wait' });
});
