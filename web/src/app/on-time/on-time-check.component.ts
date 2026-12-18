import { ChangeDetectionStrategy, Component, inject, signal } from '@angular/core';

import type { KpiDefinition, TaskCheck } from '../../generated/api';
import { type StringKey, strings } from '../../generated/strings';
import { KpiDefinitionComponent } from '../kpi/kpi-definition.component';
import { ShellApi } from '../shell/shell-api';
import { kpiTaskCheck } from '../task-check/kpi-task-check';
import { TaskCheckComponent } from '../task-check/task-check.component';

/**
 * Task check 1: what the contest asks and one row for each supplier, the README's answer beside the answer now with the API's mark,
 * and under the rows the definition of the on-time KPI, open. The check is the task 1 entry of the KPI task checks; the view reads
 * no other KPI call. The definition is the catalog's, shown once the check has answered and not while a load has failed. The guide
 * hears `task-check-loaded-1`, with the check's summary, from the task check view this one composes.
 */
@Component({
  selector: 'ocu-on-time-check',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [KpiDefinitionComponent, TaskCheckComponent],
  templateUrl: './on-time-check.component.html',
})
export class OnTimeCheckComponent {
  private readonly api = inject(ShellApi);

  protected readonly title: StringKey = 'ontime.task.title';
  protected readonly asks: StringKey = 'ontime.task.asks';
  protected readonly heading: StringKey = 'ontime.kpi.name';
  protected readonly loaded = signal(false);
  protected readonly name = strings['ontime.kpi.name'];
  protected readonly definition: KpiDefinition = {
    counted: strings['ontime.kpi.counted'],
    against: strings['ontime.kpi.against'],
    leftOut: strings['ontime.kpi.left-out'],
  };

  private requests = 0;

  /**
   * Reads task 1's check. The definition shows once a load has answered and goes again when a load fails; a load that a later one
   * has overtaken changes neither, as the task check view drops its answer and its failure.
   */
  protected readonly load = async (): Promise<TaskCheck> => {
    const request = (this.requests += 1);
    try {
      const check = await kpiTaskCheck(this.api, 1);
      if (request === this.requests) this.loaded.set(true);
      return check;
    } catch (failure) {
      if (request === this.requests) this.loaded.set(false);
      throw failure;
    }
  };
}
