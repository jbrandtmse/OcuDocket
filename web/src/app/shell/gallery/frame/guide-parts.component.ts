import { ChangeDetectionStrategy, Component } from '@angular/core';

import { TextPipe } from '../../text.pipe';

/** A stand-in for the Guide switch that a later story provides: one control in the header. */
@Component({
  selector: 'ocu-frame-harness-switch',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [TextPipe],
  templateUrl: './guide-switch.component.html',
})
export class GuideSwitchComponent {}

/** A stand-in for the guide strip that a later story provides: a band with one control. */
@Component({
  selector: 'ocu-frame-harness-strip',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [TextPipe],
  templateUrl: './guide-strip.component.html',
  styleUrl: './guide-strip.component.css',
})
export class GuideStripComponent {}
