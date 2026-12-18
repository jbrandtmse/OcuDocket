import { ChangeDetectionStrategy, Component, computed, inject } from '@angular/core';

import { StringKey } from '../../generated/strings';
import { Frame } from '../shell/frame';
import { TextPipe } from '../shell/text.pipe';
import { Guide } from './guide-state';

/**
 * The header's Guide switch: the word "Guide", a track with a knob, and the state in words. A native button with the switch role.
 * On is an action track with the knob at the right, off a line-strong track with the knob at the left. It sets the one
 * `Frame.guideOn`, as "Hide guide" in the strip does.
 */
@Component({
  selector: 'ocu-guide-switch',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [TextPipe],
  templateUrl: './guide-switch.component.html',
  styleUrl: './guide-switch.component.css',
})
export class GuideSwitchComponent {
  private readonly frame = inject(Frame);
  private readonly guide = inject(Guide);

  protected readonly on = this.frame.guideOn;
  protected readonly stateWords = computed<StringKey>(() => (this.on() ? 'guide.switch.on' : 'guide.switch.off'));

  protected toggle(): void {
    this.guide.setOn(!this.on());
  }
}
