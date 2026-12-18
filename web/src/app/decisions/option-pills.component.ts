import { ChangeDetectionStrategy, Component, computed, input } from '@angular/core';

import { Option } from '../../generated/api';
import { StringKey } from '../../generated/strings';
import { StatusPillComponent } from '../shell/status-pill.component';
import { TextPipe } from '../shell/text.pipe';

/** The pill of each label an option can carry: its tone and the catalog key of its word. */
const LABEL_PILLS: Readonly<Record<Option['labels'][number], { readonly tone: 'recommended' | 'neutral'; readonly key: StringKey }>> = {
  recommended: { tone: 'recommended', key: 'decision-list.row.recommended' },
  cautious: { tone: 'neutral', key: 'decision-detail.option.cautious' },
  'leave-as-is': { tone: 'neutral', key: 'decision-detail.option.leave-as-is' },
};

/** The id of the pill at `index` among an option's pills, for a control that `aria-labelledby` names it by. */
export function pillId(prefix: string, index: number): string {
  return `${prefix}-pill-${index}`;
}

/**
 * The pills of an option's labels, one `status-pill` each, in the order the API serves the labels. With `idPrefix` each pill has
 * an id, `pillId(idPrefix, index)`, so that a control can be named by them.
 */
@Component({
  selector: 'ocu-option-pills',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [StatusPillComponent, TextPipe],
  templateUrl: './option-pills.component.html',
  styleUrl: './option-pills.component.css',
})
export class OptionPillsComponent {
  readonly option = input.required<Option>();
  readonly idPrefix = input<string | null>(null);

  protected readonly pills = computed(() => {
    const prefix = this.idPrefix();
    return this.option().labels.map((label, index) => ({ ...LABEL_PILLS[label], id: prefix === null ? null : pillId(prefix, index) }));
  });
}
