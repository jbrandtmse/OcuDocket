import { ChangeDetectionStrategy, Component, computed, input, model } from '@angular/core';

import { StringKey } from '../../generated/strings';
import { IconComponent, IconName } from './icon.component';
import { TextPipe } from './text.pipe';

/**
 * A control that opens content in place: a native button in the link style that shows the caller's `closed` words and, once
 * pressed, its `open` words, at the `body-strong` size or, with `type`, at the `label` size. A state's words are the served
 * `closedText` or `openText` when the caller gives one, else the catalog key `closed` or `open`; an open state with neither (an empty
 * served text counts as none) keeps the closed words, and only `aria-expanded` tells the two apart.
 * `expanded` is the state the caller can read and write, `controls` names the region it opens.
 */
@Component({
  selector: 'ocu-figure-link',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [IconComponent, TextPipe],
  templateUrl: './figure-link.component.html',
  styleUrl: './figure-link.component.css',
})
export class FigureLinkComponent {
  readonly closed = input<StringKey>();
  readonly open = input<StringKey>();
  /** The closed words as the API serves them; they win over `closed`. */
  readonly closedText = input<string>();
  /** The open words as the API serves them; they win over `open`. */
  readonly openText = input<string>();
  readonly icon = input<IconName>();
  readonly controls = input.required<string>();
  readonly expanded = model(false);
  /** The type size of the words: `body-strong` (the link style) or `label`, the size of a definition link in a tile. */
  readonly type = input<'body-strong' | 'label'>('body-strong');

  /** The words of the state the button is in: its served text and its catalog key; the closed words when the open state has neither. */
  protected readonly words = computed(() => {
    const closed = { text: this.closedText(), key: this.closed() };
    if (!this.expanded()) return closed;
    const open = { text: this.openText(), key: this.open() };
    return open.text || open.key !== undefined ? open : closed;
  });
}
