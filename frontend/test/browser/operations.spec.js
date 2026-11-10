const { test, expect } = require('@playwright/test');

test('leadership reports supplied statuses without invented attendance fields', async ({ page }) => {
  await page.goto('/');
  const report = page.waitForResponse((response) =>
    response.url().includes('/api/operations?month=') && response.ok(),
  );
  await page.getByRole('button', { name: 'Open Apex leadership' }).click();
  await report;
  await expect(page.getByText('Completed visits', { exact: true })).toBeVisible();
  await expect(page.getByText('On-time arrivals', { exact: true })).toHaveCount(0);
  await expect(page.getByText('No-show rate', { exact: true })).toHaveCount(0);
  await page.getByText('How rates are calculated', { exact: true }).click();
  await expect(page.getByText(/broken means rescheduled/)).toBeVisible();
});
