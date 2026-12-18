import { ChangeDetectionStrategy, Component, computed, input, signal } from '@angular/core';

import type { StringKey } from '../../generated/strings';
import { ButtonSecondaryComponent } from '../shell/button-secondary.component';
import { TextPipe } from '../shell/text.pipe';

/**
 * Text in a code box with a control beside it that copies the text to the clipboard. The control reads `copy`; once the clipboard
 * has taken the text it reads `copied` for as long as the box holds that text. A clipboard that refuses leaves the label as it was.
 * `tall` gives the box room for three lines.
 */
@Component({
  selector: 'ocu-copy-box',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [ButtonSecondaryComponent, TextPipe],
  templateUrl: './copy-box.component.html',
  styleUrls: ['./code-box.css', './copy-box.component.css'],
})
export class CopyBoxComponent {
  readonly text = input.required<string>();
  readonly copy = input.required<StringKey>();
  readonly copied = input.required<StringKey>();
  readonly tall = input(false);

  private readonly taken = signal<string | null>(null);

  protected readonly done = computed(() => this.taken() === this.text());

  protected async press(): Promise<void> {
    try {
      const text = this.text();
      await navigator.clipboard.writeText(text);
      this.taken.set(text);
    } catch {
      // The label stays as it was.
    }
  }
}
