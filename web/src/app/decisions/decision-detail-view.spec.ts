import { TestBed } from '@angular/core/testing';
import { describe, expect, it } from 'vitest';

import { Decision } from '../../generated/api';
import { areaRoutes } from '../../generated/areas';
import { strings } from '../../generated/strings';
import { GUIDE_EVENT } from '../guide/events';
import { formatInstant } from '../shell/clock-time';
import { DecisionDetailComponent } from './decision-detail.component';
import { OptionBlockComponent } from './option-block.component';
import { orderedOptions } from './option-order';
import { all, answers, api, approveButtons, blocks, deferred, frame, guide, one, open, openAt, radios, served, settle, useDecisionDetailHooks, words } from './decision-detail.spec-setup';

// Tier 1 of the opened decision's view: the route from the generated areas, the view and its states from the contract's getDecision
// examples, the order and the selection of the options, the notes beside their lines in DOM order, the read-only, chosen and failed
// looks, the reloads, and the texts as served. The shared stubs and helpers are in decision-detail.spec-setup.ts. Under jsdom, which
// applies no component stylesheet and runs no native key; how it looks and the keys on real radios are the gallery's check in Chromium
// (web/components/decision-detail.spec.ts).

const blockNames = (host: HTMLElement): string[] => blocks(host).map((block) => words(one(block, '.name')));
const optionIds = (answer: { data: Decision }): string[] => answer.data.options.map((option) => option.id);
/** The name `aria-labelledby` gives a control: the words of each element it names, joined by a space. */
const labelOf = (control: Element): string => (control.getAttribute('aria-labelledby') ?? '').split(' ').map((id) => words(one(document, `#${id}`))).join(' ');

useDecisionDetailHooks();

describe('the route', () => {
  it('is decisions/:uid with the decisions feature in the generated areas, and renders the view while the status lists the feature', async () => {
    const found = areaRoutes.filter((route) => route.path === 'decisions/:uid');
    expect(found).toHaveLength(1);
    expect(found[0].feature).toBe('decisions');
    const { host } = await open('open');
    expect(host.querySelector('ocu-decision-view')).not.toBeNull();
    expect(host.querySelector('ocu-decision-detail')).not.toBeNull();
  });

  it('matches no area route while the status lacks the feature: the home view opens with banner 3', async () => {
    frame.features.set(['kpis']);
    api.getDecision.mockImplementation(() => Promise.resolve(served('open')));
    const { host, router } = await openAt('stop-buying__all', null);
    expect(host.querySelector('ocu-decision-view')).toBeNull();
    expect(host.querySelector('ocu-decision-detail')).toBeNull();
    expect(api.getDecision).not.toHaveBeenCalled();
    expect(frame.notAvailable).toHaveBeenCalledTimes(1);
    expect(router.url).toBe('/');
  });
});

describe('opened from a row', () => {
  it('shows the back link and the title at once, then the loading line, then the decision', async () => {
    const answer = deferred<{ data: Decision }>();
    api.getDecision.mockImplementation(() => answer.promise);
    const { fixture, host } = await openAt('stop-buying__all', 'Stop buying parts that are already covered', false);
    await new Promise((done) => setTimeout(done, 0));
    fixture.detectChanges();
    expect(words(one(host, 'ocu-back-link'))).toBe(strings['shell.view.home']);
    expect(one(host, 'ocu-back-link a').getAttribute('href')).toBe('#/');
    expect(words(one(host, 'h1'))).toBe('Stop buying parts that are already covered');
    expect(words(one(host, 'ocu-progress-line'))).toContain(strings['decision-detail.view.loading']);
    expect(host.querySelector('ocu-decision-detail')).toBeNull();
    expect(api.getDecision).toHaveBeenCalledTimes(1);
    expect(api.getDecision).toHaveBeenCalledWith('stop-buying__all');
    answer.resolve(served('open'));
    await settle(fixture);
    expect(host.querySelector('ocu-progress-line')).toBeNull();
    expect(host.querySelector('ocu-decision-detail')).not.toBeNull();
    expect(words(one(host, 'h1'))).toBe('Stop buying parts that are already covered');
  });

  it('puts the focus on the title', async () => {
    const { host } = await open('open', 'Stop buying parts that are already covered');
    expect(document.activeElement).toBe(one(host, 'h1'));
  });

  it('shows the title from the history entry when the view is opened again, as on a reload', async () => {
    const answer = deferred<{ data: Decision }>();
    api.getDecision.mockImplementation(() => answer.promise);
    history.replaceState({ title: 'Kept in the entry' }, '');
    const { fixture, host } = await openAt('stop-buying__all', null, false);
    expect(words(one(host, 'h1'))).toBe('Kept in the entry');
    answer.resolve(served('open'));
    await settle(fixture);
    expect(words(one(host, 'h1'))).toBe('Stop buying parts that are already covered');
  });

  it('shows no title before the answer when nothing carried one, and the served title after it', async () => {
    const answer = deferred<{ data: Decision }>();
    api.getDecision.mockImplementation(() => answer.promise);
    history.replaceState({}, '');
    const { fixture, host } = await openAt('stop-buying__all', null, false);
    expect(words(one(host, 'h1'))).toBe('');
    answer.resolve(served('open'));
    await settle(fixture);
    expect(words(one(host, 'h1'))).toBe('Stop buying parts that are already covered');
  });
});

describe('the open decision', () => {
  it('draws the panel in order: money at risk, the deadline, each fact with its figure first, the rows link, then the options', async () => {
    const { host } = await open('open');
    const panel = one(host, 'section.panel');
    expect(panel.getAttribute('aria-label')).toBe(strings['decision-detail.panel.label']);
    const top = one(panel, '.top');
    expect(all(top, '.label, .money, .deadline').map(words)).toEqual([strings['decision-list.column.money'], '$343,457.50', strings['decision-list.column.deadline'], 'Sunday, December 13']);
    expect(one(top, '.money').classList.contains('type-figure-lg')).toBe(true);
    expect(one(top, '.deadline').classList.contains('type-figure')).toBe(true);
    const facts = all(panel, '.fact');
    expect(facts.map((fact) => all(fact, 'p').map(words))).toEqual([
      ['$415,894.50', 'Value on order for 10 parts that are already covered through Sunday, January 31, 2027: 212 purchase order lines for 57,611 units.'],
      ['If everything arrives, these parts end January at 4,906 to 10,460 units each.'],
    ]);
    expect(one(facts[0], '.figure').classList.contains('type-body-strong')).toBe(true);
    const order = Array.from(host.querySelectorAll('.top, .fact, .rows-line, .options-title, ocu-option-block')).map((node) => (node.tagName.toLowerCase() === 'ocu-option-block' ? 'option-block' : node.className.split(' ')[0]));
    expect(order).toEqual(['top', 'fact', 'fact', 'rows-line', 'options-title', 'option-block', 'option-block', 'option-block']);
    expect(words(one(host, '.options-title'))).toBe(strings['decision-detail.options.title']);
  });

  it('draws the rows link on a line of its own, as a native button with the served label, and calls nothing while it is closed', async () => {
    const { host } = await open('open');
    const line = one(host, '.rows-line');
    const button = one(line, 'button');
    expect(Array.from(line.children)).toEqual([one(line, 'ocu-figure-rows')]);
    expect(button.getAttribute('type')).toBe('button');
    expect(button.getAttribute('aria-expanded')).toBe('false');
    expect(button.getAttribute('aria-controls')).toMatch(/^ocu-in-place-/);
    expect(words(button)).toBe('See the lines');
    expect(button.classList.contains('link')).toBe(true);
    expect(line.querySelector('.region')).toBeNull();
    expect(api.getDecisionRows).not.toHaveBeenCalled();
    expect(api.getDecision).toHaveBeenCalledTimes(1);
  });

  it('puts the blocks in one native radio group, in the served order when the recommended option is served first', async () => {
    const { host } = await open('open');
    expect(blockNames(host)).toEqual(['Cancel the lines that can still be stopped', 'Defer the lines to after the horizon, so that they arrive in February', 'Keep everything on order']);
    const inputs = radios(host);
    expect(inputs).toHaveLength(3);
    expect(new Set(inputs.map((input) => input.name)).size).toBe(1);
    expect(inputs.map((input) => input.value)).toEqual(['cancel', 'defer', 'keep']);
    expect(inputs.map((input) => input.checked)).toEqual([true, false, false]);
    for (const input of inputs) expect(labelOf(input)).not.toBe('');
  });

  it('names each radio by the visible words of its block head: its pills, then the option name', async () => {
    const { host } = await open('open');
    const names = radios(host).map(labelOf);
    expect(names).toEqual([
      `${strings['decision-list.row.recommended']} Cancel the lines that can still be stopped`,
      `${strings['decision-detail.option.cautious']} Defer the lines to after the horizon, so that they arrive in February`,
      `${strings['decision-detail.option.leave-as-is']} Keep everything on order`,
    ]);
  });

  it('shows the pills, the effect with its spoken form and the reason of each option, selected or not', async () => {
    const { host } = await open('open');
    const [cancel, defer, keep] = blocks(host);
    expect(all(cancel, 'ocu-status-pill').map(words)).toEqual([strings['decision-list.row.recommended']]);
    expect(one(cancel, 'ocu-status-pill').getAttribute('data-tone')).toBe('recommended');
    expect(words(one(cancel, '.name'))).toBe('Cancel the lines that can still be stopped');
    expect(all(cancel, 'dt').map(words)).toEqual([strings['decision-detail.option.effect'], strings['decision-detail.option.reason']]);
    expect(words(one(cancel, '.shown'))).toBe('Value on order for covered parts: $415,894.50 \u2192 $72,437.00');
    expect(words(one(cancel, '.spoken'))).toBe('Value on order for covered parts: from $415,894.50 to $72,437.00');
    expect(one(cancel, '.shown').getAttribute('aria-hidden')).toBe('true');
    expect(words(one(cancel, '.reason dd'))).toBe('These parts stay covered even if the demand forecast is too high, because cover is measured against the forecast.');

    expect(all(defer, 'ocu-status-pill').map(words)).toEqual([strings['decision-detail.option.cautious']]);
    expect(one(defer, 'ocu-status-pill').getAttribute('data-tone')).toBe('neutral');
    expect(all(defer, 'dt').map(words)).toEqual([strings['decision-detail.option.effect']]);
    expect(defer.querySelector('.reason')).toBeNull();

    expect(all(keep, 'ocu-status-pill').map(words)).toEqual([strings['decision-detail.option.leave-as-is']]);
    expect(one(keep, 'ocu-status-pill').getAttribute('data-tone')).toBe('neutral');
    expect(keep.querySelector('dl')).toBeNull();
    expect(all(keep, 'ocu-assumption-note p').map(words)).toEqual(['$415,894.50 arrives for parts that are already losing stock to expiry.']);
  });

  it('draws the due-today clock before the deadline, and none on another day', async () => {
    const today = await open('dueToday');
    expect(words(one(today.host, '.deadline'))).toBe('Today, December 11');
    expect(one(today.host, '.deadline').classList.contains('today')).toBe(true);
    expect(one(today.host, '.deadline').firstElementChild?.tagName.toLowerCase()).toBe('ocu-icon');
  });

  it('draws no clock for a decision that is not due today', async () => {
    const { host } = await open('open');
    expect(host.querySelector('.deadline ocu-icon')).toBeNull();
    expect(one(host, '.deadline').classList.contains('today')).toBe(false);
  });
});

describe('the assumption notes', () => {
  it('stand next in DOM order after the line they affect, and say the served sentence', async () => {
    const { host } = await open('withNotes');
    const notes = all(host, 'ocu-assumption-note');
    expect(notes).toHaveLength(4);
    const before = notes.map((note) => note.previousElementSibling?.className.split(' ')[0] ?? '');
    expect(before).toEqual(['text', 'main', 'main', 'main']);
    expect(notes.map((note) => words(one(note, 'p')))).toEqual([
      'This rests on the demand forecast. Received goods carry no expiry date in the data.',
      'Nothing in the data says an order can be canceled, or at what cost.',
      'Nothing in the data says an order can be deferred, or at what cost. The deferred lines still arrive after Sunday, January 31, 2027.',
      '$415,894.50 arrives for parts that are already losing stock to expiry.',
    ]);
    for (const note of notes) expect(words(one(note, '.heading'))).toBe(strings['decision-detail.note.heading']);
    expect(words(notes[0].previousElementSibling as Element)).toContain('Value on order for 10 parts');
    expect(one(notes[1].previousElementSibling as Element, '.head')).toBeTruthy();
    expect(words(one(notes[1].previousElementSibling as Element, '.name'))).toBe('Cancel the lines that can still be stopped');
  });

  it('stand in the block or the row of their line, and none after the options', async () => {
    const { host } = await open('withNotes');
    expect(all(host, '.fact > ocu-assumption-note')).toHaveLength(1);
    expect(all(host, 'ocu-option-block .block > ocu-assumption-note')).toHaveLength(3);
    expect(all(host, 'fieldset.options > ocu-assumption-note, .blocks > ocu-assumption-note')).toHaveLength(0);
  });

  it('are drawn only where a note is served', async () => {
    const { host } = await open('open');
    expect(all(host, 'ocu-assumption-note')).toHaveLength(1);
    expect(all(host, '.fact ocu-assumption-note')).toHaveLength(0);
  });
});

describe('the order of the options', () => {
  it('puts the recommended option first, the served order after it and the leave-as-is option last', async () => {
    const { host } = await open('outOfOrder');
    expect(optionIds(served('outOfOrder'))).toEqual(['keep', 'defer', 'cancel']);
    expect(radios(host).map((input) => input.value)).toEqual(['cancel', 'defer', 'keep']);
    expect(radios(host).map((input) => input.checked)).toEqual([true, false, false]);
  });

  it('is a stable partition: the others keep the served order, a recommended leave-as-is option stays first, and the input is not changed', () => {
    const settled = served('settled').data.options;
    const ids = (list: readonly { id: string }[]): string[] => list.map((option) => option.id);
    expect(ids(orderedOptions(settled))).toEqual(['keep-21', 'relax-14', 'relax-7', 'relax-0']);
    const [keep, a, b, c] = settled;
    const kept = { ...keep, labels: ['leave-as-is' as const] };
    const recommended = { ...c, labels: ['recommended' as const] };
    const given = [kept, a, recommended, b];
    expect(ids(orderedOptions(given))).toEqual(['relax-0', 'relax-14', 'relax-7', 'keep-21']);
    expect(ids(given)).toEqual(['keep-21', 'relax-14', 'relax-0', 'relax-7']);
    expect(ids(orderedOptions([]))).toEqual([]);
  });
});

describe('the selection', () => {
  it('starts at the recommended option, which holds Approve, and moves Approve with the selection without a call', async () => {
    const { fixture, host } = await open('open');
    const [cancel, defer] = blocks(host);
    expect(approveButtons(host)).toHaveLength(1);
    expect(cancel.contains(approveButtons(host)[0])).toBe(true);
    expect(words(approveButtons(host)[0])).toBe(strings['decision-detail.option.approve']);
    expect(approveButtons(host)[0].classList.contains('large')).toBe(true);
    radios(host)[1].click();
    await settle(fixture);
    expect(radios(host).map((input) => input.checked)).toEqual([false, true, false]);
    expect(approveButtons(host)).toHaveLength(1);
    expect(defer.contains(approveButtons(host)[0])).toBe(true);
    expect(api.getDecision).toHaveBeenCalledTimes(1);
    expect(api.approveDecision).not.toHaveBeenCalled();
    expect(api.getDecisionRows).not.toHaveBeenCalled();
    expect(api.listDecisions).not.toHaveBeenCalled();
    expect(guide.report).toHaveBeenCalledTimes(1);
  });

  it('selects a block on a click anywhere on it, and keeps the choice across a refetch while the option is still served', async () => {
    const { fixture, host } = await open('open');
    one(blocks(host)[2], '.name').click();
    await settle(fixture);
    expect(radios(host).map((input) => input.checked)).toEqual([false, false, true]);
    expect(blocks(host)[2].contains(approveButtons(host)[0])).toBe(true);
    frame.version.set('1-1');
    await settle(fixture);
    expect(api.getDecision).toHaveBeenCalledTimes(2);
    expect(radios(host).map((input) => input.checked)).toEqual([false, false, true]);
  });

  it('falls back to the recommended option when the chosen option is no longer served', async () => {
    const { fixture, host } = await open('open');
    radios(host)[1].click();
    await settle(fixture);
    const next = served('open');
    next.data.options = next.data.options.filter((option) => option.id !== 'defer');
    api.getDecision.mockImplementation(() => Promise.resolve(structuredClone(next)));
    frame.version.set('1-1');
    await settle(fixture);
    expect(radios(host).map((input) => input.value)).toEqual(['cancel', 'keep']);
    expect(radios(host).map((input) => input.checked)).toEqual([true, false]);
  });

  it('emits approve with the option id from its Approve button, and calls nothing', async () => {
    const fixture = TestBed.createComponent(OptionBlockComponent);
    fixture.componentRef.setInput('option', served('open').data.options[0]);
    fixture.componentRef.setInput('group', 'g');
    fixture.componentRef.setInput('selected', true);
    fixture.componentRef.setInput('approvable', true);
    const pressed: string[] = [];
    const chosen: string[] = [];
    fixture.componentInstance.approve.subscribe((id) => pressed.push(id));
    fixture.componentInstance.selectedChange.subscribe((id) => chosen.push(id));
    await settle(fixture);
    one(fixture.nativeElement as HTMLElement, 'ocu-button-primary button').click();
    expect(pressed).toEqual(['cancel']);
    expect(chosen).toEqual([]);
    for (const call of Object.values(api)) expect(call).not.toHaveBeenCalled();
  });

  it('emits selectedChange once for a click on the block and once for its radio', async () => {
    const fixture = TestBed.createComponent(OptionBlockComponent);
    fixture.componentRef.setInput('option', served('open').data.options[1]);
    fixture.componentRef.setInput('group', 'g');
    fixture.componentRef.setInput('approvable', true);
    const chosen: string[] = [];
    fixture.componentInstance.selectedChange.subscribe((id) => chosen.push(id));
    await settle(fixture);
    const host = fixture.nativeElement as HTMLElement;
    one(host, '.name').click();
    expect(chosen).toEqual(['defer']);
    one(host, 'input').click();
    expect(chosen).toEqual(['defer', 'defer']);
    expect(host.querySelector('ocu-button-primary')).toBeNull();
  });
});

describe('the settled decision', () => {
  it('reads who approved it under the title, and the date and time of the approval beside it', async () => {
    const { host } = await open('settled');
    const line = one(host, '.approved-line');
    expect(words(line)).toBe('Approved by Demo visitor: Keep the 3-week rule.');
    const field = one(host, 'ocu-clock-time');
    expect(words(one(field, '.label'))).toBe(strings['decision-detail.approved.label']);
    expect(words(one(field, '.value'))).toBe(formatInstant('2026-12-11T15:20:00Z', 'date-time'));
    expect(one(host, '.approved').firstElementChild).toBe(line);
  });

  it('shows no radio, no rows link and no Approve, and marks the chosen option with Chosen before its other pills', async () => {
    const { host } = await open('settled');
    expect(radios(host)).toHaveLength(0);
    expect(host.querySelector('.rows-line')).toBeNull();
    expect(approveButtons(host)).toHaveLength(0);
    const states = blocks(host).map((block) => [block.classList.contains('read-only'), block.classList.contains('chosen'), block.classList.contains('selected')]);
    expect(states).toEqual([
      [true, true, false],
      [true, false, false],
      [true, false, false],
      [true, false, false],
    ]);
    const pills = all(blocks(host)[0], 'ocu-status-pill');
    expect(pills.map(words)).toEqual([strings['decision-detail.option.chosen'], strings['decision-list.row.recommended'], strings['decision-detail.option.cautious'], strings['decision-detail.option.leave-as-is']]);
    expect(pills.map((pill) => pill.getAttribute('data-tone'))).toEqual(['success', 'recommended', 'neutral', 'neutral']);
    expect(pills[0].querySelector('ocu-icon')).not.toBeNull();
    expect(words(one(blocks(host)[0], '.reason dd'))).toBe('OcuDocket recommends keeping 21 days.');
    expect(words(one(host, 'ocu-assumption-note p'))).toBe('Saves nothing. Shelf life left for stores: 17 days.');
  });

  it('keeps keep-21 first, because it is both recommended and leave-as-is', async () => {
    const { host } = await open('settled');
    expect(blockNames(host)[0]).toBe('Keep the 3-week rule');
  });
});

describe('the failed decision', () => {
  for (const name of ['failed', 'failedProduct'] as const) {
    it(`reads the ${name} sentence after the Failed pill under the title, as a read-only view with no block chosen`, async () => {
      const { host } = await open(name);
      const failed = one(host, '.failed');
      expect(Array.from(failed.children).map((child) => child.tagName.toLowerCase())).toEqual(['ocu-status-pill', 'p']);
      expect(words(one(failed, 'ocu-status-pill'))).toBe(strings['decision-list.pill.failed']);
      expect(one(failed, 'ocu-status-pill').getAttribute('data-tone')).toBe('warning');
      expect(words(one(failed, 'p'))).toBe(answers[name].data.failure);
      expect(host.querySelector('.approved')).toBeNull();
      expect(radios(host)).toHaveLength(0);
      expect(host.querySelector('.rows-line')).toBeNull();
      expect(approveButtons(host)).toHaveLength(0);
      expect(blocks(host).every((block) => block.classList.contains('read-only') && !block.classList.contains('chosen'))).toBe(true);
      expect(host.querySelector('ocu-status-pill[data-tone="success"]')).toBeNull();
    });
  }

  it('says the two sentences of the two causes as the contract serves them', () => {
    expect(answers.failed.data.failure).toBe('This decision failed when it was approved. It cannot be approved again before the next reset.');
    expect(answers.failedProduct.data.failure).toBe('This decision could not be made ready. It cannot be approved before the next reset.');
  });
});

describe('changes stopped', () => {
  it('reads as open and still selects, but no block holds Approve and nothing stands in its place', async () => {
    frame.changesStopped.set(true);
    const { fixture, host } = await open('open');
    expect(radios(host)).toHaveLength(3);
    expect(approveButtons(host)).toHaveLength(0);
    expect(host.querySelector('ocu-button-primary')).toBeNull();
    expect(host.querySelector('.actions')).toBeNull();
    radios(host)[2].click();
    await settle(fixture);
    expect(radios(host).map((input) => input.checked)).toEqual([false, false, true]);
    expect(approveButtons(host)).toHaveLength(0);
    expect(host.querySelector('.actions')).toBeNull();
  });

  it('brings Approve back into the selected block when changes start again', async () => {
    frame.changesStopped.set(true);
    const { fixture, host } = await open('open');
    expect(approveButtons(host)).toHaveLength(0);
    frame.changesStopped.set(false);
    await settle(fixture);
    expect(approveButtons(host)).toHaveLength(1);
  });
});

describe('changed elsewhere', () => {
  it('reloads in place, turns read-only, then failed, with no message and the focus where it was', async () => {
    const { fixture, host } = await open('open', 'Stop buying parts that are already covered');
    const title = one(host, 'h1');
    expect(document.activeElement).toBe(title);
    expect(approveButtons(host)).toHaveLength(1);
    for (const [name, version] of [['settled', '1-3'], ['failed', '1-4']] as const) {
      const next = served(name);
      next.data.uid = 'stop-buying__all';
      api.getDecision.mockImplementation(() => Promise.resolve(structuredClone(next)));
      frame.version.set(version);
      await settle(fixture);
      expect(one(host, 'h1')).toBe(title);
      expect(document.activeElement).toBe(title);
      expect(radios(host)).toHaveLength(0);
      expect(approveButtons(host)).toHaveLength(0);
      expect(host.querySelector('ocu-failure-notice')).toBeNull();
      expect(host.querySelector('ocu-result-notice')).toBeNull();
    }
    expect(host.querySelector('.failed')).not.toBeNull();
    expect(api.getDecision).toHaveBeenCalledTimes(3);
  });

  it('draws the new answer without the progress line while the reload is under way', async () => {
    const { fixture, host } = await open('open');
    const later = deferred<{ data: Decision }>();
    api.getDecision.mockImplementation(() => later.promise);
    frame.version.set('1-1');
    await settle(fixture);
    expect(host.querySelector('ocu-progress-line')).toBeNull();
    expect(radios(host)).toHaveLength(3);
    const next = served('settled');
    next.data.uid = 'stop-buying__all';
    later.resolve(next);
    await settle(fixture);
    expect(host.querySelector('ocu-progress-line')).toBeNull();
    expect(radios(host)).toHaveLength(0);
    expect(host.querySelector('.approved-line')).not.toBeNull();
  });
});

describe('the detail on its own', () => {
  it('draws the decision it is given with no view around it, so that another view can show a settled copy', async () => {
    const fixture = TestBed.createComponent(DecisionDetailComponent);
    fixture.componentRef.setInput('decision', served('settled').data);
    await settle(fixture);
    const host = fixture.nativeElement as HTMLElement;
    expect(blocks(host)).toHaveLength(4);
    expect(host.querySelector('ocu-view')).toBeNull();
    expect(host.querySelector('.approved-line')).not.toBeNull();
  });
});

// QA additions: what the first pass leaves open. Every served text stands as served (no formatting, no markup, no second fill of a
// placeholder), an option with several effects and a line with several notes keep every one in the served order, and the guide hears
// the served title, not the one the row carried.

describe('served texts (QA)', () => {
  // Text that a formatter, an HTML binding or a naive template fill would change: markup, numerals, a placeholder word, and the
  // replacement patterns of String.replace.
  const odd = {
    title: '<b>Stop</b> buying 1234.5 {title}',
    deadlineText: '12/13/26 <i>due</i> 007',
    money: '<b>$0343457.5</b> $& $$',
    figure: '1e3 % <s>x</s>',
    sentence: '<script>1</script> 0042 {sentence}',
    factNote: '<img src=x onerror=1> 3.10 {text}',
    optionName: '<u>Cancel</u> {after}',
    effectName: '{before} 07',
    before: '00.50 $$ $&',
    after: '{name} 1e3',
    reason: '<em>reason</em> 1,2,3',
    optionNote: '<mark>note</mark> $1 {text}',
    rowsLabel: '<a>the lines</a> 5',
  };

  function oddAnswer(): { data: Decision } {
    const answer = served('withNotes');
    const data = answer.data;
    data.title = odd.title;
    data.deadlineText = odd.deadlineText;
    data.moneyAtRisk.text = odd.money;
    data.facts[0].figure = { text: odd.figure, value: '1000' };
    data.facts[0].sentence = odd.sentence;
    data.facts[0].notes = [odd.factNote];
    data.options[0].name = odd.optionName;
    data.options[0].effect = [{ name: odd.effectName, before: { text: odd.before, value: '0.5' }, after: { text: odd.after, value: '1000' } }];
    data.options[0].reason = odd.reason;
    data.options[0].notes = [odd.optionNote];
    if (data.state === 'open') data.rows.label = odd.rowsLabel;
    return answer;
  }

  it('shows each served text exactly as served: no formatting, no markup read from it, no placeholder filled twice', async () => {
    const answer = oddAnswer();
    api.getDecision.mockImplementation(() => Promise.resolve(structuredClone(answer)));
    const { host } = await openAt(answer.data.uid, null);
    expect(words(one(host, 'h1'))).toBe(odd.title);
    expect(words(one(host, '.money'))).toBe(odd.money);
    expect(words(one(host, '.deadline'))).toBe(odd.deadlineText);
    expect(words(one(host, '.fact .figure'))).toBe(odd.figure);
    expect(words(one(host, '.fact .text p:not(.figure)'))).toBe(odd.sentence);
    expect(words(one(host, '.fact ocu-assumption-note p'))).toBe(odd.factNote);
    const [cancel] = blocks(host);
    expect(words(one(cancel, '.name'))).toBe(odd.optionName);
    expect(words(one(cancel, '.shown'))).toBe(`${odd.effectName}: ${odd.before} \u2192 ${odd.after}`);
    expect(words(one(cancel, '.spoken'))).toBe(`${odd.effectName}: from ${odd.before} to ${odd.after}`);
    expect(words(one(cancel, '.reason dd'))).toBe(odd.reason);
    expect(words(one(cancel, 'ocu-assumption-note p'))).toBe(odd.optionNote);
    expect(words(one(host, '.rows-line button'))).toBe(odd.rowsLabel);
    expect(host.querySelector('ocu-decision-detail b, ocu-decision-detail i, ocu-decision-detail s, ocu-decision-detail u, ocu-decision-detail em, ocu-decision-detail mark, ocu-decision-detail img, ocu-decision-detail script, .rows-line a, h1 b')).toBeNull();
  });

  it('shows the approver, the failure sentence and the chosen option as served', async () => {
    const settled = served('settled');
    if (settled.data.state !== 'settled') throw new Error('the settled example is not settled');
    settled.data.approvedBy = '<b>Ann</b> {option} 007';
    settled.data.options[0].name = 'Keep <i>21</i> {who}';
    api.getDecision.mockImplementation(() => Promise.resolve(structuredClone(settled)));
    const first = await openAt(settled.data.uid, null);
    expect(words(one(first.host, '.approved-line'))).toBe('Approved by <b>Ann</b> {option} 007: Keep <i>21</i> {who}.');
    expect(first.host.querySelector('.approved-line b, .approved-line i')).toBeNull();

    const failed = served('failed');
    if (failed.data.state !== 'failed') throw new Error('the failed example is not failed');
    failed.data.failure = '<b>Failed</b> at 09:05 {failure} $&';
    api.getDecision.mockImplementation(() => Promise.resolve(structuredClone(failed)));
    await first.router.navigateByUrl(`/decisions/${failed.data.uid}`);
    await settle(first.fixture);
    expect(words(one(first.host, '.failed p'))).toBe('<b>Failed</b> at 09:05 {failure} $&');
    expect(first.host.querySelector('.failed b')).toBeNull();
  });

  it('reports the served title to the guide, not the title the row carried', async () => {
    const answer = served('open');
    api.getDecision.mockImplementation(() => Promise.resolve(structuredClone(answer)));
    await openAt(answer.data.uid, 'The title the row carried');
    expect(guide.report).toHaveBeenCalledTimes(1);
    expect(guide.report).toHaveBeenCalledWith(GUIDE_EVENT.decisionOpen, expect.objectContaining({ title: answer.data.title }));
  });
});

describe('several effects and several notes (QA)', () => {
  it('draws one line for each effect of an option, in the served order, each with its spoken twin, under one Effect term', async () => {
    const answer = served('open');
    answer.data.options[0].effect.push({ name: 'Lines on order', before: { text: '212 lines', value: '212' }, after: { text: '40 lines', value: '40' } });
    api.getDecision.mockImplementation(() => Promise.resolve(structuredClone(answer)));
    const { host } = await openAt(answer.data.uid, null);
    const [cancel] = blocks(host);
    expect(all(cancel, 'dt').map(words)).toEqual([strings['decision-detail.option.effect'], strings['decision-detail.option.reason']]);
    expect(all(cancel, '.shown').map(words)).toEqual(['Value on order for covered parts: $415,894.50 \u2192 $72,437.00', 'Lines on order: 212 lines \u2192 40 lines']);
    expect(all(cancel, '.spoken').map(words)).toEqual(['Value on order for covered parts: from $415,894.50 to $72,437.00', 'Lines on order: from 212 lines to 40 lines']);
    expect(all(cancel, '.terms:not(.reason) dd')).toHaveLength(2);
  });

  it('stacks several notes of one fact, and of one option, in the served order, each next to the one before', async () => {
    const answer = served('withNotes');
    answer.data.facts[0].notes.push('A second sentence about the first fact.');
    answer.data.options[0].notes.push('A second sentence about the first option.');
    api.getDecision.mockImplementation(() => Promise.resolve(structuredClone(answer)));
    const { host } = await openAt(answer.data.uid, null);
    const factNotes = all(all(host, '.fact')[0], ':scope > ocu-assumption-note');
    expect(factNotes.map((note) => words(one(note, 'p')))).toEqual([answer.data.facts[0].notes[0], 'A second sentence about the first fact.']);
    expect(factNotes[0].previousElementSibling?.classList.contains('text')).toBe(true);
    expect(factNotes[1].previousElementSibling).toBe(factNotes[0]);
    const optionNotes = all(blocks(host)[0], '.block > ocu-assumption-note');
    expect(optionNotes.map((note) => words(one(note, 'p')))).toEqual([answer.data.options[0].notes[0], 'A second sentence about the first option.']);
    expect(optionNotes[0].previousElementSibling?.classList.contains('main')).toBe(true);
    expect(optionNotes[1].previousElementSibling).toBe(optionNotes[0]);
    expect(all(host, 'ocu-assumption-note')).toHaveLength(6);
  });
});

// The line that names the product's issue behind the decision: one line in the panel, after the rows and weeks lines, worded for the
// state, shown only while the decision carries an issue uid as a non-empty string, and outside the approved and failed blocks.
describe('the issue line', () => {
  const GUID = 'F83D469A-F507-11F1-97EE-52C4903992DA';
  const kinds = ['stop-buying', 'shipping-rule', 'move-suppliers', 'order-short-parts', 'short-today'];
  const lineOf = (host: HTMLElement): HTMLElement[] => all(host, 'section.panel > .issue');
  const sentence = (key: 'decision-detail.issue.open' | 'decision-detail.issue.settled' | 'decision-detail.issue.failed', issue: string): string => strings[key].replace('{issue}', issue);

  for (const kind of kinds) {
    it(`reads the open sentence with the id of an open ${kind} decision, after the rows line and before the options`, async () => {
      const answer = served('open');
      answer.data.kind = kind;
      answer.data.issueUid = `${GUID}-${kind}`;
      api.getDecision.mockImplementation(() => Promise.resolve(structuredClone(answer)));
      const { host } = await openAt(answer.data.uid, null);
      const lines = lineOf(host);
      expect(lines).toHaveLength(1);
      expect(words(lines[0])).toBe(sentence('decision-detail.issue.open', `${GUID}-${kind}`));
      expect(lines[0].classList.contains('type-body')).toBe(true);
      expect(lines[0].previousElementSibling?.classList.contains('rows-line')).toBe(true);
      expect(lines[0].parentElement?.nextElementSibling?.classList.contains('options')).toBe(true);
    });
  }

  it('comes after the rows line and the weeks line when both are served', async () => {
    const answer = served('withWeeks');
    answer.data.issueUid = GUID;
    api.getDecision.mockImplementation(() => Promise.resolve(structuredClone(answer)));
    const { host } = await openAt(answer.data.uid, null);
    const order = Array.from(host.querySelectorAll('section.panel > .rows-line, section.panel > .issue')).map((node) => node.className.split(' ')[0]);
    expect(order).toEqual(['rows-line', 'rows-line', 'issue']);
  });

  it('reads the settled sentence on a settled decision, outside the approved block', async () => {
    const { host } = await open('settled');
    const lines = lineOf(host);
    expect(lines).toHaveLength(1);
    expect(words(lines[0])).toBe(sentence('decision-detail.issue.settled', answers.settled.data.issueUid as string));
    expect(one(host, '.approved').contains(lines[0])).toBe(false);
  });

  for (const name of ['failed', 'failedProduct'] as const) {
    it(`reads the failed sentence on the ${name} decision, outside the failed block, which keeps exactly its pill and its sentence`, async () => {
      const { host } = await open(name);
      const lines = lineOf(host);
      expect(lines).toHaveLength(1);
      expect(words(lines[0])).toBe(sentence('decision-detail.issue.failed', answers[name].data.issueUid as string));
      const failed = one(host, '.failed');
      expect(failed.contains(lines[0])).toBe(false);
      expect(Array.from(failed.children).map((child) => child.tagName.toLowerCase())).toEqual(['ocu-status-pill', 'p']);
    });
  }

  for (const name of ['open', 'settled', 'failed'] as const) {
    for (const missing of [null, ''] as const) {
      it(`shows no line on the ${name} decision when its issue uid is ${JSON.stringify(missing)}`, async () => {
        const answer = served(name);
        answer.data.issueUid = missing;
        api.getDecision.mockImplementation(() => Promise.resolve(structuredClone(answer)));
        const { host } = await openAt(answer.data.uid, null);
        expect(host.querySelector('.issue')).toBeNull();
      });
    }
  }

  // The words as the Contest Planner approved them (U-297), written out here so a change to the catalog line turns this red; the other tests
  // in this block read the catalog and would follow the change.
  const wanted = {
    open: 'Supply Chain Orchestrator raised this decision as issue ' + GUID + "; its analysis holds the decision's options, and Approve answers its workflow task.",
    settled: 'Supply Chain Orchestrator raised this decision as issue ' + GUID + "; its analysis holds the decision's options, and Approve answered its workflow task.",
    failed: 'Supply Chain Orchestrator raised this decision as issue ' + GUID + '.',
  } as const;
  for (const name of ['open', 'settled', 'failed'] as const) {
    it(`reads the approved words on the ${name} decision, with the id filled in`, async () => {
      const answer = served(name);
      answer.data.issueUid = GUID;
      api.getDecision.mockImplementation(() => Promise.resolve(structuredClone(answer)));
      const { host } = await openAt(answer.data.uid, null);
      expect(words(one(host, '.issue'))).toBe(wanted[name]);
    });

    // The id is plain text: the line holds no link, and nothing around it is one.
    it(`holds the id as plain text on the ${name} decision: no link and no control in or around the line`, async () => {
      const answer = served(name);
      answer.data.issueUid = GUID;
      api.getDecision.mockImplementation(() => Promise.resolve(structuredClone(answer)));
      const { host } = await openAt(answer.data.uid, null);
      const line = one(host, '.issue');
      expect(line.querySelector('a, button, [role="link"], [tabindex]')).toBeNull();
      expect(line.children).toHaveLength(0);
      expect(line.closest('a')).toBeNull();
    });
  }

  it('shows the id as served, with no markup read from it and no placeholder filled twice', async () => {
    const answer = served('open');
    answer.data.issueUid = '<b>{issue}</b> 007';
    api.getDecision.mockImplementation(() => Promise.resolve(structuredClone(answer)));
    const { host } = await openAt(answer.data.uid, null);
    expect(words(one(host, '.issue'))).toBe(sentence('decision-detail.issue.open', '<b>{issue}</b> 007'));
    expect(host.querySelector('.issue b')).toBeNull();
  });
});
