const { test, expect } = require('@playwright/test');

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
