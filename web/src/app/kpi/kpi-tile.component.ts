import { NgComponentOutlet } from '@angular/common';
import { ChangeDetectionStrategy, Component, Type, computed, input } from '@angular/core';

import { Kpi } from '../../generated/api';
import { InPlaceComponent } from '../shell/in-place.component';
import { StatusPillComponent } from '../shell/status-pill.component';
import { TextPipe } from '../shell/text.pipe';
import { KpiDefinitionComponent } from './kpi-definition.component';

/**
 * One cell of the KPI grid: the muted name, the figure with its unit words on one line (or the rows of a KPI with several values),
 * the muted setting line, the caller's part for this KPI (and, when it has one, its body in place of the figure line and the rows), and the "Definition" control that opens the KPI's definition in place.
 * Every string is the API's or a catalog's, shown as given. `span` is the number of grid columns the tile takes. While `changed`
 * is set the figure takes the changed look and a neutral pill follows it.
 */
@Component({
  selector: 'ocu-kpi-tile',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [InPlaceComponent, KpiDefinitionComponent, NgComponentOutlet, StatusPillComponent, TextPipe],
  templateUrl: './kpi-tile.component.html',
  styleUrl: './kpi-tile.component.css',
  host: { '[style.grid-column]': '"span " + span()' },
})
export class KpiTileComponent {
  readonly kpi = input.required<Kpi>();
  readonly span = input(1);
  readonly changed = input(false);
  readonly part = input<Type<unknown>>();
  /** A component shown in place of the figure line and the rows. */
  readonly body = input<Type<unknown>>();

  protected readonly partInputs = computed(() => ({ kpi: this.kpi() }));
  protected readonly loadDefinition = (): Promise<unknown> => Promise.resolve(this.kpi().definition);
}
