import { ChangeDetectionStrategy, Component, inject } from '@angular/core';

import type { PackList } from '../../../generated/api';
import { ShellApi } from '../../shell/shell-api';
import { TextPipe } from '../../shell/text.pipe';
import { ViewComponent } from '../../shell/view.component';
import { PackListComponent } from '../pack-list.component';

/**
 * Test host of the gallery build: the pack list of the first log entry that holds one, in a container of 64 rem, wide enough for the
 * seven columns, so that the table layout can be checked where the log's own column is too narrow for it. It takes the list from the
 * log answer the page's API gives and makes no other call.
 */
@Component({
  selector: 'ocu-pack-list-wide-host',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [PackListComponent, TextPipe, ViewComponent],
  templateUrl: './pack-list-wide-host.component.html',
  styleUrl: './pack-list-wide-host.component.css',
})
export class PackListWideHostComponent {
  private readonly api = inject(ShellApi);

  protected readonly load = async (): Promise<PackList> => {
    const entry = (await this.api.listLogEntries()).data.find((one) => one.record?.packList != null);
    if (entry?.record?.packList == null) throw new Error('The log holds no pack list.');
    return entry.record.packList;
  };
}
