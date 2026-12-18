import { Component, signal } from '@angular/core';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter, withHashLocation } from '@angular/router';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { readContract, rowsAnswers } from '../../../tools/contract-examples.mjs';
import { Rows } from '../../generated/api';
import { FigureRowsComponent } from './figure-rows.component';
import { Frame } from './frame';
import { InPlaceComponent } from './in-place.component';

// `ocu-in-place` and `ocu-figure-rows` with their own control, in the shapes their callers' templates use: a plain control (the KPI
// tile, the next-expiring check), an opening on arrival (the warehouse check) and the decision's rows and weeks with `reloadKey`, none
// of them binding `expanded` or `open`. They pin that each press loads once, that a close drops a pending answer, that an opening on
// arrival loads once, and that `openChange` reports every change once. The frame is a stub whose state version each test sets.

const version = signal<string | null>('1-0');

async function settle(fixture: ComponentFixture<unknown>): Promise<void> {
  await new Promise((done) => setTimeout(done, 0));
  await fixture.whenStable();
}

function deferred<T>(): { promise: Promise<T>; resolve: (value: T) => void } {
  let resolve!: (value: T) => void;
  const promise = new Promise<T>((done) => {
    resolve = done;
  });
  return { promise, resolve };
}

const one = (root: ParentNode, selector: string): HTMLElement => {
  const found = root.querySelector<HTMLElement>(selector);
  if (!found) throw new Error(`no ${selector}`);
  return found;
};
const text = (node: Element): string => (node.textContent ?? '').replace(/\s+/g, ' ').trim();

beforeEach(() => {
  version.set('1-0');
  TestBed.configureTestingModule({ providers: [provideRouter([], withHashLocation()), { provide: Frame, useValue: { version } }] });
});

describe('ocu-in-place as its callers with their own control use it', () => {
  @Component({
    imports: [InPlaceComponent],
    template: `
      <ocu-in-place id="plain" closed="shell.failure.open-log" open="shell.failure.try-again" [load]="loadPlain" (openChange)="plain.push($event)">
        <ng-template let-value><p class="value">{{ value }}</p></ng-template>
      </ocu-in-place>
      <ocu-in-place id="other" closed="shell.failure.open-log" open="shell.failure.try-again" [load]="loadOther" (openChange)="other.push($event)">
        <ng-template let-value><p class="value">{{ value }}</p></ng-template>
      </ocu-in-place>
    `,
  })
  class Plain {
    loadPlain = vi.fn<() => Promise<string>>();
    loadOther = vi.fn<() => Promise<string>>().mockResolvedValue('Other');
    readonly plain: boolean[] = [];
    readonly other: boolean[] = [];
  }

  const press = async (fixture: ComponentFixture<unknown>, id: string): Promise<void> => {
    one(fixture.nativeElement as HTMLElement, `#${id} button[aria-expanded]`).click();
    await settle(fixture);
  };

  it('loads once per opening, drops the answer of an opening that a close and a new opening overtook, and reports each change once', async () => {
    const fixture = TestBed.createComponent(Plain);
    const root = fixture.nativeElement as HTMLElement;
    const [first, second] = [deferred<string>(), deferred<string>()];
    fixture.componentInstance.loadPlain.mockReturnValueOnce(first.promise).mockReturnValueOnce(second.promise);
    await settle(fixture);
    await press(fixture, 'plain');
    expect(fixture.componentInstance.loadPlain).toHaveBeenCalledTimes(1);
    expect(root.querySelector('#plain ocu-progress-line')).not.toBeNull();
    await press(fixture, 'plain');
    expect(root.querySelector('#plain .region')).toBeNull();
    await press(fixture, 'plain');
    expect(fixture.componentInstance.loadPlain).toHaveBeenCalledTimes(2);
    first.resolve('Overtaken');
    await settle(fixture);
    expect(root.querySelector('#plain .value')).toBeNull();
    expect(root.querySelector('#plain ocu-progress-line')).not.toBeNull();
    second.resolve('Current');
    await settle(fixture);
    expect(text(one(root, '#plain .value'))).toBe('Current');
    expect(fixture.componentInstance.plain).toEqual([true, false, true]);
  });

  it('keeps two controls on one page apart: a press on one loads and reports only that one', async () => {
    const fixture = TestBed.createComponent(Plain);
    fixture.componentInstance.loadPlain.mockResolvedValue('Plain');
    await settle(fixture);
    await press(fixture, 'other');
    expect(fixture.componentInstance.loadOther).toHaveBeenCalledTimes(1);
    expect(fixture.componentInstance.loadPlain).not.toHaveBeenCalled();
    expect(fixture.componentInstance.other).toEqual([true]);
    expect(fixture.componentInstance.plain).toEqual([]);
    expect(one(fixture.nativeElement as HTMLElement, '#plain button[aria-expanded]').getAttribute('aria-expanded')).toBe('false');
    await press(fixture, 'plain');
    expect(fixture.componentInstance.loadPlain).toHaveBeenCalledTimes(1);
    expect(fixture.componentInstance.loadOther).toHaveBeenCalledTimes(1);
    expect(fixture.componentInstance.other).toEqual([true]);
    expect(fixture.componentInstance.plain).toEqual([true]);
  });

  it('loads once on arrival with every reload input given, and loads again only for a later move of the version or the key', async () => {
    @Component({
      imports: [InPlaceComponent],
      template: `
        <ocu-in-place closed="shell.failure.open-log" open="shell.failure.try-again" [openOnArrival]="shown" [reloadOnVersion]="true" [reloadKey]="key()" [load]="load" (openChange)="changes.push($event)">
          <ng-template let-value><p class="value">{{ value }}</p></ng-template>
        </ocu-in-place>
      `,
    })
    class Arrival {
      shown = true;
      readonly key = signal<unknown>({ k: 1 });
      load = vi.fn<() => Promise<string>>().mockResolvedValue('Loaded');
      readonly changes: boolean[] = [];
    }
    const fixture = TestBed.createComponent(Arrival);
    await settle(fixture);
    const host = fixture.componentInstance;
    expect(host.load).toHaveBeenCalledTimes(1);
    expect(host.changes).toEqual([true]);
    await settle(fixture);
    expect(host.load).toHaveBeenCalledTimes(1);
    version.set('1-1');
    await settle(fixture);
    expect(host.load).toHaveBeenCalledTimes(2);
    host.key.set({ k: 2 });
    await settle(fixture);
    expect(host.load).toHaveBeenCalledTimes(3);
    expect(host.changes).toEqual([true]);
    one(fixture.nativeElement as HTMLElement, 'button[aria-expanded]').click();
    await settle(fixture);
    host.key.set({ k: 3 });
    version.set('1-2');
    await settle(fixture);
    expect(host.load).toHaveBeenCalledTimes(3);
    expect(host.changes).toEqual([true, false]);
  });

  it('does not load on arrival when the caller gives it false, and a first press then loads once', async () => {
    @Component({
      imports: [InPlaceComponent],
      template: `
        <ocu-in-place closed="shell.failure.open-log" open="shell.failure.try-again" [openOnArrival]="false" [load]="load">
          <ng-template let-value><p class="value">{{ value }}</p></ng-template>
        </ocu-in-place>
      `,
    })
    class Closed {
      load = vi.fn<() => Promise<string>>().mockResolvedValue('Loaded');
    }
    const fixture = TestBed.createComponent(Closed);
    await settle(fixture);
    await settle(fixture);
    expect(fixture.componentInstance.load).not.toHaveBeenCalled();
    one(fixture.nativeElement as HTMLElement, 'button[aria-expanded]').click();
    await settle(fixture);
    expect(fixture.componentInstance.load).toHaveBeenCalledTimes(1);
    expect(text(one(fixture.nativeElement as HTMLElement, '.value'))).toBe('Loaded');
  });
});

describe('ocu-figure-rows as the decision uses it, with its own link and box', () => {
  const fixtures = rowsAnswers(readContract('decisions'), readContract('strip'));

  @Component({
    imports: [FigureRowsComponent],
    template: `<ocu-figure-rows label="See the lots" [load]="load" [reloadOnVersion]="false" [reloadKey]="link()" (openChange)="changes.push($event)" />`,
  })
  class Decision {
    load = vi.fn<() => Promise<Rows>>(() => Promise.resolve(structuredClone(fixtures.jobRows.data)));
    readonly link = signal<unknown>({ path: 'a' });
    readonly changes: boolean[] = [];
  }

  const control = (fixture: ComponentFixture<unknown>): HTMLElement => one(fixture.nativeElement as HTMLElement, 'button[aria-expanded]');

  it('loads once per opening, never for a version move, and loads again in place, with the table kept, for a new link while open only', async () => {
    const fixture = TestBed.createComponent(Decision);
    const host = fixture.componentInstance;
    const root = fixture.nativeElement as HTMLElement;
    await settle(fixture);
    host.link.set({ path: 'b' });
    version.set('1-1');
    await settle(fixture);
    expect(host.load).not.toHaveBeenCalled();
    control(fixture).click();
    await settle(fixture);
    expect(host.load).toHaveBeenCalledTimes(1);
    const table = one(root, 'table');
    version.set('1-2');
    await settle(fixture);
    expect(host.load).toHaveBeenCalledTimes(1);
    host.link.set({ path: 'c' });
    await settle(fixture);
    expect(host.load).toHaveBeenCalledTimes(2);
    expect(root.querySelector('ocu-progress-line')).toBeNull();
    expect(one(root, 'table')).toBe(table);
    control(fixture).click();
    await settle(fixture);
    expect(root.querySelector('table')).toBeNull();
    host.link.set({ path: 'd' });
    await settle(fixture);
    expect(host.load).toHaveBeenCalledTimes(2);
    control(fixture).click();
    await settle(fixture);
    expect(host.load).toHaveBeenCalledTimes(3);
    expect(host.changes).toEqual([true, false, true]);
  });
});
