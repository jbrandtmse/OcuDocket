import { ChangeDetectionStrategy, Component } from '@angular/core';

/** The sentence a container shows when it holds nothing: one body sentence in ink-muted, with no icon or illustration. */
@Component({
  selector: 'ocu-empty-state',
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './empty-state.component.html',
  styleUrl: './empty-state.component.css',
})
export class EmptyStateComponent {}
