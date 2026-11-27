const { test, expect } = require('@playwright/test');

test('home page shows the card order', async ({ page }) => {
  await page.goto('/');
  const headings = page.locator('.workspace-grid .workspace-card h2');
  await expect(headings).toHaveText(['Apex leadership', 'Front desk', 'Patient']);
  for (const heading of await headings.all()) await expect(heading).toBeVisible();
});

test('Apex leadership opens the leadership report', async ({ page }) => {
  await page.goto('/');
  await page.getByRole('button', { name: 'Open Apex leadership' }).click();
  await expect(page.getByRole('region', { name: 'Austin outcomes' })).toBeVisible();
});

test('Front desk opens with the selected clinic and staff member', async ({ page }) => {
  await page.goto('/');
  const clinic = page.getByLabel('Clinic', { exact: true });
  const staff = page.getByLabel('Staff member');
  await expect(clinic.locator('option').first()).toBeAttached();
  const clinicOption = clinic.locator('option').last();
  const clinicValue = await clinicOption.getAttribute('value');
  const clinicName = await clinicOption.textContent();
  await clinic.selectOption(clinicValue);
  await expect.poll(() => staff.locator('option').count()).toBeGreaterThan(1);
  const staffOption = staff.locator('option').last();
  const staffValue = await staffOption.getAttribute('value');
  const staffName = await staffOption.textContent();
  await staff.selectOption(staffValue);
  await page.getByRole('button', { name: 'Open front desk' }).click();
  await expect(page.getByRole('heading', { name: 'Patient flow' })).toBeVisible();
  await expect(page.locator('.clinic-context')).toContainText(clinicName.trim());
  await expect(page.locator('.clinic-context')).toContainText(staffName.trim());
});

test('empty and unrecognized API responses show a readable error', async ({ page }) => {
  const responses = ['', '{}'];
  await page.route('**/api/workspaces', (route) => route.fulfill({
    status: 200,
    contentType: 'application/json',
    body: responses.shift(),
  }));
  await page.goto('/');
  const invalidResponse = 'Appointment Flow returned an invalid response. Refresh to try again.';
  await expect(page.getByRole('alert')).toHaveText(invalidResponse);
  const reload = page.waitForResponse('**/api/workspaces');
  await page.getByRole('button', { name: 'Reload details' }).click();
  await reload;
  await expect(page.getByRole('alert')).toHaveText(invalidResponse);
  await expect(page.getByText('Unexpected end of JSON input')).toHaveCount(0);
});
