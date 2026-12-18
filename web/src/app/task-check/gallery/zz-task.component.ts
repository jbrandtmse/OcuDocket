import { ChangeDetectionStrategy, Component, inject } from '@angular/core';
import { ActivatedRoute } from '@angular/router';

import type { TaskCheck } from '../../../generated/api';
import type { StringKey } from '../../../generated/strings';
import { ShellApi } from '../../shell/shell-api';
import { kpiTaskCheck } from '../kpi-task-check';
import { TaskCheckComponent } from '../task-check.component';

/** The readers of a test task check by name: the three ways a real task area reads its check. */
const LOADERS: Readonly<Record<string, (api: ShellApi) => Promise<TaskCheck>>> = {
  'kpi-901': (api) => kpiTaskCheck(api, 901),
  'kpi-902': (api) => kpiTaskCheck(api, 902),
  lots: async (api) => (await api.getNextExpiringTaskCheck()).data,
  humidity: async (api) => (await api.getHumidityTaskCheck()).data.check,
};

/** A test task area's view: the route's data names the catalog keys of the title, the line and the heading, and the reader to use. */
@Component({
  selector: 'ocu-zz-task-view',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [TaskCheckComponent],
  templateUrl: './zz-task.component.html',
})
export class ZzTaskComponent {
  private readonly api = inject(ShellApi);
  private readonly data = inject(ActivatedRoute).snapshot.data;

  protected readonly title = this.data['title'] as StringKey;
  protected readonly asks = this.data['asks'] as StringKey;
  protected readonly heading = this.data['heading'] as StringKey;
  protected readonly load = (): Promise<TaskCheck> => LOADERS[this.data['loader'] as string](this.api);
}
