import { ChangeDetectionStrategy, Component, computed, input } from '@angular/core';
import { RouterLink } from '@angular/router';

import type { LogEntry, PackList } from '../../generated/api';
import { formatInstant } from '../shell/clock-time';
import { StatusPillComponent } from '../shell/status-pill.component';
import { TextPipe } from '../shell/text.pipe';
import { PackListComponent } from './pack-list.component';

/**
 * One entry of the decision log, on a grid of two columns that falls to one where narrow. The first column holds the date and time
 * of the entry (the shell's one clock helper) over the as-of text it was made under. The second holds the result pill beside the
 * title, then the option chosen, then, in muted type, the stated effect, one line for each of the entry's `figures` in the form of an
 * option's Effect line ("name: before \u2192 after", with the same words for a screen reader as "from ... to ...") when the entry
 * names its decision and has any (a job entry and a minimum-days change name none: their effect sentence already carries the
 * figures, so they show no figure line), the by-line, then, for an entry that names its decision and its issue, the sentence that
 * names the product's issue, then the links line: "See the decision" for
 * an entry that is done and names its decision (it opens the settled decision read-only with the log as its origin, and carries the
 * entry's title so that the title shows at once), then the slot the pack list fills: empty, unless the entry's `record` holds a pack
 * list, in which case the slot holds `ocu-pack-list`, which opens in place from the list the entry already carries (no call is made),
 * and opens on arrival when `packListOpen` is true. Every sentence is shown as the API serves it.
 */
@Component({
  selector: 'ocu-log-entry',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [PackListComponent, RouterLink, StatusPillComponent, TextPipe],
  templateUrl: './log-entry.component.html',
  styleUrls: ['../decisions/spoken.css', './log-entry.component.css'],
})
export class LogEntryComponent {
  readonly entry = input.required<LogEntry>();
  /** Whether the entry's pack list is open on arrival. */
  readonly packListOpen = input(false);

  /** The entry's instant, as the shell's one formatter shows it; empty when the instant is not one. */
  protected readonly when = computed(() => formatInstant(this.entry().at, 'date-time') ?? '');
  /** The pack list the entry's record holds, as served; null when it holds none. */
  protected readonly packList = computed<PackList | null>(() => this.entry().record?.packList ?? null);
  /** Gives the list the entry already holds. */
  protected readonly loadPackList = (): Promise<PackList> => {
    const list = this.packList();
    return list === null ? Promise.reject(new Error('The entry holds no pack list.')) : Promise.resolve(list);
  };
  /** The uid of the product's issue behind the decision the entry names: only a done entry that names one has it. */
  protected readonly issue = computed<string | null>(() => {
    const entry = this.entry();
    return this.decision() !== null && typeof entry.issueUid === 'string' && entry.issueUid !== '' ? entry.issueUid : null;
  });
  /** The uid of the decision the entry links to: only a done entry that names one has it. */
  protected readonly decision = computed<string | null>(() => {
    const entry = this.entry();
    return entry.result === 'done' && typeof entry.decision === 'string' ? entry.decision : null;
  });
}
