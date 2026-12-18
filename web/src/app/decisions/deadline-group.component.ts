import { ChangeDetectionStrategy, Component, computed, input } from '@angular/core';

import { DeadlineGroup } from '../../generated/api';
import { EmptyStateComponent } from '../shell/empty-state.component';
import { IconComponent } from '../shell/icon.component';
import { TextPipe } from '../shell/text.pipe';
import { DecisionRowComponent } from './decision-row.component';

/** The group that the API names "today", the one whose heading carries the clock. */
const TODAY = 'today';

/**
 * One deadline group: its heading, with the two column labels, then its line that says nothing is due, when the API serves one, then
 * its rows. The name, the line and the rows are the API's, in its order. Only "Today" has a clock: orange, and muted while the API
 * serves its line that says nothing is due.
 */
@Component({
  selector: 'ocu-deadline-group',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [DecisionRowComponent, EmptyStateComponent, IconComponent, TextPipe],
  templateUrl: './deadline-group.component.html',
  styleUrl: './deadline-group.component.css',
})
export class DeadlineGroupComponent {
  readonly group = input.required<DeadlineGroup>();

  protected readonly clock = computed(() => this.group().id === TODAY);
  protected readonly clockEmpty = computed(() => this.group().empty != null);
}
