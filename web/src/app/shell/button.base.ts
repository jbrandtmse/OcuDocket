import { Directive, input, output } from '@angular/core';

import { ProgressWords } from './progress-line.component';

export type ButtonType = 'button' | 'submit' | 'reset';

/**
 * What both buttons share: a native button of the caller's `type` that emits `press`, and the progress line that takes its place
 * once the caller's press handler sets `progress`.
 */
@Directive()
export abstract class ButtonBase {
  readonly type = input<ButtonType>('button');
  readonly large = input(false);
  readonly progress = input<ProgressWords | null>(null);
  readonly press = output<void>();
}
