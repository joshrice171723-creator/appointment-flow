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
