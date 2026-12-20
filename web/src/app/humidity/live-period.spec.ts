import { describe, expect, it } from 'vitest';

import type { Humidity, Reading } from '../../generated/api';
import { noLivePeriod } from './live-period';

// Tier 1 of the shared test: a live reading and no live warning, and nothing else.

const LIVE: Reading = { humidity: { text: '81%', value: '81' }, at: '2026-12-11T04:30:00Z', dataTime: '2026-12-11T04:30:00Z', source: 'weather-source' };
const humidity = (overrides: Partial<Humidity>): Humidity => ({ live: null, peak: null, recorded: null, stale: false, warnings: [], ...overrides });

describe('noLivePeriod', () => {
  it('is true for a live reading with liveWarning false or absent', () => {
    expect(noLivePeriod(humidity({ live: LIVE }))).toBe(true);
    expect(noLivePeriod(humidity({ live: LIVE, liveWarning: false }))).toBe(true);
  });

  it('is false for a live warning, for no live reading and for no answer', () => {
    expect(noLivePeriod(humidity({ live: LIVE, liveWarning: true }))).toBe(false);
    expect(noLivePeriod(humidity({ live: null }))).toBe(false);
    expect(noLivePeriod(null)).toBe(false);
    expect(noLivePeriod(undefined)).toBe(false);
  });
});
