import { ChangeDetectionStrategy, Component, input } from '@angular/core';

import { KpiDefinition } from '../../generated/api';
import { TextPipe } from '../shell/text.pipe';

/**
 * A KPI's definition: a box with the KPI's name and three terms, each a label with the API's text. The terms stand beside their
 * text, or above it when `stacked`, in a place one column wide.
 */
@Component({
  selector: 'ocu-kpi-definition',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [TextPipe],
  templateUrl: './kpi-definition.component.html',
  styleUrl: './kpi-definition.component.css',
})
export class KpiDefinitionComponent {
  readonly name = input.required<string>();
  readonly definition = input.required<KpiDefinition>();
  readonly stacked = input(false);
}
