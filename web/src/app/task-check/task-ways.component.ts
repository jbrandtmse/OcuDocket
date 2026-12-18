import { ChangeDetectionStrategy, Component, computed, inject } from '@angular/core';
import { RouterLink } from '@angular/router';

import { GUIDE_STEPS, taskSteps } from '../guide/steps';
import { Frame } from '../shell/frame';
import { IconComponent } from '../shell/icon.component';
import { TextPipe } from '../shell/text.pipe';

/**
 * The home view's four ways into the tasks: a heading and one link for each step of the guide's strip (well formed, its area's
 * feature listed) that declares a task and a view to open, in step order, in two columns. With no such step it renders nothing, not
 * even the heading. The home view drops the slot while the guide is hidden.
 */
@Component({
  selector: 'ocu-task-ways',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [IconComponent, RouterLink, TextPipe],
  templateUrl: './task-ways.component.html',
  styleUrls: ['./way.css', './task-ways.component.css'],
})
export class TaskWaysComponent {
  private readonly frame = inject(Frame);
  private readonly steps = inject(GUIDE_STEPS);

  protected readonly ways = computed(() => taskSteps(this.steps, this.frame.features()));
}
