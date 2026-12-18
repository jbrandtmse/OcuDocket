import { ChangeDetectionStrategy, Component, inject, signal } from '@angular/core';

import type { KpiDefinition, TaskCheck } from '../../generated/api';
import { type StringKey, strings } from '../../generated/strings';
import { KpiDefinitionComponent } from '../kpi/kpi-definition.component';
import { IconComponent } from '../shell/icon.component';
import { InPlaceComponent } from '../shell/in-place.component';
import { ShellApi } from '../shell/shell-api';
import { TextPipe, fill } from '../shell/text.pipe';
import { kpiTaskCheck } from '../task-check/kpi-task-check';
import { TaskCheckComponent } from '../task-check/task-check.component';
import { dashboardAddress } from './area';

/** What a row's "Definition" opens: the call that gives the KPI's definition to the control. */
interface RowDefinition {
  readonly load: () => Promise<KpiDefinition>;
}

/**
 * Task check 4: what the contest asks and one row for each warehouse KPI, the README's answer beside the answer now with the API's
 * mark, and on each row a "Definition" that opens the KPI's definition in place; the definition of the late sales orders is open
 * on arrival. Under the rows stand the link that opens the dashboard in a new tab and the muted line about it: the line says that this
 * screen checks the figures against the README only when the API compared them (on other data it did not). The check is the
 * task 4 entry of the KPI task checks and the definitions come from the KPI list, both read together: a failure of either is a
 * failed load. A row whose name no KPI of the list has gets no definition. The guide hears `task-check-loaded-4`, with the check's
 * summary, from the task check view this one composes.
 */
@Component({
  selector: 'ocu-warehouse-check',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [IconComponent, InPlaceComponent, KpiDefinitionComponent, TaskCheckComponent, TextPipe],
  templateUrl: './warehouse-check.component.html',
  styleUrl: './warehouse-check.component.css',
})
export class WarehouseCheckComponent {
  private readonly api = inject(ShellApi);

  protected readonly title: StringKey = 'warehouse.task.title';
  protected readonly asks: StringKey = 'warehouse.task.asks';
  protected readonly heading: StringKey = 'kpis.grid.heading';
  protected readonly loaded = signal(false);
  /** Whether the API compared the check with the README's answers: the line says this screen checks them only when it did. */
  protected readonly compared = signal(false);
  protected readonly definitions = signal<ReadonlyMap<string, RowDefinition>>(new Map());
  protected readonly openName = strings['warehouse.late.name'];
  protected readonly address = dashboardAddress();
  protected readonly link = fill(strings['warehouse.task.dashboard'], { name: strings['calls.dashboard.name'] });

  private requests = 0;

  /**
   * Reads task 4's check and the KPI list together. The definitions and the lines under the rows show once a load has answered
   * and go again when a load fails; a load that a later one has overtaken changes neither.
   */
  protected readonly load = async (): Promise<TaskCheck> => {
    const request = (this.requests += 1);
    try {
      const [check, kpis] = await Promise.all([kpiTaskCheck(this.api, 4), this.api.listKpis()]);
      if (request === this.requests) {
        this.definitions.set(new Map(kpis.data.map((kpi) => [kpi.name, { load: () => Promise.resolve(kpi.definition) }])));
        this.compared.set(check.compared);
        this.loaded.set(true);
      }
      return check;
    } catch (failure) {
      if (request === this.requests) {
        this.definitions.set(new Map());
        this.compared.set(false);
        this.loaded.set(false);
      }
      throw failure;
    }
  };
}
