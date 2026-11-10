const { test, expect } = require('@playwright/test');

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
