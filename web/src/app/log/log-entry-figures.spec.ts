import { signal } from '@angular/core';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter, withHashLocation } from '@angular/router';
import { beforeEach, describe, expect, it } from 'vitest';

import { exampleOf, readContract } from '../../../tools/contract-examples.mjs';
import type { LogEntry } from '../../generated/api';
import { strings } from '../../generated/strings';
import { Frame } from '../shell/frame';
import { LogEntryComponent } from './log-entry.component';

// Tier 1 of one decision-log entry's figure lines (Story 30.19, the Planner's ruling B; Story 30.22, DW-839): each of the entry's
// `figures`, as /v1/log serves them, stands under the effect sentence in the form of an option's Effect line, "<name>: <before> ->
// <after>" (arrow written as in the catalog), with the same words for a screen reader as "from ... to ...", for an entry that names
// its decision. A job entry and a minimum-days change name none: the effect sentence already carries their figures, so they show no
// figure line, though /v1/log serves figures for them. An entry with no figures shows none either.
// Under jsdom, which applies no component stylesheet; the entries are the contract's own `newest-first` example.

const contract = readContract('log');
const newestFirst = (): LogEntry[] => exampleOf<{ data: LogEntry[] }>(contract, 'listLogEntries', 'newest-first').data;

beforeEach(() => {
  TestBed.configureTestingModule({
    providers: [provideRouter([], withHashLocation()), { provide: Frame, useValue: { version: signal<string | null>('1-0'), features: signal<readonly string[]>(['status', 'log']) } }],
  });
});

/** A done entry that names its decision (the example's third), given the figures. */
const decisionEntry = (figures: LogEntry['figures']): LogEntry => ({ ...newestFirst()[2], figures });

const words = (node: Element): string => (node.textContent ?? '').replace(/\s+/g, ' ').trim();
const all = (root: ParentNode, selector: string): HTMLElement[] => Array.from(root.querySelectorAll<HTMLElement>(selector));

function shown(entry: LogEntry): ComponentFixture<LogEntryComponent> {
  const fixture = TestBed.createComponent(LogEntryComponent);
  fixture.componentRef.setInput('entry', entry);
  fixture.detectChanges();
  return fixture;
}

describe('ocu-log-entry figures', () => {
  it('FIGURES: each served figure stands under the effect sentence as "name: before \u2192 after", in served order', () => {
    const entry = decisionEntry(newestFirst()[0].figures);
    expect(entry.figures.length).toBeGreaterThan(0);
    const host = shown(entry).nativeElement as HTMLElement;
    const lines = all(host, '.figures .shown').map(words);
    expect(lines).toEqual(entry.figures.map((line) => `${line.name}: ${line.before.text} \u2192 ${line.after.text}`));
    expect(lines).toEqual(['Minimum days: 21 days \u2192 14 days']);
    expect(all(host, '.figures .shown').every((line) => line.getAttribute('aria-hidden') === 'true')).toBe(true);
  });

  it('FIGURES: each line has the same words for a screen reader as "from ... to ..."', () => {
    const entry = decisionEntry(newestFirst()[1].figures);
    const host = shown(entry).nativeElement as HTMLElement;
    expect(all(host, '.figures .spoken').map(words)).toEqual(entry.figures.map((line) => `${line.name}: from ${line.before.text} to ${line.after.text}`));
    expect(all(host, '.figures .spoken').map(words)).toEqual(['Expired stock: from 8 lots to 1 lot']);
  });

  it('FIGURES: the figure lines stand between the effect sentence and the by-line', () => {
    const entry = decisionEntry(newestFirst()[0].figures);
    const host = shown(entry).nativeElement as HTMLElement;
    const what = host.querySelector('.what') as HTMLElement;
    expect(Array.from(what.children).map((child) => child.className.split(' ')[0])).toEqual(['head', 'choice', 'effect', 'figures', 'by', 'issue', 'links']);
    expect(words(host.querySelector('.effect') as HTMLElement)).toBe(entry.effect);
  });

  it('FIGURES: an entry with more than one figure shows one line for each, in served order', () => {
    const entry = decisionEntry([
      { name: 'First figure', before: { text: '3 lots', value: '3' }, after: { text: '2 lots', value: '2' } },
      { name: 'Second figure', before: { text: '$10.00', value: '10' }, after: { text: '$4.00', value: '4' } },
    ]);
    const host = shown(entry).nativeElement as HTMLElement;
    expect(all(host, '.figures .shown').map(words)).toEqual(['First figure: 3 lots \u2192 2 lots', 'Second figure: $10.00 \u2192 $4.00']);
    expect(all(host, '.figures .spoken').map(words)).toEqual(['First figure: from 3 lots to 2 lots', 'Second figure: from $10.00 to $4.00']);
  });

  it('FIGURES: an entry with no figures shows no figure line', () => {
    const entry = newestFirst()[2];
    expect(entry.figures).toEqual([]);
    const host = shown(entry).nativeElement as HTMLElement;
    expect(host.querySelector('.figures')).toBeNull();
    expect(host.querySelector('.shown, .spoken')).toBeNull();
    expect(Array.from((host.querySelector('.what') as HTMLElement).children).map((child) => child.className.split(' ')[0])).toEqual(['head', 'choice', 'effect', 'by', 'issue', 'links']);
  });

  it('FIGURES: a decision entry shows the figures a job entry is served, in the same form', () => {
    const served = newestFirst()[1];
    const entry = decisionEntry(served.figures);
    const host = shown(entry).nativeElement as HTMLElement;
    expect(all(host, '.figures .shown').map(words)).toEqual(['Expired stock: 8 lots \u2192 1 lot']);
    expect(all(host, '.figures .spoken').map(words)).toEqual(['Expired stock: from 8 lots to 1 lot']);
  });

  it('FIGURES: an approval entry shows the text of the committed screenshot docs/images/decision-log.png, effect then one figure line, and nothing else between', () => {
    const entry: LogEntry = {
      ...newestFirst()[2],
      title: 'Stop buying parts that are already covered',
      choice: 'Cancel the 172 lines',
      effect: 'You canceled 172 purchase order lines.',
      figures: [{ name: 'Value on order for covered parts', before: { text: '$415,894.50', value: '415894.5' }, after: { text: '$72,437.00', value: '72437' } }],
    };
    expect(entry.decision).not.toBeNull();
    const host = shown(entry).nativeElement as HTMLElement;
    const what = host.querySelector('.what') as HTMLElement;
    expect(Array.from(what.children).map((child) => child.className.split(' ')[0])).toEqual(['head', 'choice', 'effect', 'figures', 'by', 'issue', 'links']);
    expect(words(host.querySelector('.effect') as HTMLElement)).toBe('You canceled 172 purchase order lines.');
    expect(all(host, '.figures .figure')).toHaveLength(1);
    expect(all(host, '.figures .shown').map(words)).toEqual(['Value on order for covered parts: $415,894.50 \u2192 $72,437.00']);
    expect(all(host, '.figures .spoken').map(words)).toEqual(['Value on order for covered parts: from $415,894.50 to $72,437.00']);
  });

  it('FIGURES: a job entry (the Confirm) is served figures and shows no figure line, its effect sentence carrying them', () => {
    const entry = newestFirst()[1];
    expect(entry.decision).toBeNull();
    expect(entry.figures.length).toBeGreaterThan(0);
    const host = shown(entry).nativeElement as HTMLElement;
    expect(host.querySelector('.figures')).toBeNull();
    expect(host.querySelector('.shown, .spoken')).toBeNull();
    expect(Array.from((host.querySelector('.what') as HTMLElement).children).map((child) => child.className.split(' ')[0])).toEqual(['head', 'choice', 'effect', 'by', 'links']);
    expect(words(host.querySelector('.effect') as HTMLElement)).toBe(entry.effect);
  });

  it('FIGURES: a minimum-days change is served figures and shows no figure line', () => {
    const entry = newestFirst()[0];
    expect(entry.decision).toBeNull();
    expect(entry.figures.length).toBeGreaterThan(0);
    const host = shown(entry).nativeElement as HTMLElement;
    expect(host.querySelector('.figures')).toBeNull();
    expect(host.querySelector('.shown, .spoken')).toBeNull();
    expect(Array.from((host.querySelector('.what') as HTMLElement).children).map((child) => child.className.split(' ')[0])).toEqual(['head', 'choice', 'effect', 'by', 'links']);
  });
});

describe('ocu-log-entry issue line', () => {
  const lineOf = (host: HTMLElement): HTMLElement[] => all(host, '.what > .issue');
  const sentence = (issue: string): string => strings['log.entry.issue'].replace('{issue}', issue);

  it('ISSUE: a done entry that names its decision shows the sentence with its id, right after the by-line', () => {
    const entry = newestFirst()[2];
    expect(entry.decision).not.toBeNull();
    expect(typeof entry.issueUid).toBe('string');
    const host = shown(entry).nativeElement as HTMLElement;
    const lines = lineOf(host);
    expect(lines).toHaveLength(1);
    expect(words(lines[0])).toBe(sentence(entry.issueUid as string));
    expect(lines[0].previousElementSibling?.classList.contains('by')).toBe(true);
    expect(lines[0].classList.contains('type-body')).toBe(true);
  });

  it('ISSUE: the id is the full uid as served, whatever its shape', () => {
    const entry: LogEntry = { ...newestFirst()[2], issueUid: 'F83D469A-F507-11F1-97EE-52C4903992DA' };
    const host = shown(entry).nativeElement as HTMLElement;
    expect(words(lineOf(host)[0])).toBe(sentence('F83D469A-F507-11F1-97EE-52C4903992DA'));
  });

  it('ISSUE: the words are the approved ones, written out so a change to the catalog line turns this red', () => {
    const entry: LogEntry = { ...newestFirst()[2], issueUid: 'F83D469A-F507-11F1-97EE-52C4903992DA' };
    const host = shown(entry).nativeElement as HTMLElement;
    expect(words(lineOf(host)[0])).toBe('Supply Chain Orchestrator raised this decision as issue F83D469A-F507-11F1-97EE-52C4903992DA, and this Approve answered its workflow task.');
  });

  it('ISSUE: the id is plain text: no link and no control inside the line', () => {
    const entry: LogEntry = { ...newestFirst()[2], issueUid: 'F83D469A-F507-11F1-97EE-52C4903992DA' };
    const line = lineOf(shown(entry).nativeElement as HTMLElement)[0];
    expect(line.querySelector('a, button, [role="link"], [tabindex]')).toBeNull();
    expect(line.children).toHaveLength(0);
    expect(line.closest('a')).toBeNull();
  });

  it('ISSUE: a job entry and a minimum-days change serve no issue and show no line', () => {
    for (const entry of [newestFirst()[0], newestFirst()[1]]) {
      expect(entry.issueUid).toBeNull();
      expect(lineOf(shown(entry).nativeElement as HTMLElement)).toHaveLength(0);
    }
  });

  it('ISSUE: an entry that is not done shows no line, even when an id is served', () => {
    const entry: LogEntry = { ...newestFirst()[2], result: 'not-done', issueUid: 'issue-0009' };
    expect(lineOf(shown(entry).nativeElement as HTMLElement)).toHaveLength(0);
  });

  it('ISSUE: a decision entry with a null or empty id shows no line', () => {
    for (const issueUid of [null, '']) {
      const entry: LogEntry = { ...newestFirst()[2], issueUid };
      expect(lineOf(shown(entry).nativeElement as HTMLElement)).toHaveLength(0);
    }
  });
});
