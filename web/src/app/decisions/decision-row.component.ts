import { ChangeDetectionStrategy, Component, computed, inject, input } from '@angular/core';
import { Router } from '@angular/router';

import { DecisionRow } from '../../generated/api';
import { Frame } from '../shell/frame';
import { IconComponent } from '../shell/icon.component';
import { NEXT_STEP_UID } from '../shell/next-step';
import { StatusPillComponent } from '../shell/status-pill.component';
import { TextPipe } from '../shell/text.pipe';

/** A uid as one address segment: the router also reads a parenthesis, which `encodeURIComponent` leaves, as a secondary outlet. */
function encodeSegment(uid: string): string {
  return encodeURIComponent(uid).replace(/[()]/g, (character) => (character === '(' ? '%28' : '%29'));
}

/**
 * One decision of the list: a native button over two lines. Line one holds the title, the deadline and the money at risk, line two
 * the recommended option's short form, which wraps and is never cut, and a chevron stands across both. All of those texts are the
 * API's. A click, Enter or Space opens the decision at `/decisions/<uid>`, with the row's title in the navigation state so that the view shows it at once. A failed decision carries the "Failed" pill before its
 * title and opens as well. The "Next step" pill shows before the title while the guide is on and the guide's marker names this row.
 * A decision due today has an orange bar down its left edge and its deadline in orange-ink.
 */
@Component({
  selector: 'ocu-decision-row',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [IconComponent, StatusPillComponent, TextPipe],
  templateUrl: './decision-row.component.html',
  styleUrl: './decision-row.component.css',
})
export class DecisionRowComponent {
  readonly row = input.required<DecisionRow>();

  private readonly router = inject(Router);
  private readonly frame = inject(Frame);
  private readonly nextStep = inject(NEXT_STEP_UID);

  protected readonly marked = computed(() => this.frame.guideOn() && this.nextStep() === this.row().uid);
  protected readonly failed = computed(() => this.row().state === 'failed');

  protected open(): void {
    void this.router.navigateByUrl(`/decisions/${encodeSegment(this.row().uid)}`, { state: { title: this.row().title } });
  }
}
