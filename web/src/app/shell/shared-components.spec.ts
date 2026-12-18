import { readFileSync } from 'node:fs';

import { Component, reflectComponentType, signal } from '@angular/core';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { Router, provideRouter, withHashLocation } from '@angular/router';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { StringKey, strings } from '../../generated/strings';
import { BackLinkComponent } from './back-link.component';
import { BannerComponent } from './banner.component';
import { ButtonPairComponent } from './button-pair.component';
import { ButtonPrimaryComponent } from './button-primary.component';
import { ButtonSecondaryComponent } from './button-secondary.component';
import { ClockTimeComponent } from './clock-time.component';
import { formatInstant } from './clock-time';
import { EmptyStateComponent } from './empty-state.component';
import { FailureNoticeComponent } from './failure-notice.component';
import { readContract, rowsAnswers } from '../../../tools/contract-examples.mjs';
import { Rows } from '../../generated/api';
import { FigureLinkComponent } from './figure-link.component';
import { FigureRowsComponent, rowsView } from './figure-rows.component';
import { Frame } from './frame';
import { ICON_NODES, IconName } from './icon.component';
import { InPlaceComponent } from './in-place.component';
import { ChangedFigures } from './changed-figures';
import { LargeAmountStepComponent } from './large-amount-step.component';
import { ProgressLineComponent, ProgressWords } from './progress-line.component';
import { ResultNoticeComponent } from './result-notice.component';
import { Session } from './session';
import { ShareCountsComponent } from './share-counts.component';
import { StatusComponent } from './status.component';
import { StatusPillComponent } from './status-pill.component';

// The words, structure and behavior of the shared components under jsdom, which applies no component stylesheet: how each looks
// is the gallery's check in Chromium (web/components). Every word read here comes from the generated strings.

const WORD = strings['shell.sign-in.enter-demo'];

beforeEach(() => {
  TestBed.configureTestingModule({ providers: [provideRouter([], withHashLocation())] });
});

afterEach(() => {
  vi.useRealTimers();
});

const element = (fixture: ComponentFixture<unknown>): HTMLElement => fixture.nativeElement as HTMLElement;
const one = (root: ParentNode, selector: string): HTMLElement => {
  const found = root.querySelector(selector);
  if (!found) throw new Error(`no ${selector}`);
  return found as HTMLElement;
};
const all = (root: ParentNode, selector: string): HTMLElement[] => Array.from(root.querySelectorAll<HTMLElement>(selector));
const text = (node: Element): string => (node.textContent ?? '').replace(/\s+/g, ' ').trim();
const source = (name: string): string => readFileSync(`src/app/shell/${name}`, 'utf8');

/** The icon an `ocu-icon` draws, by the first path of its Lucide node list, and its size class. */
function iconOf(icon: Element): { name: IconName | undefined; size: string | null } {
  const drawn = icon.querySelector('svg path')?.getAttribute('d');
  const name = (Object.keys(ICON_NODES) as IconName[]).find((candidate) => ICON_NODES[candidate].find(([tag]) => tag === 'path')?.[1]['d'] === drawn);
  return { name, size: icon.querySelector('svg')?.getAttribute('class') ?? null };
}

const inputsOf = (type: Parameters<typeof reflectComponentType>[0]): string[] =>
  (reflectComponentType(type)?.inputs ?? []).map((input) => input.templateName).sort();

/** Lets the promises of a load settle, then the change detection they cause. */
async function settle(fixture: ComponentFixture<unknown>): Promise<void> {
  await new Promise((done) => setTimeout(done, 0));
  await fixture.whenStable();
}

function deferred<T>(): { promise: Promise<T>; resolve: (value: T) => void; reject: (reason: unknown) => void } {
  let resolve!: (value: T) => void;
  let reject!: (reason: unknown) => void;
  const promise = new Promise<T>((done, fail) => {
    resolve = done;
    reject = fail;
  });
  return { promise, resolve, reject };
}

describe('ocu-status-pill', () => {
  @Component({
    imports: [StatusPillComponent],
    template: `
      <ocu-status-pill id="neutral">{{ word }}</ocu-status-pill>
      <ocu-status-pill id="recommended" tone="recommended">{{ word }}</ocu-status-pill>
      <ocu-status-pill id="success" tone="success">{{ word }}</ocu-status-pill>
      <ocu-status-pill id="success-check" tone="success" [check]="true">{{ word }}</ocu-status-pill>
      <ocu-status-pill id="warning" tone="warning">{{ word }}</ocu-status-pill>
      <ocu-status-pill id="warning-check" tone="warning" [check]="true">{{ word }}</ocu-status-pill>
      <ocu-status-pill id="neutral-check" [check]="true">{{ word }}</ocu-status-pill>
      <ocu-status-pill id="guide" tone="guide">{{ word }}</ocu-status-pill>
    `,
  })
  class Host {
    readonly word = WORD;
  }

  async function render(): Promise<HTMLElement> {
    const fixture = TestBed.createComponent(Host);
    await fixture.whenStable();
    return element(fixture);
  }

  it('shows its projected word in the label type, with the tone on its host', async () => {
    const root = await render();
    for (const [id, tone] of [['neutral', 'neutral'], ['recommended', 'recommended'], ['success', 'success'], ['warning', 'warning'], ['guide', 'guide']]) {
      const pill = one(root, `#${id}`);
      expect(pill.getAttribute('data-tone'), id).toBe(tone);
      expect(text(pill), id).toBe(WORD);
      expect(pill.classList.contains('type-label'), id).toBe(true);
    }
  });

  it('draws the check only on a success that asks for it, the triangle on every warning, and no icon on the other tones', async () => {
    const root = await render();
    const icons = (id: string) => all(one(root, `#${id}`), 'ocu-icon').map(iconOf);
    expect(icons('neutral')).toEqual([]);
    expect(icons('recommended')).toEqual([]);
    expect(icons('guide')).toEqual([]);
    expect(icons('neutral-check')).toEqual([]);
    expect(icons('success')).toEqual([]);
    expect(icons('success-check')).toEqual([{ name: 'check', size: 'sm' }]);
    expect(icons('warning')).toEqual([{ name: 'triangle-alert', size: 'sm' }]);
    expect(icons('warning-check')).toEqual([{ name: 'triangle-alert', size: 'sm' }]);
  });

  it('is no control: no tabindex, no role, nothing focusable inside, no click handler, and no orange in its stylesheet', async () => {
    const root = await render();
    for (const pill of all(root, 'ocu-status-pill')) {
      expect(pill.hasAttribute('tabindex'), pill.id).toBe(false);
      expect(pill.hasAttribute('role'), pill.id).toBe(false);
      expect(pill.querySelectorAll('button, a, input, select, textarea, [tabindex]').length, pill.id).toBe(0);
    }
    expect(source('status-pill.component.ts')).not.toMatch(/\(click\)|HostListener|addEventListener/);
    expect(source('status-pill.component.html')).not.toMatch(/\(click\)/);
    expect(source('status-pill.component.css')).not.toMatch(/orange/);
  });
});

describe('the two buttons', () => {
  @Component({
    imports: [ButtonPrimaryComponent, ButtonSecondaryComponent],
    template: `
      <ocu-button-primary id="primary" [progress]="primaryProgress()" (press)="pressPrimary()">{{ label }}</ocu-button-primary>
      <ocu-button-secondary id="secondary" [progress]="secondaryProgress()" (press)="pressSecondary()">{{ label }}</ocu-button-secondary>
      <ocu-button-primary id="submit" type="submit" [large]="true">{{ label }}</ocu-button-primary>
      <ocu-button-secondary id="action" tone="action" [large]="true">{{ label }}</ocu-button-secondary>
      <ocu-button-primary id="unavailable" [unavailable]="{ reason: 'shell.header.as-of', params: { date: label } }" (press)="pressUnavailable()">{{ label }}</ocu-button-primary>
    `,
  })
  class Host {
    readonly label = WORD;
    readonly primaryProgress = signal<ProgressWords | null>(null);
    readonly secondaryProgress = signal<ProgressWords | null>(null);
    presses = { primary: 0, secondary: 0, unavailable: 0 };
    pressPrimary(): void {
      this.presses.primary += 1;
      this.primaryProgress.set({ text: 'shell.in-place.loading' });
    }
    pressSecondary(): void {
      this.presses.secondary += 1;
      this.secondaryProgress.set({ text: 'shell.in-place.loading', later: 'shell.failure.try-again' });
    }
    pressUnavailable(): void {
      this.presses.unavailable += 1;
    }
  }

  async function render(): Promise<{ root: HTMLElement; host: Host; fixture: ComponentFixture<Host> }> {
    const fixture = TestBed.createComponent(Host);
    await fixture.whenStable();
    return { root: element(fixture), host: fixture.componentInstance, fixture };
  }

  it('each is one native button of the type asked for (button by default) holding the projected label', async () => {
    const { root } = await render();
    for (const id of ['primary', 'secondary', 'submit', 'action', 'unavailable']) {
      const buttons = all(one(root, `#${id}`), 'button');
      expect(buttons.length, id).toBe(1);
      expect(text(buttons[0]), id).toBe(WORD);
      expect(buttons[0].classList.contains('type-body-strong'), id).toBe(true);
    }
    expect(one(root, '#primary button').getAttribute('type')).toBe('button');
    expect(one(root, '#secondary button').getAttribute('type')).toBe('button');
    expect(one(root, '#submit button').getAttribute('type')).toBe('submit');
  });

  it('marks the large buttons and the action tone, and nothing else', async () => {
    const { root } = await render();
    expect(one(root, '#primary button').classList.contains('large')).toBe(false);
    expect(one(root, '#submit button').classList.contains('large')).toBe(true);
    expect(one(root, '#action button').classList.contains('large')).toBe(true);
    expect(one(root, '#action button').classList.contains('action')).toBe(true);
    expect(one(root, '#secondary button').classList.contains('action')).toBe(false);
  });

  it('a button that is unavailable is disabled, names its reason as its description, and does not press', async () => {
    const { root, host } = await render();
    const button = one(root, '#unavailable button') as HTMLButtonElement;
    const reason = one(root, '#unavailable .reason');
    expect(button.disabled).toBe(true);
    expect(button.getAttribute('aria-describedby')).toBe(reason.id);
    expect(text(reason)).toBe(strings['shell.header.as-of'].replace('{date}', WORD));
    button.click();
    expect(host.presses.unavailable).toBe(0);
    expect((one(root, '#primary button') as HTMLButtonElement).disabled).toBe(false);
    expect(one(root, '#primary button').hasAttribute('aria-describedby')).toBe(false);
    expect(root.querySelectorAll('#primary .reason').length).toBe(0);
  });

  it('the secondary button has no unavailable or disabled state: its inputs are exactly type, large, tone and progress', async () => {
    expect(inputsOf(ButtonSecondaryComponent)).toEqual(['large', 'progress', 'tone', 'type']);
    expect(inputsOf(ButtonPrimaryComponent)).toEqual(['large', 'progress', 'type', 'unavailable']);
    // @ts-expect-error the secondary button has no unavailable input
    const unavailable: keyof ButtonSecondaryComponent = 'unavailable';
    // @ts-expect-error the secondary button has no disabled input
    const disabled: keyof ButtonSecondaryComponent = 'disabled';
    void unavailable;
    void disabled;
    const { root } = await render();
    expect(one(root, '#secondary button').hasAttribute('disabled')).toBe(false);
    expect(one(root, '#action button').hasAttribute('disabled')).toBe(false);
  });

  for (const id of ['primary', 'secondary'] as const) {
    it(`a press on the ${id} button emits press once, and the progress line the handler sets takes the button's place`, async () => {
      const { root, host, fixture } = await render();
      const block = one(root, `#${id}`);
      one(block, 'button').click();
      await fixture.whenStable();
      expect(host.presses[id]).toBe(1);
      expect(block.querySelectorAll('button').length).toBe(0);
      const line = one(block, 'ocu-progress-line');
      expect(text(line)).toBe(strings['shell.in-place.loading']);
      expect(line.closest('ocu-status')?.getAttribute('role')).toBe('status');
      // The button is gone, so a second press at the same spot reaches nothing that presses.
      block.querySelector<HTMLElement>('button')?.click();
      line.click();
      await fixture.whenStable();
      expect(host.presses[id]).toBe(1);
    });

    it(`when the caller clears the ${id} button's progress, the button comes back with its label and presses again`, async () => {
      const { root, host, fixture } = await render();
      const block = one(root, `#${id}`);
      one(block, 'button').click();
      await fixture.whenStable();
      (id === 'primary' ? host.primaryProgress : host.secondaryProgress).set(null);
      await fixture.whenStable();
      expect(block.querySelectorAll('ocu-progress-line').length).toBe(0);
      const buttons = all(block, 'button');
      expect(buttons.map(text)).toEqual([WORD]);
      buttons[0].click();
      await fixture.whenStable();
      expect(host.presses[id]).toBe(2);
    });
  }
});

describe('ocu-button-pair', () => {
  @Component({
    imports: [ButtonPairComponent, ButtonPrimaryComponent, ButtonSecondaryComponent],
    template: `
      <ocu-button-pair>
        <ocu-button-primary act>{{ act }}</ocu-button-primary>
        <ocu-button-secondary safe>{{ safe }}</ocu-button-secondary>
      </ocu-button-pair>
    `,
  })
  class Host {
    readonly act = WORD;
    readonly safe = strings['shell.failure.try-again'];
  }

  it('puts the safe button first in the DOM and in reading order, whatever order the caller wrote them in', async () => {
    const fixture = TestBed.createComponent(Host);
    await fixture.whenStable();
    const order = Array.from(one(element(fixture), 'ocu-button-pair').children).map((child) => child.tagName.toLowerCase());
    expect(order).toEqual(['ocu-button-secondary', 'ocu-button-primary']);
    const buttons = all(element(fixture), 'button');
    expect(buttons.map(text)).toEqual([strings['shell.failure.try-again'], WORD]);
    expect(buttons[0].compareDocumentPosition(buttons[1]) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy();
  });
});

describe('ocu-figure-link', () => {
  @Component({
    imports: [FigureLinkComponent],
    template: `<ocu-figure-link closed="shell.failure.open-log" open="shell.failure.try-again" icon="external-link" controls="figure-region" (expandedChange)="changes.push($event)" />`,
  })
  class Host {
    readonly changes: boolean[] = [];
  }

  it('is a link-style button that shows the closed words, then the open words once pressed, and says so', async () => {
    const fixture = TestBed.createComponent(Host);
    await fixture.whenStable();
    const button = one(element(fixture), 'button');
    expect(button.getAttribute('type')).toBe('button');
    expect(button.getAttribute('aria-controls')).toBe('figure-region');
    expect(button.classList.contains('link')).toBe(true);
    expect(button.classList.contains('link-standalone')).toBe(true);
    expect(text(button)).toBe(strings['shell.failure.open-log']);
    expect(button.getAttribute('aria-expanded')).toBe('false');
    expect(all(button, 'ocu-icon').map(iconOf)).toEqual([{ name: 'external-link', size: 'md' }]);
    button.click();
    await fixture.whenStable();
    expect(text(button)).toBe(strings['shell.failure.try-again']);
    expect(button.getAttribute('aria-expanded')).toBe('true');
    expect(fixture.componentInstance.changes).toEqual([true]);
    button.click();
    await fixture.whenStable();
    expect(text(button)).toBe(strings['shell.failure.open-log']);
    expect(fixture.componentInstance.changes).toEqual([true, false]);
    expect(element(fixture).querySelector('a')).toBeNull();
  });

  it('shows the served closed and open words when it is given them, over the catalog keys', async () => {
    @Component({
      imports: [FigureLinkComponent],
      template: `<ocu-figure-link closedText="See the lines" openText="Hide the lines" closed="shell.failure.open-log" open="shell.failure.try-again" controls="served-region" />`,
    })
    class Served {}
    const fixture = TestBed.createComponent(Served);
    await fixture.whenStable();
    const button = one(element(fixture), 'button');
    expect(text(button)).toBe('See the lines');
    button.click();
    await fixture.whenStable();
    expect(text(button)).toBe('Hide the lines');
    expect(button.getAttribute('aria-expanded')).toBe('true');
  });

  it('takes the catalog key of a state that has no served words, and keeps the closed words when the open state has neither', async () => {
    @Component({
      imports: [FigureLinkComponent],
      template: `
        <ocu-figure-link id="key" closedText="See the lines" open="shell.failure.try-again" controls="key-region" />
        <ocu-figure-link id="alone" closedText="See the lines" controls="alone-region" />
        <ocu-figure-link id="keys" closed="shell.failure.open-log" controls="keys-region" />
        <ocu-figure-link id="empty" closedText="See the lines" openText="" controls="empty-region" />
      `,
    })
    class Mixed {}
    const fixture = TestBed.createComponent(Mixed);
    await fixture.whenStable();
    const root = element(fixture);
    for (const id of ['key', 'alone', 'keys', 'empty']) one(root, `#${id} button`).click();
    await fixture.whenStable();
    expect(text(one(root, '#key button'))).toBe(strings['shell.failure.try-again']);
    expect(text(one(root, '#alone button'))).toBe('See the lines');
    expect(one(root, '#alone button').getAttribute('aria-expanded')).toBe('true');
    expect(text(one(root, '#keys button'))).toBe(strings['shell.failure.open-log']);
    expect(text(one(root, '#empty button'))).toBe('See the lines');
    expect(one(root, '#empty button').getAttribute('aria-expanded')).toBe('true');
  });

  it('has no icon unless asked for one', async () => {
    const fixture = TestBed.createComponent(FigureLinkComponent);
    fixture.componentRef.setInput('closed', 'shell.failure.open-log');
    fixture.componentRef.setInput('open', 'shell.failure.try-again');
    fixture.componentRef.setInput('controls', 'figure-region');
    await fixture.whenStable();
    expect(element(fixture).querySelectorAll('ocu-icon').length).toBe(0);
    expect(one(element(fixture), 'button').getAttribute('aria-controls')).toBe('figure-region');
  });

  it('cannot render without the region it controls: controls is a required input', () => {
    const fixture = TestBed.createComponent(FigureLinkComponent);
    fixture.componentRef.setInput('closed', 'shell.failure.open-log');
    fixture.componentRef.setInput('open', 'shell.failure.try-again');
    expect(() => fixture.detectChanges()).toThrow(/NG0950/);
  });
});

describe('ocu-back-link', () => {
  it('is a link to its path with a chevron pointing left, medium, before its words', async () => {
    const fixture = TestBed.createComponent(BackLinkComponent);
    fixture.componentRef.setInput('text', 'shell.failure.try-again');
    fixture.componentRef.setInput('to', '/decision');
    await fixture.whenStable();
    const link = one(element(fixture), 'a');
    expect(link.getAttribute('href')).toBe('#/decision');
    expect(link.classList.contains('link')).toBe(true);
    expect(link.classList.contains('link-standalone')).toBe(true);
    expect(link.firstElementChild?.tagName.toLowerCase()).toBe('ocu-icon');
    expect(all(link, 'ocu-icon').map(iconOf)).toEqual([{ name: 'chevron-left', size: 'md' }]);
    expect(text(link)).toBe(strings['shell.failure.try-again']);
  });
});

describe('ocu-progress-line', () => {
  async function render(words: ProgressWords): Promise<ComponentFixture<ProgressLineComponent>> {
    const fixture = TestBed.createComponent(ProgressLineComponent);
    fixture.componentRef.setInput('text', words.text);
    if (words.params) fixture.componentRef.setInput('params', words.params);
    if (words.later) fixture.componentRef.setInput('later', words.later);
    if (words.laterParams) fixture.componentRef.setInput('laterParams', words.laterParams);
    await fixture.whenStable();
    return fixture;
  }

  it('shows a spinner and one line of the caller\'s words, with no progress element, role value or percentage, for the caller\'s ocu-status to announce', async () => {
    const fixture = await render({ text: 'shell.header.as-of', params: { date: WORD } });
    const root = element(fixture);
    expect(root.hasAttribute('role')).toBe(false);
    expect(all(root, 'ocu-icon').map(iconOf)).toEqual([{ name: 'loader-circle', size: 'lg' }]);
    const words = all(root, 'p');
    expect(words.length).toBe(1);
    expect(text(words[0])).toBe(strings['shell.header.as-of'].replace('{date}', WORD));
    expect(words[0].classList.contains('type-body-strong')).toBe(true);
    expect(root.querySelectorAll('progress, [role="progressbar"], [aria-valuenow], [aria-valuemin], [aria-valuemax]').length).toBe(0);
    expect(text(root)).not.toContain('%');
    expect(one(root, '.track').children.length).toBe(1);
  });

  it('changes its words once, ten seconds after it was created, to the later line, and keeps them', async () => {
    vi.useFakeTimers({ toFake: ['setTimeout', 'clearTimeout'] });
    const fixture = await render({ text: 'shell.in-place.loading', later: 'shell.header.as-of', laterParams: { date: WORD } });
    const shown = () => {
      fixture.detectChanges();
      return text(one(element(fixture), 'p'));
    };
    const first = strings['shell.in-place.loading'];
    const later = strings['shell.header.as-of'].replace('{date}', WORD);
    expect(shown()).toBe(first);
    vi.advanceTimersByTime(9_999);
    expect(shown()).toBe(first);
    vi.advanceTimersByTime(1);
    expect(shown()).toBe(later);
    vi.advanceTimersByTime(10_000);
    expect(shown()).toBe(later);
    expect(vi.getTimerCount()).toBe(0);
  });

  it('with no later line never changes its words', async () => {
    vi.useFakeTimers({ toFake: ['setTimeout', 'clearTimeout'] });
    const fixture = await render({ text: 'shell.in-place.loading' });
    vi.advanceTimersByTime(60_000);
    fixture.detectChanges();
    expect(text(one(element(fixture), 'p'))).toBe(strings['shell.in-place.loading']);
  });

  it('clears its timer when it is destroyed', async () => {
    vi.useFakeTimers({ toFake: ['setTimeout', 'clearTimeout'] });
    const fixture = await render({ text: 'shell.in-place.loading', later: 'shell.failure.try-again' });
    expect(vi.getTimerCount()).toBe(1);
    fixture.destroy();
    expect(vi.getTimerCount()).toBe(0);
  });
});

describe('ocu-result-notice', () => {
  @Component({
    imports: [ResultNoticeComponent, StatusComponent],
    template: `
      <button id="focused">{{ sentence }}</button>
      <ocu-status>
      @if (shown()) {
        <ocu-result-notice id="success"><span lead>{{ lead }}</span>{{ sentence }}</ocu-result-notice>
        <ocu-result-notice id="warning" tone="warning">{{ sentence }}</ocu-result-notice>
      }
      </ocu-status>
    `,
  })
  class Host {
    readonly shown = signal(true);
    readonly lead = strings['shell.brand.ocu'];
    readonly sentence = strings['shell.failure.no-answer'];
  }

  it('is a band, announced by its ocu-status region, with an icon, the lead word and the sentences, in the tone asked for', async () => {
    const fixture = TestBed.createComponent(Host);
    await fixture.whenStable();
    const root = element(fixture);
    const success = one(root, '#success');
    const warning = one(root, '#warning');
    for (const notice of [success, warning]) {
      expect(notice.closest('ocu-status')?.getAttribute('role')).toBe('status');
      expect(notice.closest('ocu-status')?.getAttribute('aria-live')).toBe('polite');
      expect(notice.hasAttribute('role') || notice.hasAttribute('aria-live')).toBe(false);
    }
    expect(success.getAttribute('data-tone')).toBe('success');
    expect(warning.getAttribute('data-tone')).toBe('warning');
    expect(all(success, 'ocu-icon').map(iconOf)).toEqual([{ name: 'check', size: 'lg' }]);
    expect(all(warning, 'ocu-icon').map(iconOf)).toEqual([{ name: 'triangle-alert', size: 'lg' }]);
    expect(text(one(success, '.lead'))).toBe(strings['shell.brand.ocu']);
    expect(one(success, '.lead').classList.contains('type-body-strong')).toBe(true);
    expect(one(success, '.text').classList.contains('type-body')).toBe(true);
    expect(text(one(success, '.text'))).toBe(`${strings['shell.brand.ocu']} ${strings['shell.failure.no-answer']}`);
    expect(text(one(warning, '.lead'))).toBe('');
  });

  it('takes no focus when it renders and is still shown after ten minutes, with no timer', async () => {
    vi.useFakeTimers({ toFake: ['setTimeout', 'clearTimeout', 'setInterval', 'clearInterval'] });
    const fixture = TestBed.createComponent(Host);
    fixture.componentInstance.shown.set(false);
    const root = element(fixture);
    document.body.append(root);
    fixture.detectChanges();
    one(root, '#focused').focus();
    expect(document.activeElement).toBe(one(root, '#focused'));
    fixture.componentInstance.shown.set(true);
    fixture.detectChanges();
    expect(root.querySelectorAll('ocu-result-notice').length).toBe(2);
    expect(document.activeElement).toBe(one(root, '#focused'));
    const shown = () => all(root, 'ocu-result-notice').map((notice) => [text(notice), notice.hidden, notice.getAttribute('aria-hidden')]);
    const before = shown();
    vi.advanceTimersByTime(10 * 60 * 1000);
    fixture.detectChanges();
    expect(shown()).toEqual(before);
    expect(before.map(([words, hidden, ariaHidden]) => [words !== '', hidden, ariaHidden])).toEqual([[true, false, null], [true, false, null]]);
    expect(document.activeElement).toBe(one(root, '#focused'));
    root.remove();
  });

  it('holds no timer in the notices and the banner', () => {
    for (const name of ['result-notice', 'failure-notice', 'banner']) {
      for (const extension of ['ts', 'html']) expect(source(`${name}.component.${extension}`), `${name}.component.${extension}`).not.toMatch(/setTimeout|setInterval|requestAnimationFrame|timer\(/);
    }
  });
});

describe('ocu-failure-notice', () => {
  async function render(read: () => unknown, decisionLog?: string | null): Promise<ComponentFixture<FailureNoticeComponent>> {
    const fixture = TestBed.createComponent(FailureNoticeComponent);
    fixture.componentRef.setInput('read', read);
    if (decisionLog !== undefined) fixture.componentRef.setInput('decisionLog', decisionLog);
    await fixture.whenStable();
    return fixture;
  }

  it('is a warning notice with no lead word, its sentence and a secondary Try again button, and its inputs are read and decisionLog', async () => {
    expect(inputsOf(FailureNoticeComponent)).toEqual(['decisionLog', 'read']);
    const fixture = await render(() => undefined);
    const root = element(fixture);
    expect(one(root, 'ocu-result-notice').getAttribute('data-tone')).toBe('warning');
    expect(text(one(root, 'ocu-result-notice .lead'))).toBe('');
    expect(text(one(root, 'ocu-result-notice .text'))).toBe(`${strings['shell.failure.message']}${strings['shell.failure.try-again']}`);
    expect(text(one(root, 'ocu-button-secondary button'))).toBe(strings['shell.failure.try-again']);
    expect(strings['shell.failure.try-again']).toBe('Try again');
    expect(root.querySelectorAll('ocu-button-primary, a').length).toBe(0);
  });

  it('the shell entries of the shared components use the wording EXPERIENCE gives, quoted there', () => {
    const experience = readFileSync('../_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/EXPERIENCE.md', 'utf8');
    for (const key of ['shell.failure.message', 'shell.failure.no-answer', 'shell.failure.open-log', 'shell.in-place.loading', 'shell.banner.close'] as const) {
      expect(experience.includes(`"${strings[key]}"`), key).toBe(true);
    }
  });

  it('a press calls read once, and nothing else is called: no output, no navigation', async () => {
    expect(reflectComponentType(FailureNoticeComponent)?.outputs ?? []).toEqual([]);
    const navigate = vi.spyOn(TestBed.inject(Router), 'navigateByUrl');
    const read = vi.fn();
    const fixture = await render(read);
    one(element(fixture), 'button').click();
    await fixture.whenStable();
    expect(read).toHaveBeenCalledTimes(1);
    expect(read).toHaveBeenCalledWith();
    expect(navigate).not.toHaveBeenCalled();
  });

  it('a second press while read is pending calls nothing, and a press after it settles calls read again', async () => {
    let settle: () => void = () => undefined;
    const read = vi.fn(() => new Promise<void>((resolve) => (settle = resolve)));
    const fixture = await render(read);
    const button = one(element(fixture), 'button');
    button.click();
    button.click();
    expect(read).toHaveBeenCalledTimes(1);
    settle();
    await fixture.whenStable();
    button.click();
    expect(read).toHaveBeenCalledTimes(2);
  });

  for (const [name, read] of [
    ['throws', () => { throw new Error('secret cause'); }],
    ['rejects', () => Promise.reject(new Error('secret cause'))],
  ] as const) {
    it(`when read ${name} the notice stays and shows nothing of the cause`, async () => {
      const fixture = await render(read);
      one(element(fixture), 'button').click();
      await fixture.whenStable();
      const root = element(fixture);
      expect(root.querySelectorAll('ocu-result-notice').length).toBe(1);
      expect(text(root)).toBe(`${strings['shell.failure.message']}${strings['shell.failure.try-again']}`);
      expect(text(root)).not.toContain('secret');
    });
  }

  it('with a decision log it adds that the log shows whether the action was applied and a link to it in the link style', async () => {
    const fixture = await render(() => undefined, '/decision-log');
    const root = element(fixture);
    const link = one(root, 'a');
    expect(link.getAttribute('href')).toBe('#/decision-log');
    expect(text(link)).toBe(strings['shell.failure.open-log']);
    expect(link.classList.contains('link')).toBe(true);
    expect(text(root)).toContain(strings['shell.failure.no-answer']);
    expect(text(root)).toContain(strings['shell.failure.message']);
    fixture.componentRef.setInput('decisionLog', null);
    await fixture.whenStable();
    expect(root.querySelectorAll('a').length).toBe(0);
    expect(text(root)).not.toContain(strings['shell.failure.no-answer']);
  });
});

describe('ocu-banner', () => {
  @Component({
    imports: [BannerComponent],
    template: `
      <ocu-banner id="neutral">{{ sentence }}</ocu-banner>
      <ocu-banner id="warning" tone="warning"><span lead>{{ lead }}</span>{{ sentence }}</ocu-banner>
      <ocu-banner id="closable" [closable]="true" (close)="closes = closes + 1">{{ sentence }}</ocu-banner>
    `,
  })
  class Host {
    readonly lead = strings['shell.brand.docket'];
    readonly sentence = strings['shell.failure.no-answer'];
    closes = 0;
  }

  it('shows the icon of its tone, an optional lead word and one sentence, and has no role of the page header', async () => {
    const fixture = TestBed.createComponent(Host);
    await fixture.whenStable();
    const root = element(fixture);
    expect(all(one(root, '#neutral'), 'ocu-icon').map(iconOf)).toEqual([{ name: 'info', size: 'lg' }]);
    expect(all(one(root, '#warning'), 'ocu-icon').map(iconOf)).toEqual([{ name: 'triangle-alert', size: 'lg' }]);
    expect(text(one(root, '#warning .lead'))).toBe(strings['shell.brand.docket']);
    expect(text(one(root, '#warning .text'))).toBe(`${strings['shell.brand.docket']} ${strings['shell.failure.no-answer']}`);
    expect(text(one(root, '#neutral .lead'))).toBe('');
    expect(text(one(root, '#neutral .text'))).toBe(strings['shell.failure.no-answer']);
    expect(one(root, '#neutral .text').classList.contains('type-body')).toBe(true);
    expect(root.querySelectorAll('[role="banner"]').length).toBe(0);
    for (const banner of all(root, 'ocu-banner')) expect(banner.hasAttribute('role'), banner.id).toBe(false);
  });

  it('offers Close only when closable, at the right end, and the press emits close once', async () => {
    const fixture = TestBed.createComponent(Host);
    await fixture.whenStable();
    const root = element(fixture);
    expect(root.querySelectorAll('#neutral button, #warning button').length).toBe(0);
    const close = all(root, '#closable button');
    expect(close.length).toBe(1);
    expect(text(close[0])).toBe(strings['shell.banner.close']);
    expect(one(root, '#closable').lastElementChild?.tagName.toLowerCase()).toBe('ocu-button-secondary');
    close[0].click();
    await fixture.whenStable();
    expect(fixture.componentInstance.closes).toBe(1);
  });
});

describe('ocu-empty-state', () => {
  @Component({ imports: [EmptyStateComponent], template: `<ocu-empty-state>{{ sentence }}</ocu-empty-state>` })
  class Host {
    readonly sentence = strings['common.error.not-open'];
  }

  it('is one body sentence with no icon and no illustration', async () => {
    const fixture = TestBed.createComponent(Host);
    await fixture.whenStable();
    const root = element(fixture);
    const sentences = all(root, 'p');
    expect(sentences.length).toBe(1);
    expect(text(sentences[0])).toBe(strings['common.error.not-open']);
    expect(sentences[0].classList.contains('type-body')).toBe(true);
    expect(root.querySelectorAll('svg, img, ocu-icon, picture').length).toBe(0);
  });
});

describe('formatInstant', () => {
  const zone = 'America/New_York';

  it('reads the date, the time and the zone with plain spaces and no " at "', () => {
    expect(formatInstant('2026-11-25T10:00:00Z', 'date-time', zone)).toBe('Wednesday, November 25, 2026, 5:00 AM EST');
    expect(formatInstant('2026-11-25T15:19:00Z', 'time', zone)).toBe('10:19 AM EST');
    expect(formatInstant('2026-07-01T16:00:00Z', 'date-time', zone)).toBe('Wednesday, July 1, 2026, 12:00 PM EDT');
    expect(formatInstant('2026-12-11T05:00:00Z', 'date-time', zone)).toBe('Friday, December 11, 2026, 12:00 AM EST');
    expect(formatInstant('2026-11-25T10:00:00.250Z', 'date-time', zone)).toBe('Wednesday, November 25, 2026, 5:00 AM EST');
    for (const form of ['date-time', 'time'] as const) expect(formatInstant('2026-11-25T10:00:00Z', form, zone)).toMatch(/^[\x20-\x7e]+$/);
    expect(formatInstant('2026-11-25T10:00:00Z', 'date-time', zone)).not.toContain(' at ');
  });

  it('answers null for anything that is not an ISO 8601 UTC instant with a Z', () => {
    for (const bad of ['', '2026-11-25', '2026-11-25T10:00:00', '2026-11-25T10:00:00+00:00', '2026-11-25T10:00:00-05:00', '2026-11-25 10:00:00Z', 'now', '2026-13-45T10:00:00Z', '2026-11-25T10:00Z', '2026-02-30T10:00:00Z', '2026-04-31T10:00:00Z', '2026-11-25T24:00:00Z']) {
      expect(formatInstant(bad, 'date-time', zone), bad).toBeNull();
    }
  });
});

describe('ocu-clock-time', () => {
  async function render(instant: string, startsFresh?: boolean): Promise<HTMLElement> {
    const fixture = TestBed.createComponent(ClockTimeComponent);
    fixture.componentRef.setInput('label', 'shell.demo.visitor-name');
    fixture.componentRef.setInput('instant', instant);
    if (startsFresh !== undefined) fixture.componentRef.setInput('startsFresh', startsFresh);
    await fixture.whenStable();
    return element(fixture);
  }

  it('shows the label on one line and the date, time and zone on the next, in the browser\'s zone', async () => {
    const root = await render('2026-11-25T10:00:00Z');
    const label = one(root, '.label');
    const value = one(root, '.value');
    expect(text(label)).toBe(strings['shell.demo.visitor-name']);
    expect(label.classList.contains('type-label')).toBe(true);
    expect(text(value)).toBe(formatInstant('2026-11-25T10:00:00Z', 'date-time'));
    expect(text(value)).toMatch(/^[A-Z][a-z]+day, November 2[4-6], 2026, \d{1,2}:\d{2} [AP]M \S+$/);
    expect(label.compareDocumentPosition(value) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy();
  });

  it('shows the time and the zone alone when the list starts fresh', async () => {
    const root = await render('2026-11-25T15:19:00Z', true);
    expect(text(one(root, '.value'))).toBe(formatInstant('2026-11-25T15:19:00Z', 'time'));
    expect(text(one(root, '.value'))).toMatch(/^\d{1,2}:\d{2} [AP]M \S+$/);
  });

  it('renders nothing for an invalid instant', async () => {
    for (const bad of ['', '2026-11-25', '2026-11-25T10:00:00+01:00']) {
      const root = await render(bad);
      expect(root.children.length, bad).toBe(0);
      expect(text(root), bad).toBe('');
    }
  });
});

describe('ocu-in-place', () => {
  @Component({
    imports: [InPlaceComponent],
    template: `
      <ocu-in-place id="a" closed="shell.failure.open-log" open="shell.failure.try-again" icon="chevron-right" [load]="loadA">
        <ng-template let-value><p class="value">{{ value }}</p></ng-template>
      </ocu-in-place>
      <div id="after-a"></div>
      <ocu-in-place id="b" closed="shell.failure.open-log" open="shell.failure.try-again" [load]="loadB">
        <ng-template let-value><p class="value">{{ value }}</p></ng-template>
      </ocu-in-place>
    `,
  })
  class Host {
    loadA = vi.fn<() => Promise<string>>();
    loadB = vi.fn<() => Promise<string>>();
  }

  async function render(): Promise<{ fixture: ComponentFixture<Host>; root: HTMLElement; host: Host; press: (id: string) => Promise<void>; region: (id: string) => HTMLElement | null }> {
    const fixture = TestBed.createComponent(Host);
    await fixture.whenStable();
    const root = element(fixture);
    return {
      fixture,
      root,
      host: fixture.componentInstance,
      press: async (id) => {
        one(root, `#${id} button[aria-expanded]`).click();
        await fixture.whenStable();
      },
      region: (id) => root.querySelector<HTMLElement>(`#${id} .region`),
    };
  }

  it('opens a region named by aria-controls on a press, loads, shows the content, and closes only with a second press on the same control', async () => {
    const { fixture, root, host, press, region } = await render();
    host.loadA.mockResolvedValue('A value');
    host.loadB.mockResolvedValue('B value');
    expect(region('a')).toBeNull();
    const control = one(root, '#a button[aria-expanded]');
    expect(control.getAttribute('aria-expanded')).toBe('false');
    expect(text(control)).toBe(strings['shell.failure.open-log']);
    await press('a');
    expect(control.getAttribute('aria-expanded')).toBe('true');
    expect(text(control)).toBe(strings['shell.failure.try-again']);
    expect(region('a')?.id).toBe(control.getAttribute('aria-controls'));
    expect(text(one(root, '#a .region'))).toBe('A value');
    expect(host.loadA).toHaveBeenCalledTimes(1);

    await press('b');
    expect(region('a')).not.toBeNull();
    expect(region('b')).not.toBeNull();
    expect(region('a')?.id).not.toBe(region('b')?.id);

    document.body.append(root);
    root.querySelector<HTMLElement>('#after-a')?.click();
    document.body.click();
    document.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', bubbles: true }));
    root.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', bubbles: true }));
    await fixture.whenStable();
    expect(region('a')).not.toBeNull();
    expect(region('b')).not.toBeNull();
    root.remove();

    await press('a');
    expect(region('a')).toBeNull();
    expect(region('b')).not.toBeNull();
    expect(control.getAttribute('aria-expanded')).toBe('false');
    await press('a');
    expect(host.loadA).toHaveBeenCalledTimes(2);
    expect(text(one(root, '#a .region'))).toBe('A value');
  });

  it('shows one progress line with the loading words while load is pending, and nothing else in the region', async () => {
    const { root, host, press, region } = await render();
    host.loadA.mockReturnValue(new Promise<string>(() => undefined));
    await press('a');
    const lines = all(region('a') as HTMLElement, 'ocu-progress-line');
    expect(lines.length).toBe(1);
    expect(text(lines[0])).toBe(strings['shell.in-place.loading']);
    expect(text(region('a') as HTMLElement)).toBe(strings['shell.in-place.loading']);
    expect(root.querySelectorAll('#a .value, #a ocu-failure-notice').length).toBe(0);
  });

  it('shows the failure notice when load rejects, and its Try again loads again and shows the content', async () => {
    const { root, host, press, region, fixture } = await render();
    const first = deferred<string>();
    host.loadB.mockReturnValueOnce(first.promise).mockResolvedValue('B value');
    await press('b');
    first.reject(new Error('no'));
    await settle(fixture);
    expect(all(region('b') as HTMLElement, 'ocu-failure-notice').length).toBe(1);
    expect(root.querySelectorAll('#b .value').length).toBe(0);
    one(root, '#b ocu-failure-notice button').click();
    await settle(fixture);
    expect(host.loadB).toHaveBeenCalledTimes(2);
    expect(text(one(root, '#b .value'))).toBe('B value');
    expect(root.querySelectorAll('#b ocu-failure-notice').length).toBe(0);
  });

  for (const ending of ['resolves', 'rejects'] as const) {
    it(`drops the answer of a load that a close and a reopening have overtaken, when it ${ending}`, async () => {
      const { root, host, press, region, fixture } = await render();
      const [stale, fresh] = [deferred<string>(), deferred<string>()];
      host.loadA.mockReturnValueOnce(stale.promise).mockReturnValueOnce(fresh.promise);
      await press('a');
      await press('a');
      await press('a');
      if (ending === 'resolves') stale.resolve('late');
      else stale.reject(new Error('late'));
      await settle(fixture);
      expect(all(region('a') as HTMLElement, 'ocu-progress-line').length).toBe(1);
      expect(root.querySelectorAll('#a .value, #a ocu-failure-notice').length).toBe(0);
      fresh.resolve('A value');
      await settle(fixture);
      expect(text(one(root, '#a .value'))).toBe('A value');
    });
  }
});

describe('ocu-in-place served words, reload on version and openChange', () => {
  const version = signal<string | null>('1-0');

  @Component({
    imports: [InPlaceComponent],
    template: `
      <ocu-in-place id="served" closedText="See the lines" openText="Hide the lines" [reloadOnVersion]="reload" [reloadKey]="key()" [load]="load" (openChange)="changes.push($event)">
        <ng-template let-value><p class="value">{{ value }}</p></ng-template>
      </ocu-in-place>
    `,
  })
  class Host {
    reload = true;
    readonly key = signal<unknown>('a');
    load = vi.fn<() => Promise<string>>();
    readonly changes: boolean[] = [];
  }

  beforeEach(() => {
    version.set('1-0');
    TestBed.configureTestingModule({ providers: [{ provide: Frame, useValue: { version } }] });
  });

  async function render(reload = true): Promise<{ fixture: ComponentFixture<Host>; root: HTMLElement; host: Host; press: () => Promise<void> }> {
    const fixture = TestBed.createComponent(Host);
    fixture.componentInstance.reload = reload;
    await fixture.whenStable();
    const root = element(fixture);
    return {
      fixture,
      root,
      host: fixture.componentInstance,
      press: async () => {
        one(root, 'button[aria-expanded]').click();
        await fixture.whenStable();
      },
    };
  }

  it('shows the served closed and open words on the control, and emits openChange on each press', async () => {
    const { root, host, press, fixture } = await render();
    host.load.mockResolvedValue('A value');
    const control = one(root, 'button[aria-expanded]');
    expect(text(control)).toBe('See the lines');
    await press();
    await settle(fixture);
    expect(text(control)).toBe('Hide the lines');
    expect(host.changes).toEqual([true]);
    await press();
    expect(text(control)).toBe('See the lines');
    expect(host.changes).toEqual([true, false]);
  });

  it('loads again when the version moves while open, keeps the content until the answer, and drops an overtaken answer', async () => {
    const { root, host, press, fixture } = await render();
    host.load.mockResolvedValueOnce('First');
    await press();
    await settle(fixture);
    expect(text(one(root, '.value'))).toBe('First');
    const [stale, fresh] = [deferred<string>(), deferred<string>()];
    host.load.mockReturnValueOnce(stale.promise).mockReturnValueOnce(fresh.promise);
    version.set('1-1');
    await settle(fixture);
    version.set('1-2');
    await settle(fixture);
    expect(host.load).toHaveBeenCalledTimes(3);
    expect(text(one(root, '.value'))).toBe('First');
    expect(root.querySelector('ocu-progress-line')).toBeNull();
    stale.resolve('Late');
    await settle(fixture);
    expect(text(one(root, '.value'))).toBe('First');
    fresh.resolve('Second');
    await settle(fixture);
    expect(text(one(root, '.value'))).toBe('Second');
  });

  it('shows the failure notice when the load that a version move began fails, and Try again loads once more', async () => {
    const { root, host, press, fixture } = await render();
    host.load.mockResolvedValueOnce('First').mockRejectedValueOnce(new Error('no')).mockResolvedValue('Third');
    await press();
    await settle(fixture);
    version.set('1-1');
    await settle(fixture);
    expect(root.querySelector('ocu-failure-notice')).not.toBeNull();
    expect(root.querySelector('.value')).toBeNull();
    one(root, 'ocu-failure-notice button').click();
    await settle(fixture);
    expect(text(one(root, '.value'))).toBe('Third');
  });

  it('keeps a standing failure notice, and the focus on its Try again, while a load that a version move began is under way', async () => {
    const { root, host, press, fixture } = await render();
    const next = deferred<string>();
    host.load.mockRejectedValueOnce(new Error('no')).mockReturnValueOnce(next.promise);
    await press();
    await settle(fixture);
    const again = one(root, 'ocu-failure-notice button');
    again.focus();
    expect(document.activeElement).toBe(again);
    version.set('1-1');
    await settle(fixture);
    expect(host.load).toHaveBeenCalledTimes(2);
    expect(root.querySelector('ocu-progress-line')).toBeNull();
    expect(one(root, 'ocu-failure-notice button')).toBe(again);
    expect(document.activeElement).toBe(again);
    next.resolve('Second');
    await settle(fixture);
    expect(text(one(root, '.value'))).toBe('Second');
  });

  it('loads again in place when reloadKey changes while open, keeps the content until the answer, and does nothing while closed', async () => {
    const { root, host, press, fixture } = await render(false);
    host.load.mockResolvedValue('First');
    host.key.set('b');
    await settle(fixture);
    expect(host.load).not.toHaveBeenCalled();
    await press();
    await settle(fixture);
    expect(host.load).toHaveBeenCalledTimes(1);
    const next = deferred<string>();
    host.load.mockReturnValueOnce(next.promise);
    host.key.set('c');
    await settle(fixture);
    expect(host.load).toHaveBeenCalledTimes(2);
    expect(text(one(root, '.value'))).toBe('First');
    expect(root.querySelector('ocu-progress-line')).toBeNull();
    next.resolve('Second');
    await settle(fixture);
    expect(text(one(root, '.value'))).toBe('Second');
  });

  it('does not load again for a version move while closed, or without reloadOnVersion', async () => {
    const closed = await render();
    closed.host.load.mockResolvedValue('A value');
    version.set('1-1');
    await settle(closed.fixture);
    expect(closed.host.load).not.toHaveBeenCalled();
    const off = await render(false);
    off.host.load.mockResolvedValue('A value');
    await off.press();
    await settle(off.fixture);
    version.set('1-2');
    await settle(off.fixture);
    expect(off.host.load).toHaveBeenCalledTimes(1);
  });
});

describe('ocu-figure-rows (the seam Story 11.5 consumes)', () => {
  const fixtures = rowsAnswers(readContract('decisions'), readContract('strip'));

  @Component({
    imports: [FigureRowsComponent],
    template: `<ocu-figure-rows label="See the lots" [load]="load" (openChange)="changes.push($event)" />`,
  })
  class Host {
    load = vi.fn<() => Promise<Rows>>(() => Promise.resolve(structuredClone(fixtures.jobRows.data)));
    readonly changes: boolean[] = [];
  }

  beforeEach(() => {
    TestBed.configureTestingModule({ providers: [{ provide: Frame, useValue: { version: signal<string | null>('1-0') } }] });
  });

  it('with only its label, keeps the label words with aria-expanded true, draws the left-out row last with its pill and its note, and emits openChange', async () => {
    const fixture = TestBed.createComponent(Host);
    await fixture.whenStable();
    const root = element(fixture);
    const button = one(root, 'button');
    expect(text(button)).toBe('See the lots');
    expect(fixture.componentInstance.load).not.toHaveBeenCalled();
    button.click();
    await settle(fixture);
    expect(text(button)).toBe('See the lots');
    expect(button.getAttribute('aria-expanded')).toBe('true');
    const lines = all(root, 'tbody tr');
    expect(lines).toHaveLength(10);
    expect(lines.filter((line) => line.querySelector('ocu-status-pill')).map((line) => text(one(line, 'th')))).toEqual([`Gift Basket & Wrap Set${strings['figure-rows.row.left-out']}`]);
    expect(lines.at(-2)?.querySelector('ocu-status-pill')).not.toBeNull();
    expect(text(one(lines.at(-1) as HTMLElement, 'ocu-assumption-note p'))).toBe('Packaging with an expiry date may be a data error.');
    expect(fixture.componentInstance.changes).toEqual([true]);
    button.click();
    await settle(fixture);
    expect(root.querySelector('table')).toBeNull();
    expect(fixture.componentInstance.changes).toEqual([true, false]);
  });

  it('keeps the label words when the served hide words are an empty string', async () => {
    @Component({
      imports: [FigureRowsComponent],
      template: `<ocu-figure-rows label="See the lots" hideLabel="" [load]="load" />`,
    })
    class EmptyHide {
      load = (): Promise<Rows> => Promise.resolve(structuredClone(fixtures.jobRows.data));
    }
    const fixture = TestBed.createComponent(EmptyHide);
    await fixture.whenStable();
    const button = one(element(fixture), 'button');
    button.click();
    await settle(fixture);
    expect(text(button)).toBe('See the lots');
    expect(button.getAttribute('aria-expanded')).toBe('true');
  });

  it('makes a column numeric only when every filled cell of its rows is a plain decimal, judges the total row by none, and never the first column', () => {
    const view = rowsView(structuredClone(fixtures.jobRows.data));
    expect(view.columns.map((column) => column.numeric)).toEqual([false, false, true, true]);
    const wide = rowsView(structuredClone(fixtures.wide.data));
    expect(wide.columns.map((column) => column.numeric)).toEqual([false, false, false, true, true, false, false]);
    const onlyTotal = structuredClone(fixtures.decisionRows.data);
    onlyTotal.rows = onlyTotal.rows.slice(0, 1);
    expect(rowsView(onlyTotal).columns.map((column) => column.numeric)).toEqual([false, false, false]);
    const numbered = structuredClone(fixtures.decisionRows.data);
    for (const row of numbered.rows.slice(1)) row.cells[0].value = '1001';
    expect(rowsView(numbered).columns.map((column) => column.numeric)).toEqual([false, true, true]);
  });
});

describe('ocu-share-counts', () => {
  it('shows the share and the counts line side by side, with no label, as served', async () => {
    const fixture = TestBed.createComponent(ShareCountsComponent);
    fixture.componentRef.setInput('counts', { share: { text: '52.6%', value: '52.6' }, count: { text: '1,766', value: '1766' }, total: { text: '3,356', value: '3356' } });
    await fixture.whenStable();
    const root = element(fixture);
    expect(all(root, 'span').map(text)).toEqual(['52.6%', '(1,766 of 3,356)']);
    expect(one(root, '.share').classList.contains('type-body-strong')).toBe(true);
    expect(one(root, '.counts').classList.contains('type-figure')).toBe(true);
    expect(root.querySelectorAll('label, button, a')).toHaveLength(0);
  });
});

describe('ocu-in-place open on arrival', () => {
  @Component({
    imports: [InPlaceComponent],
    template: `
      <ocu-in-place id="open" closed="shell.failure.open-log" open="shell.failure.try-again" [openOnArrival]="true" [load]="loadOpen" (openChange)="changes.push($event)">
        <ng-template let-value><p class="value">{{ value }}</p></ng-template>
      </ocu-in-place>
      <ocu-in-place id="shut" closed="shell.failure.open-log" open="shell.failure.try-again" [load]="loadShut">
        <ng-template let-value><p class="value">{{ value }}</p></ng-template>
      </ocu-in-place>
    `,
  })
  class ArrivalHost {
    loadOpen = vi.fn<() => Promise<string>>().mockResolvedValue('Open value');
    loadShut = vi.fn<() => Promise<string>>().mockResolvedValue('Shut value');
    readonly changes: boolean[] = [];
  }

  it('opens and loads once at the start, closes with a press, and leaves a control without it closed and unloaded', async () => {
    const fixture = TestBed.createComponent(ArrivalHost);
    await fixture.whenStable();
    const root = fixture.nativeElement as HTMLElement;
    const control = (id: string): HTMLElement => {
      const found = root.querySelector<HTMLElement>(`#${id} button[aria-expanded]`);
      if (!found) throw new Error(`no control ${id}`);
      return found;
    };
    expect(control('open').getAttribute('aria-expanded')).toBe('true');
    expect(root.querySelector('#open .value')?.textContent).toBe('Open value');
    expect(fixture.componentInstance.loadOpen).toHaveBeenCalledTimes(1);
    expect(fixture.componentInstance.changes).toEqual([true]);
    expect(control('shut').getAttribute('aria-expanded')).toBe('false');
    expect(root.querySelector('#shut .region')).toBeNull();
    expect(fixture.componentInstance.loadShut).not.toHaveBeenCalled();
    control('open').click();
    await fixture.whenStable();
    expect(control('open').getAttribute('aria-expanded')).toBe('false');
    expect(root.querySelector('#open .region')).toBeNull();
    expect(fixture.componentInstance.loadOpen).toHaveBeenCalledTimes(1);
    expect(fixture.componentInstance.changes).toEqual([true, false]);
  });
});

describe('progress words the API serves', () => {
  @Component({
    imports: [ButtonPrimaryComponent, ButtonSecondaryComponent],
    template: `
      <ocu-button-primary id="primary" [progress]="words()">Approve</ocu-button-primary>
      <ocu-button-secondary id="secondary" [progress]="words()">Again</ocu-button-secondary>
    `,
  })
  class Host {
    words = signal<ProgressWords | null>(null);
  }

  const SERVED = 'Canceling 172 purchase order lines\u2026';

  it('shows the served words as they are in the progress line, and the later words ten seconds after, once', async () => {
    vi.useFakeTimers({ toFake: ['setTimeout', 'clearTimeout'] });
    const fixture = TestBed.createComponent(ProgressLineComponent);
    fixture.componentRef.setInput('served', SERVED);
    fixture.componentRef.setInput('later', 'press.progress.later');
    const shown = (): string => {
      fixture.detectChanges();
      return text(one(element(fixture), 'p'));
    };
    expect(shown()).toBe(SERVED);
    vi.advanceTimersByTime(9_999);
    expect(shown()).toBe(SERVED);
    vi.advanceTimersByTime(1);
    expect(shown()).toBe(strings['press.progress.later']);
    vi.advanceTimersByTime(60_000);
    expect(shown()).toBe(strings['press.progress.later']);
  });

  it('shows served words that look like a template as they are', async () => {
    const fixture = TestBed.createComponent(ProgressLineComponent);
    fixture.componentRef.setInput('served', 'Working on {name} <b>now</b>');
    await fixture.whenStable();
    expect(text(one(element(fixture), 'p'))).toBe('Working on {name} <b>now</b>');
    expect(element(fixture).querySelector('b')).toBeNull();
  });

  it('the primary button, and the secondary one, take the line\'s place with the served words, and show the button again without them', async () => {
    const fixture = TestBed.createComponent(Host);
    fixture.detectChanges();
    expect(all(element(fixture), 'ocu-progress-line')).toHaveLength(0);
    fixture.componentInstance.words.set({ served: SERVED, later: 'press.progress.later' });
    fixture.detectChanges();
    const lines = all(element(fixture), 'ocu-progress-line');
    expect(lines.map((line) => text(one(line, 'p')))).toEqual([SERVED, SERVED]);
    expect(all(element(fixture), 'button')).toHaveLength(0);
  });

  it('keeps the catalog words of an existing caller: text, params and later are unchanged', async () => {
    const fixture = TestBed.createComponent(ProgressLineComponent);
    fixture.componentRef.setInput('text', 'shell.header.as-of');
    fixture.componentRef.setInput('params', { date: WORD });
    await fixture.whenStable();
    expect(text(one(element(fixture), 'p'))).toBe(strings['shell.header.as-of'].replace('{date}', WORD));
    expect(inputsOf(ProgressLineComponent)).toEqual(['laterParams', 'later', 'params', 'served', 'text'].sort());
  });
});

describe('ocu-large-amount-step', () => {
  @Component({
    imports: [LargeAmountStepComponent, StatusPillComponent],
    template: `
      <button id="opener" type="button">Approve</button>
      @if (present()) {
        <ocu-large-amount-step [open]="open()" name="Cancel the 172 lines" amount="$343,457.50" agree="Agree to cancel 172 lines worth $343,457.50" (agreed)="agreed = agreed + 1" (wentBack)="back = back + 1">
          <ocu-status-pill pills>Job</ocu-status-pill>
        </ocu-large-amount-step>
      }
    `,
  })
  class Host {
    present = signal(true);
    open = signal(false);
    agreed = 0;
    back = 0;
  }

  const prototype = HTMLDialogElement.prototype as unknown as Record<string, unknown>;
  const keep = { showModal: prototype['showModal'], close: prototype['close'] };
  const shown = vi.fn();
  const releases: Array<ReturnType<typeof vi.fn>> = [];
  const frame = {
    pause: vi.fn(() => {
      const release = vi.fn();
      releases.push(release);
      return release;
    }),
  };

  beforeEach(() => {
    shown.mockReset();
    releases.length = 0;
    frame.pause.mockClear();
    prototype['showModal'] = function (this: HTMLDialogElement): void {
      shown();
      this.setAttribute('open', '');
    };
    prototype['close'] = function (this: HTMLDialogElement): void {
      this.removeAttribute('open');
      this.dispatchEvent(new Event('close'));
    };
    TestBed.overrideProvider(Frame, { useValue: frame });
  });

  afterEach(() => {
    prototype['showModal'] = keep.showModal;
    prototype['close'] = keep.close;
  });

  async function opened(): Promise<ComponentFixture<Host>> {
    const fixture = TestBed.createComponent(Host);
    fixture.detectChanges();
    one(element(fixture), '#opener').focus();
    fixture.componentInstance.open.set(true);
    fixture.detectChanges();
    await fixture.whenStable();
    return fixture;
  }

  const dialogOf = (fixture: ComponentFixture<Host>): HTMLDialogElement => one(element(fixture), 'dialog') as HTMLDialogElement;

  it('stays closed and holds nothing until it opens; opening shows it once as a modal and takes one hold of the frame', async () => {
    const fixture = TestBed.createComponent(Host);
    fixture.detectChanges();
    await fixture.whenStable();
    expect(dialogOf(fixture).hasAttribute('open')).toBe(false);
    expect(frame.pause).not.toHaveBeenCalled();
    fixture.componentInstance.open.set(true);
    fixture.detectChanges();
    await fixture.whenStable();
    expect(shown).toHaveBeenCalledTimes(1);
    expect(frame.pause).toHaveBeenCalledTimes(1);
    expect(dialogOf(fixture).hasAttribute('open')).toBe(true);
    expect(releases[0]).not.toHaveBeenCalled();
  });

  it('shows the projected pill (a "Job"-style status pill), the name, the amount, the rule and the two buttons in that order, the words as served', async () => {
    const fixture = await opened();
    const dialog = dialogOf(fixture);
    expect(Array.from(dialog.children).map((child) => child.className.split(' ')[0] || child.tagName.toLowerCase())).toEqual(['pills', 'name', 'amount', 'rule', 'buttons']);
    expect(text(one(dialog, '.pills ocu-status-pill'))).toBe('Job');
    expect(text(one(dialog, '.name'))).toBe('Cancel the 172 lines');
    expect(one(dialog, '.name').tagName).toBe('H2');
    expect(one(dialog, '.name').classList.contains('type-title')).toBe(true);
    expect(text(one(dialog, '.amount'))).toBe('$343,457.50');
    expect(one(dialog, '.amount').classList.contains('type-figure-lg')).toBe(true);
    expect(text(one(dialog, '.rule'))).toBe(strings['press.step.rule']);
    expect(dialog.getAttribute('aria-labelledby')).toBe(one(dialog, '.name').id);
    expect(dialog.getAttribute('aria-describedby')).toBe(`${one(dialog, '.amount').id} ${one(dialog, '.rule').id}`);
    expect(one(dialog, '.amount').id).not.toBe('');
    const buttons = all(dialog, 'button');
    expect(buttons.map(text)).toEqual([strings['press.step.back'], 'Agree to cancel 172 lines worth $343,457.50']);
    expect(buttons.every((button) => button.classList.contains('large'))).toBe(true);
  });

  it('"Go back" closes it, emits wentBack once, lets go of the hold and gives focus back to the opener', async () => {
    const fixture = await opened();
    const opener = one(element(fixture), '#opener');
    one(dialogOf(fixture), 'ocu-button-secondary button').click();
    fixture.detectChanges();
    expect(fixture.componentInstance.back).toBe(1);
    expect(fixture.componentInstance.agreed).toBe(0);
    expect(dialogOf(fixture).hasAttribute('open')).toBe(false);
    expect(releases).toHaveLength(1);
    expect(releases[0]).toHaveBeenCalledTimes(1);
    expect(document.activeElement).toBe(opener);
    one(dialogOf(fixture), 'ocu-button-secondary button').click();
    expect(fixture.componentInstance.back).toBe(1);
  });

  it('Escape (the cancel event) does what "Go back" does and is not left to the browser', async () => {
    const fixture = await opened();
    const cancel = new Event('cancel', { cancelable: true });
    dialogOf(fixture).dispatchEvent(cancel);
    fixture.detectChanges();
    expect(cancel.defaultPrevented).toBe(true);
    expect(fixture.componentInstance.back).toBe(1);
    expect(fixture.componentInstance.agreed).toBe(0);
    expect(releases[0]).toHaveBeenCalledTimes(1);
    expect(document.activeElement).toBe(one(element(fixture), '#opener'));
  });

  it('agree closes it, emits agreed once however often it is pressed, and lets go of the hold', async () => {
    const fixture = await opened();
    const agree = one(dialogOf(fixture), 'ocu-button-primary button');
    agree.click();
    agree.click();
    fixture.detectChanges();
    expect(fixture.componentInstance.agreed).toBe(1);
    expect(fixture.componentInstance.back).toBe(0);
    expect(dialogOf(fixture).hasAttribute('open')).toBe(false);
    expect(releases[0]).toHaveBeenCalledTimes(1);
  });

  it('a click on the backdrop (a click on the dialog itself) does nothing', async () => {
    const fixture = await opened();
    dialogOf(fixture).click();
    fixture.detectChanges();
    expect(fixture.componentInstance.back + fixture.componentInstance.agreed).toBe(0);
    expect(dialogOf(fixture).hasAttribute('open')).toBe(true);
    expect(releases[0]).not.toHaveBeenCalled();
  });

  it('lets go of the hold when it is closed by its caller and when it is destroyed while open', async () => {
    const closed = await opened();
    closed.componentInstance.open.set(false);
    closed.detectChanges();
    expect(releases[0]).toHaveBeenCalledTimes(1);
    expect(closed.componentInstance.back).toBe(0);
    const destroyed = await opened();
    destroyed.componentInstance.present.set(false);
    destroyed.detectChanges();
    expect(releases[1]).toHaveBeenCalledTimes(1);
    expect(frame.pause).toHaveBeenCalledTimes(2);
  });
});

describe('ChangedFigures', () => {
  const answered = (figures: ChangedFigures, ids: string[], count = true): void => figures.answered(ids.map((id) => ({ id })), { count });

  function figures(): ChangedFigures {
    vi.useFakeTimers();
    return TestBed.inject(ChangedFigures);
  }

  function status(resetNumber: number): void {
    TestBed.inject(Session).status.set({ asOf: '2026-12-11', asOfText: 'x', dataset: 'supplied', stateVersion: '1-0', data: { resetNumber } } as never);
    TestBed.tick();
  }

  it('holds the ids of the moved KPIs and whether the count is marked, and nothing before an answer', () => {
    const record = figures();
    expect([...record.kpis()]).toEqual([]);
    expect(record.count()).toBe(false);
    answered(record, ['OcuExpiredUnits']);
    expect([...record.kpis()]).toEqual(['OcuExpiredUnits']);
    expect(record.count()).toBe(true);
    answered(record, [], false);
    expect([...record.kpis()]).toEqual([]);
    expect(record.count()).toBe(false);
  });

  it('replays the fill of the count when a second answer marks the count again with no moved KPI', () => {
    const record = figures();
    answered(record, []);
    expect(record.count()).toBe(true);
    answered(record, []);
    expect(record.count()).toBe(false);
    vi.advanceTimersToNextFrame();
    expect(record.count()).toBe(false);
    vi.advanceTimersToNextFrame();
    expect(record.count()).toBe(true);
  });

  it('moves its epoch whenever an action starts', () => {
    const record = figures();
    const first = record.epoch();
    record.actionStarted();
    expect(record.epoch()).toBe(first + 1);
    record.actionStarted();
    expect(record.epoch()).toBe(first + 2);
  });

  it('clears the marks ten seconds after they were set when the next action starts at 3 seconds', () => {
    const record = figures();
    answered(record, ['OcuExpiredUnits']);
    vi.advanceTimersByTime(3_000);
    record.actionStarted();
    expect(record.count()).toBe(true);
    vi.advanceTimersByTime(6_999);
    expect([...record.kpis()]).toEqual(['OcuExpiredUnits']);
    expect(record.count()).toBe(true);
    vi.advanceTimersByTime(1);
    expect([...record.kpis()]).toEqual([]);
    expect(record.count()).toBe(false);
  });

  it('clears the marks at once when the next action starts at 12 seconds', () => {
    const record = figures();
    answered(record, ['OcuExpiredUnits']);
    vi.advanceTimersByTime(12_000);
    expect(record.count()).toBe(true);
    record.actionStarted();
    expect([...record.kpis()]).toEqual([]);
    expect(record.count()).toBe(false);
  });

  it('keeps the marks while no next action starts', () => {
    const record = figures();
    answered(record, ['OcuExpiredUnits']);
    vi.advanceTimersByTime(600_000);
    expect([...record.kpis()]).toEqual(['OcuExpiredUnits']);
    expect(record.count()).toBe(true);
  });

  it('an answer that arrives after an action started takes the marks it sets out of the pending clear', () => {
    const record = figures();
    answered(record, ['OcuExpiredUnits']);
    vi.advanceTimersByTime(3_000);
    record.actionStarted();
    vi.advanceTimersByTime(2_000);
    answered(record, ['OcuLateOrders']);
    vi.advanceTimersByTime(60_000);
    expect([...record.kpis()]).toEqual(['OcuLateOrders']);
    expect(record.count()).toBe(true);
  });

  it('takes a figure that is already marked out and puts it back two animation frames later, once drawn without it, so that its fill fades again', () => {
    const record = figures();
    answered(record, ['OcuExpiredUnits']);
    answered(record, ['OcuExpiredUnits']);
    expect([...record.kpis()]).toEqual([]);
    expect(record.count()).toBe(false);
    vi.advanceTimersByTime(0);
    vi.advanceTimersToNextFrame();
    expect([...record.kpis()]).toEqual([]);
    vi.advanceTimersToNextFrame();
    expect([...record.kpis()]).toEqual(['OcuExpiredUnits']);
    expect(record.count()).toBe(true);
  });

  it('puts a figure that is not marked yet in at once', () => {
    const record = figures();
    answered(record, ['OcuExpiredUnits'], false);
    answered(record, ['OcuLateOrders'], false);
    expect([...record.kpis()]).toEqual(['OcuLateOrders']);
  });

  it('clears the marks and moves its epoch when the reset number is a different one, and for nothing else', () => {
    const record = figures();
    status(4);
    answered(record, ['OcuExpiredUnits']);
    const epoch = record.epoch();
    status(4);
    expect(record.epoch()).toBe(epoch);
    expect(record.count()).toBe(true);
    status(9);
    expect(record.epoch()).toBe(epoch + 1);
    expect([...record.kpis()]).toEqual([]);
    expect(record.count()).toBe(false);
  });

  it('moves nothing for the first reset number it sees', () => {
    const record = figures();
    answered(record, ['OcuExpiredUnits']);
    const epoch = record.epoch();
    status(2);
    expect(record.epoch()).toBe(epoch);
    expect(record.count()).toBe(true);
  });
});

describe('ocu-in-place with no control of its own', () => {
  @Component({
    imports: [InPlaceComponent],
    template: `
      <ocu-in-place id="outer" [ownControl]="false" region="outside-region" [(expanded)]="shown" [load]="load" (openChange)="changes.push($event)">
        <ng-template let-value><p class="value">{{ value }}</p></ng-template>
      </ocu-in-place>
    `,
  })
  class Outside {
    readonly shown = signal(false);
    load = vi.fn<() => Promise<string>>().mockResolvedValue('Outside value');
    readonly changes: boolean[] = [];
  }

  beforeEach(() => {
    TestBed.configureTestingModule({ providers: [{ provide: Frame, useValue: { version: signal<string | null>('1-0') } }] });
  });

  it('draws no control, and takes the region id it was given', async () => {
    const fixture = TestBed.createComponent(Outside);
    await settle(fixture);
    const root = element(fixture);
    expect(root.querySelector('ocu-figure-link, button')).toBeNull();
    expect(root.querySelector('.region')).toBeNull();
    fixture.componentInstance.shown.set(true);
    await settle(fixture);
    expect(one(root, '.region').id).toBe('outside-region');
  });

  it('opens from outside as a press does: it loads once and draws the content, and reports the change', async () => {
    const fixture = TestBed.createComponent(Outside);
    await settle(fixture);
    fixture.componentInstance.shown.set(true);
    await settle(fixture);
    expect(fixture.componentInstance.load).toHaveBeenCalledTimes(1);
    expect(text(one(element(fixture), '.region'))).toBe('Outside value');
    expect(fixture.componentInstance.changes).toEqual([true]);
  });

  it('shows the progress line while the load is pending, closes from outside, and drops an answer that arrives after the close', async () => {
    const fixture = TestBed.createComponent(Outside);
    const pending = deferred<string>();
    fixture.componentInstance.load.mockReturnValue(pending.promise);
    await settle(fixture);
    const root = element(fixture);
    fixture.componentInstance.shown.set(true);
    await settle(fixture);
    expect(root.querySelector('.region ocu-progress-line')).not.toBeNull();
    fixture.componentInstance.shown.set(false);
    await settle(fixture);
    expect(root.querySelector('.region')).toBeNull();
    const inPlace = fixture.debugElement.query((node) => node.componentInstance instanceof InPlaceComponent).componentInstance as { answer: () => { kind: string } };
    pending.resolve('Late value');
    await settle(fixture);
    expect(root.querySelector('.region')).toBeNull();
    expect(inPlace.answer().kind).toBe('loading');
    expect(fixture.componentInstance.changes).toEqual([true, false]);
    fixture.componentInstance.load.mockResolvedValue('Second value');
    fixture.componentInstance.shown.set(true);
    await settle(fixture);
    expect(text(one(root, '.region'))).toBe('Second value');
  });

  it('with its own control (the default), still draws the figure link and generates a region id', async () => {
    @Component({
      imports: [InPlaceComponent],
      template: `<ocu-in-place closed="shell.failure.open-log" [load]="load"><ng-template let-value>{{ value }}</ng-template></ocu-in-place>`,
    })
    class Default {
      load = (): Promise<string> => Promise.resolve('Value');
    }
    const fixture = TestBed.createComponent(Default);
    await settle(fixture);
    const button = one(element(fixture), 'button[aria-expanded]');
    button.click();
    await settle(fixture);
    expect(one(element(fixture), '.region').id).toBe(button.getAttribute('aria-controls'));
    expect(one(element(fixture), '.region').id).toMatch(/^ocu-in-place-\d+$/);
  });
});

describe('ocu-figure-rows with a control of the caller', () => {
  const fixtures = rowsAnswers(readContract('decisions'), readContract('strip'));

  @Component({
    imports: [FigureRowsComponent],
    template: `<ocu-figure-rows label="See the lots" [link]="false" [bare]="bare" region="mine" [(open)]="shown" [load]="load" />`,
  })
  class Own {
    bare = false;
    readonly shown = signal(false);
    load = vi.fn<() => Promise<Rows>>(() => Promise.resolve(structuredClone(fixtures.jobRows.data)));
  }

  beforeEach(() => {
    TestBed.configureTestingModule({ providers: [{ provide: Frame, useValue: { version: signal<string | null>('1-0') } }] });
  });

  it('with link false draws no link, and the region carries the given id', async () => {
    const fixture = TestBed.createComponent(Own);
    await settle(fixture);
    const root = element(fixture);
    expect(root.querySelector('button, ocu-figure-link')).toBeNull();
    fixture.componentInstance.shown.set(true);
    await settle(fixture);
    expect(one(root, '.region').id).toBe('mine');
  });

  it('opens from outside through open: one load, the table; closes from outside', async () => {
    const fixture = TestBed.createComponent(Own);
    await settle(fixture);
    const root = element(fixture);
    fixture.componentInstance.shown.set(true);
    await settle(fixture);
    expect(fixture.componentInstance.load).toHaveBeenCalledTimes(1);
    expect(root.querySelector('table')).not.toBeNull();
    fixture.componentInstance.shown.set(false);
    await settle(fixture);
    expect(root.querySelector('table')).toBeNull();
  });

  it('with bare draws the box with the bare class and the as-of line with it; without it, neither', async () => {
    for (const bare of [true, false]) {
      const fixture = TestBed.createComponent(Own);
      fixture.componentInstance.bare = bare;
      fixture.componentInstance.shown.set(true);
      await settle(fixture);
      const root = element(fixture);
      expect(one(root, '.box').classList.contains('bare'), `bare ${bare}`).toBe(bare);
      expect(one(root, '.as-of').classList.contains('bare'), `bare ${bare}`).toBe(bare);
    }
  });

  it('with its default inputs draws its own link and a plain box', async () => {
    @Component({ imports: [FigureRowsComponent], template: `<ocu-figure-rows label="See the lots" [load]="load" />` })
    class Plain {
      load = (): Promise<Rows> => Promise.resolve(structuredClone(fixtures.jobRows.data));
    }
    const fixture = TestBed.createComponent(Plain);
    await settle(fixture);
    const root = element(fixture);
    one(root, 'button[aria-expanded]').click();
    await settle(fixture);
    expect(one(root, '.box').classList.contains('bare')).toBe(false);
    expect(one(root, 'button').getAttribute('aria-controls')).toBe(one(root, '.region').id);
  });
});
