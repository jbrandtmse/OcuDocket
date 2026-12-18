import { ChangeDetectionStrategy, Component, input } from '@angular/core';

import { TextPipe } from './text.pipe';

/**
 * One assumption: the label "Assumption note" over the served sentence, in a sunken box with a line border and a stronger left edge.
 * Its place ties it to what it affects: the caller puts it directly beside that line, in the note column, and no word of the line is
 * marked. The box fills the note column's width at most.
 */
@Component({
  selector: 'ocu-assumption-note',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [TextPipe],
  templateUrl: './assumption-note.component.html',
  styleUrl: './assumption-note.component.css',
})
export class AssumptionNoteComponent {
  /** The sentence as the API serves it. */
  readonly text = input.required<string>();
}
