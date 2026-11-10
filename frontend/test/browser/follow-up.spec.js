const { test, expect } = require('@playwright/test');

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
