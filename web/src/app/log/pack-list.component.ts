import { ChangeDetectionStrategy, Component, input } from '@angular/core';

import type { PackColumns, PackLine, PackList } from '../../generated/api';
import { InPlaceComponent } from '../shell/in-place.component';
import { TextPipe } from '../shell/text.pipe';

/** The seven columns of a line, in the order they stand, with whether the column holds a count or money (right-aligned). */
const COLUMNS: ReadonlyArray<{ readonly key: keyof PackColumns; readonly numeric: boolean }> = [
  { key: 'store', numeric: false },
  { key: 'basket', numeric: false },
  { key: 'quantity', numeric: true },
  { key: 'requestedShipDate', numeric: false },
  { key: 'units', numeric: true },
  { key: 'revenue', numeric: true },
  { key: 'revenuePerUnit', numeric: true },
];

/** The groups, in the order they stand. */
const GROUPS = ['ship', 'wait'] as const;

/**
 * The pack list of a log entry, opened in place under its control "See the pack list" (the shell's `ocu-in-place`, which owns the
 * control, the "Loading..." line and the failure notice with "Try again"). `load` gives the served pack list. The content is one
 * container with one table: a head row of the seven served column headings, then for each group, ship first, a heading row (the
 * served name with a colon in body-strong, then its count and its revenue in muted type) and that group's lines in served order,
 * each cell as served; after the table, the line that says the list is a plan. The groups are told apart by their words only. Where
 * the container is narrower than the seven columns need, the head row is not shown and each line stacks: its store first in
 * body-strong, then every other cell after its heading as a label; a cell whose served text is empty is marked `empty` and is not
 * drawn there (the wide table and print leave it blank). Every text is shown as the API serves it; the component formats
 * no number or date, adds no amount, and sets no HTML.
 */
@Component({
  selector: 'ocu-pack-list',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [InPlaceComponent, TextPipe],
  templateUrl: './pack-list.component.html',
  styleUrl: './pack-list.component.css',
})
export class PackListComponent {
  /** Gives the served pack list; called each time the list opens. */
  readonly load = input.required<() => Promise<PackList>>();
  /** Whether the list is open on arrival. */
  readonly openOnArrival = input(false);

  protected readonly columns = COLUMNS;
  protected readonly groups = GROUPS;

  /** The lines of the group, in the order served. */
  protected linesOf(list: PackList, group: (typeof GROUPS)[number]): PackLine[] {
    return list.lines.filter((line) => line.group === group);
  }

  /** The text of one cell of a line, as served. */
  protected cellText(line: PackLine, key: keyof PackColumns): string {
    const cell = line[key];
    return typeof cell === 'string' ? cell : cell.text;
  }
}
