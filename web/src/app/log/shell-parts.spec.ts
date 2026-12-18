import { readFileSync } from 'node:fs';

import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { provideRouter, withHashLocation } from '@angular/router';
import { beforeEach, describe, expect, it } from 'vitest';

import { AppHeaderComponent } from '../shell/app-header.component';
import { zoneName } from '../shell/clock-time';
import { FRAME_PARTS, Frame } from '../shell/frame';
import { Session } from '../shell/session';

// Tier 1 of the two shell parts the decision log added: the time zone name of a moment, and the dataset id in the header's readout,
// which only a printed page shows. jsdom applies no component stylesheet, so the rule that hides the span on screen is read from
// the stylesheet's own text; the print rule that shows it is the browser case's check (web/browser/decision-log.spec.ts).

describe('zoneName', () => {
  it('names the zone at the moment given: EST in winter and EDT in summer for New York', () => {
    expect(zoneName('America/New_York', new Date('2026-01-15T12:00:00Z'))).toBe('EST');
    expect(zoneName('America/New_York', new Date('2026-07-15T12:00:00Z'))).toBe('EDT');
  });

  it('answers null for a zone that does not exist, and a name for the browser zone with none given', () => {
    expect(zoneName('Not/AZone')).toBeNull();
    expect(zoneName()).not.toBeNull();
  });
});

describe('the header readout', () => {
  const frame = { asOfText: signal<string | null>('Friday, December 11, 2026'), dataset: signal<string | null>('supplied'), guidePresent: signal(false), demo: signal(false), startsFreshAt: signal(null) };

  beforeEach(() => {
    frame.asOfText.set('Friday, December 11, 2026');
    frame.dataset.set('supplied');
    TestBed.configureTestingModule({ providers: [provideRouter([], withHashLocation()), { provide: Frame, useValue: frame }, { provide: FRAME_PARTS, useValue: {} }] });
  });

  it('shows the served dataset id after the as-of text, in the readout, with no label', () => {
    const fixture = TestBed.createComponent(AppHeaderComponent);
    fixture.detectChanges();
    const readout = (fixture.nativeElement as HTMLElement).querySelector('.readout') as HTMLElement;
    const dataset = readout.querySelectorAll('.dataset');
    expect(dataset).toHaveLength(1);
    expect(dataset[0].textContent?.trim()).toBe('supplied');
    expect(readout.querySelector('.type-body-strong')?.textContent?.trim()).toBe('Friday, December 11, 2026');
    expect(readout.lastElementChild).toBe(dataset[0]);
  });

  it('has no dataset span while the status has not answered, and hides the span on screen by its own stylesheet', () => {
    frame.dataset.set(null);
    const fixture = TestBed.createComponent(AppHeaderComponent);
    fixture.detectChanges();
    expect((fixture.nativeElement as HTMLElement).querySelector('.dataset')).toBeNull();
    const css = readFileSync('src/app/shell/app-header.component.css', 'utf8');
    expect(css).toMatch(/\.dataset\s*\{[^}]*display:\s*none/);
  });
});

describe('the frame dataset', () => {
  it('is the dataset id the status answer serves, as served, and null before the first answer', () => {
    TestBed.configureTestingModule({ providers: [provideRouter([], withHashLocation())] });
    const frame = TestBed.inject(Frame);
    const session = TestBed.inject(Session);
    expect(frame.dataset()).toBeNull();
    session.status.set({ asOf: '2026-12-11', asOfText: 'Friday, December 11, 2026', dataset: 'supplied', stateVersion: '1-0', data: { features: ['status', 'log'] } } as unknown as NonNullable<ReturnType<typeof session.status>>);
    expect(frame.dataset()).toBe('supplied');
    expect(frame.asOfText()).toBe('Friday, December 11, 2026');
    session.status.set({ asOf: '2026-12-11', asOfText: 'Friday, December 11, 2026', dataset: 'warehouse', stateVersion: '1-1', data: { features: ['status'] } } as unknown as NonNullable<ReturnType<typeof session.status>>);
    expect(frame.dataset()).toBe('warehouse');
  });
});
