import { signal } from '@angular/core';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter, withHashLocation } from '@angular/router';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { Humidity, Kpi, Reading } from '../../generated/api';
import { strings } from '../../generated/strings';
import { Frame } from '../shell/frame';
import { formatInstant } from '../shell/clock-time';
import { ShellApi } from '../shell/shell-api';
import { fill } from '../shell/text.pipe';
import { HumidityTileComponent, stateOf } from './humidity-tile.component';
import { HUMIDITY_KPI_ID } from './provide-humidity-tile';

// Tier 1 of the humidity tile: the three states and the nothing case, what each shows and what it must not (no "now" for a stale or
// a recorded reading), the load failure and the refetch on a state version, under jsdom, which applies no component stylesheet; how
// the tile looks is the gallery's check in Chromium (web/components/humidity-tile.spec.ts). The API and the frame are stubs, and every
// sentence is read from the generated catalog strings.

const kpi: Kpi = {
  id: HUMIDITY_KPI_ID,
  name: 'Humidity',
  figure: { text: '87%', value: '87' },
  units: 'relative humidity',
  definition: { counted: 'Counted.', against: 'Against.', leftOut: 'Left out.' },
};

const reading = (text: string, value: string, at: string, dataTime: string, source: Reading['source']): Reading => ({ humidity: { text, value }, at, dataTime, source });
const live = reading('87%', '87', '2026-12-11T04:00:00Z', '2026-12-11T04:30:00Z', 'weather-source');
const peak = reading('92%', '92.5', '2026-12-11T06:00:00Z', '2026-12-11T04:30:00Z', 'weather-source');
const recorded = reading('64%', '64', '2026-12-05T10:00:00Z', '2026-12-05T10:00:00Z', 'recorded-sample');
const recordedPeak = reading('71%', '71.4', '2026-12-05T11:00:00Z', '2026-12-05T10:00:00Z', 'recorded-sample');

const answers = {
  live: { live, peak, recorded: null, stale: false, warnings: [] } satisfies Humidity,
  stale: { live, peak, recorded: null, stale: true, warnings: [] } satisfies Humidity,
  recordedOnly: { live: null, peak: recordedPeak, recorded, stale: false, warnings: [] } satisfies Humidity,
  both: { live, peak, recorded, stale: false, warnings: [] } satisfies Humidity,
  nothing: { live: null, peak: null, recorded: null, stale: false, warnings: [] } satisfies Humidity,
};

const stubs = {
  frame: { version: signal<string | null>('1-0'), features: signal<readonly string[]>(['humidity']), guideOn: signal(true) },
  getHumidity: vi.fn(),
};

beforeEach(() => {
  stubs.frame.version.set('1-0');
  stubs.getHumidity.mockReset();
  TestBed.configureTestingModule({
    providers: [provideRouter([], withHashLocation()), { provide: Frame, useValue: stubs.frame }, { provide: ShellApi, useValue: { getHumidity: stubs.getHumidity } }],
  });
});

function text(node: Element): string {
  const words: string[] = [];
  const walker = document.createTreeWalker(node, NodeFilter.SHOW_TEXT);
  for (let next = walker.nextNode(); next !== null; next = walker.nextNode()) {
    const word = (next.textContent ?? '').replace(/\s+/g, ' ').trim();
    if (word !== '') words.push(word);
  }
  return words.join(' ');
}
const all = (root: ParentNode, selector: string): HTMLElement[] => Array.from(root.querySelectorAll<HTMLElement>(selector));

async function settle(fixture: ComponentFixture<unknown>): Promise<void> {
  await new Promise((done) => setTimeout(done, 0));
  await fixture.whenStable();
}

async function tileWith(data: Humidity): Promise<HTMLElement> {
  stubs.getHumidity.mockImplementation(() => Promise.resolve({ data }));
  const fixture = TestBed.createComponent(HumidityTileComponent);
  fixture.componentRef.setInput('kpi', kpi);
  await settle(fixture);
  return fixture.nativeElement as HTMLElement;
}

const peakText = (value: string): string => fill(strings['humidity.tile.forecast-peak'], { value });
const field = (label: string, instant: string): string => `${label} ${formatInstant(instant, 'date-time')}`;

describe('stateOf', () => {
  it('is live for a fresh live reading, stale for a stale one, and no-live whenever the source gave none', () => {
    expect(stateOf(answers.live)).toBe('live');
    expect(stateOf(answers.stale)).toBe('stale');
    expect(stateOf(answers.recordedOnly)).toBe('no-live');
    expect(stateOf(answers.both)).toBe('live');
    expect(stateOf(answers.nothing)).toBe('no-live');
    expect(stateOf({ ...answers.nothing, stale: true })).toBe('no-live');
  });
});

describe('ocu-humidity-tile', () => {
  it('shows a live reading as the figure with "now", the forecast peak, and the Peak and Weather data from fields', async () => {
    const host = await tileWith(answers.live);
    expect(text(all(host, '.figure-line')[0])).toBe(`87% ${strings['humidity.tile.now']}`);
    expect(all(host, '.type-figure').map(text)).toEqual(['87%']);
    expect(text(all(host, '.peak-line')[0])).toBe(peakText('92%'));
    const fields = all(host, 'ocu-clock-time').map(text);
    expect(fields).toEqual([field(strings['humidity.tile.peak'], peak.at), field(strings['humidity.tile.data-from'], live.dataTime)]);
    expect(host.querySelector('ocu-status-pill')).toBeNull();
    expect(host.textContent).not.toContain(strings['humidity.tile.no-live']);
  });

  it('shows the server\'s text of a fractional reading and never rounds the value itself', async () => {
    const fractional = reading('95%', '95.6', '2026-12-11T04:00:00Z', '2026-12-11T04:30:00Z', 'weather-source');
    const host = await tileWith({ ...answers.live, live: fractional });
    expect(text(all(host, '.figure-line')[0])).toBe(`95% ${strings['humidity.tile.now']}`);
    expect(all(host, '.type-figure').map(text)).toEqual(['95%']);
    expect(text(host)).not.toContain('96%');
  });

  it('shows the live and peak texts exactly as the server sent them, whatever their values', async () => {
    const served = reading('live-text', '97.4', '2026-12-11T04:00:00Z', '2026-12-11T04:30:00Z', 'weather-source');
    const servedPeak = reading('peak-text', '98.6', '2026-12-11T06:00:00Z', '2026-12-11T04:30:00Z', 'weather-source');
    const host = await tileWith({ ...answers.live, live: served, peak: servedPeak });
    expect(text(all(host, '.figure-line')[0])).toBe(`live-text ${strings['humidity.tile.now']}`);
    expect(text(all(host, '.peak-line')[0])).toBe(peakText('peak-text'));
    expect(text(host)).not.toMatch(/97|98/);
  });

  it('shows a live reading with no peak without the peak line and field', async () => {
    const host = await tileWith({ ...answers.live, peak: null });
    expect(host.querySelector('.peak-line')).toBeNull();
    expect(all(host, 'ocu-clock-time').map(text)).toEqual([field(strings['humidity.tile.data-from'], live.dataTime)]);
  });

  it('shows a stale reading as the last reading with a warning pill and the Weather data from field, with no "now" and no peak', async () => {
    const host = await tileWith(answers.stale);
    expect(text(all(host, '.last-reading')[0])).toBe(fill(strings['humidity.tile.last-reading'], { value: '87%' }));
    const pills = all(host, 'ocu-status-pill');
    expect(pills.map(text)).toEqual([strings['humidity.tile.stale']]);
    expect(pills[0].getAttribute('data-tone')).toBe('warning');
    expect(all(host, 'ocu-clock-time').map(text)).toEqual([field(strings['humidity.tile.data-from'], live.dataTime)]);
    expect(text(host)).not.toContain(strings['humidity.tile.now']);
    expect(host.querySelector('.peak-line')).toBeNull();
    expect(host.querySelector('.live-now')).toBeNull();
    expect(text(host)).not.toContain(peakText('92%'));
  });

  it('shows no live reading as the sentence, then the recorded sample with a neutral pill and the Weather data from field, with no "now"', async () => {
    const host = await tileWith(answers.recordedOnly);
    expect(text(all(host, '.no-live')[0])).toBe(strings['humidity.tile.no-live']);
    expect(text(all(host, '.recorded-sample')[0])).toBe(fill(strings['humidity.tile.recorded-sample'], { value: '64%' }));
    const pills = all(host, 'ocu-status-pill');
    expect(pills.map(text)).toEqual([strings['humidity.tile.recorded']]);
    expect(pills[0].getAttribute('data-tone')).toBe('neutral');
    expect(all(host, 'ocu-clock-time').map(text)).toEqual([field(strings['humidity.tile.data-from'], recorded.dataTime)]);
    expect(text(host)).not.toContain(strings['humidity.tile.now']);
    expect(host.querySelector('.peak-line')).toBeNull();
  });

  it('says the live feed is switched off when the answer says liveOff, and still shows the recorded sample', async () => {
    const host = await tileWith({ ...answers.recordedOnly, liveOff: true });
    expect(text(all(host, '.no-live')[0])).toBe(strings['humidity.tile.no-live-off']);
    expect(text(host)).not.toContain(strings['humidity.tile.no-live']);
    expect(text(all(host, '.recorded-sample')[0])).toBe(fill(strings['humidity.tile.recorded-sample'], { value: '64%' }));
    expect(all(host, 'ocu-clock-time').map(text)).toEqual([field(strings['humidity.tile.data-from'], recorded.dataTime)]);
  });

  it('keeps the has-not-answered sentence when liveOff is false', async () => {
    const host = await tileWith({ ...answers.recordedOnly, liveOff: false });
    expect(text(all(host, '.no-live')[0])).toBe(strings['humidity.tile.no-live']);
    expect(text(host)).not.toContain(strings['humidity.tile.no-live-off']);
  });

  it('shows a live reading as it does without liveOff when the answer says liveOff, and no sentence about the feed', async () => {
    const host = await tileWith({ ...answers.both, liveOff: true });
    expect(text(all(host, '.figure-line')[0])).toBe(`87% ${strings['humidity.tile.now']}`);
    expect(host.querySelector('.no-live')).toBeNull();
    expect(text(host)).not.toContain(strings['humidity.tile.no-live-off']);
  });

  it('shows the live state when both readings are there, and none of the recorded sample', async () => {
    const host = await tileWith(answers.both);
    expect(text(all(host, '.figure-line')[0])).toBe(`87% ${strings['humidity.tile.now']}`);
    expect(host.querySelector('.recorded-sample')).toBeNull();
    expect(host.querySelector('.no-live')).toBeNull();
  });

  describe('the label of the time (Fixed wording)', () => {
    const dataFrom = (instant: string): string => `Weather data from ${formatInstant(instant, 'date-time')}`;
    const labels = (host: HTMLElement): string[] => all(host, 'ocu-clock-time').map((node) => text(node));

    it('reads "Weather data from" and the data time of a live reading, beside the Peak field', async () => {
      const host = await tileWith(answers.live);
      expect(labels(host)).toEqual([field(strings['humidity.tile.peak'], peak.at), dataFrom(live.dataTime)]);
      expect(host.textContent).not.toContain('Weather source');
      expect(host.textContent).not.toContain('Recorded');
    });

    it('reads "Weather data from" and the data time of a stale reading, and nothing else', async () => {
      const host = await tileWith(answers.stale);
      expect(labels(host)).toEqual([dataFrom(live.dataTime)]);
      expect(host.textContent).not.toContain('Weather source');
      expect(host.textContent).not.toContain('Recorded');
    });

    it('reads "Weather data from" and the data time of the recorded sample, not "Recorded"', async () => {
      const host = await tileWith(answers.recordedOnly);
      expect(labels(host)).toEqual([dataFrom(recorded.dataTime)]);
      expect(all(host, 'ocu-clock-time .label').map(text)).not.toContain('Recorded');
      expect(host.textContent).not.toContain('Weather source');
    });

    it('shows no time field at all when there is no reading', async () => {
      const host = await tileWith(answers.nothing);
      expect(labels(host)).toEqual([]);
    });
  });

  it('shows only the sentence when there is no reading at all', async () => {
    const host = await tileWith(answers.nothing);
    expect(text(host)).toBe(strings['humidity.tile.no-live']);
    expect(host.querySelector('ocu-status-pill')).toBeNull();
    expect(host.querySelector('ocu-clock-time')).toBeNull();
  });

  it('shows the failure notice when the load fails, and a progress line before the first answer', async () => {
    stubs.getHumidity.mockImplementation(() => Promise.reject(new Error('down')));
    const fixture = TestBed.createComponent(HumidityTileComponent);
    const host = fixture.nativeElement as HTMLElement;
    fixture.detectChanges();
    expect(host.querySelector('ocu-progress-line')).not.toBeNull();
    await settle(fixture);
    expect(host.querySelector('ocu-failure-notice')).not.toBeNull();
    expect(host.querySelector('.figure-line')).toBeNull();
  });

  it('reads again when the frame\'s state version moves, and shows the new answer', async () => {
    stubs.getHumidity.mockImplementation(() => Promise.resolve({ data: answers.live }));
    const fixture = TestBed.createComponent(HumidityTileComponent);
    const host = fixture.nativeElement as HTMLElement;
    await settle(fixture);
    expect(stubs.getHumidity).toHaveBeenCalledTimes(1);
    expect(text(host)).toContain(strings['humidity.tile.now']);
    stubs.getHumidity.mockImplementation(() => Promise.resolve({ data: answers.nothing }));
    stubs.frame.version.set('2-0');
    await settle(fixture);
    expect(stubs.getHumidity).toHaveBeenCalledTimes(2);
    expect(text(host)).toBe(strings['humidity.tile.no-live']);
  });
});
