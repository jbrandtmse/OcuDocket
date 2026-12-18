import { ChangeDetectionStrategy, Component, input, model } from '@angular/core';

import { Instant, Row, Rows } from '../../generated/api';
import { AssumptionNoteComponent } from './assumption-note.component';
import { formatInstant } from './clock-time';
import { InPlaceComponent } from './in-place.component';
import { StatusPillComponent } from './status-pill.component';
import { TextPipe } from './text.pipe';

/** A plain decimal string: the one form of a raw value that makes its column a column of figures. */
const DECIMAL = /^-?\d+(\.\d+)?$/;

/** One table row as drawn: the served row and, for a chased row, the time its words are followed by. */
export interface RowLine {
  readonly row: Row;
  readonly chased: { readonly time: string | null } | null;
}

/** The table as drawn: for each column its heading and whether it holds figures, and the lines in the served order. */
export interface RowsView {
  readonly columns: readonly { readonly heading: string; readonly numeric: boolean }[];
  readonly lines: readonly RowLine[];
}

const views = new WeakMap<Rows, RowsView>();

/**
 * The look of a served `Rows`: nothing is sorted, summed or formatted; a column is numeric when the raw value of each of its filled
 * cells in the rows and left-out rows is a plain decimal. The first column heads each row and is never numeric.
 */
export function rowsView(rows: Rows): RowsView {
  let view = views.get(rows);
  if (view === undefined) {
    const body = rows.rows.filter((row) => row.kind !== 'total');
    view = {
      columns: rows.columns.map((heading, index) => {
        const filled = body.map((row) => row.cells[index]?.value ?? '').filter((value) => value !== '');
        return { heading, numeric: index > 0 && filled.length > 0 && filled.every((value) => DECIMAL.test(value)) };
      }),
      lines: rows.rows.map((row) => ({ row, chased: row.chasedAt === undefined ? null : { time: chasedTime(row.chasedAt) } })),
    };
    views.set(rows, view);
  }
  return view;
}

function chasedTime(instant: Instant): string | null {
  return formatInstant(instant, 'date-time');
}

/**
 * The rows behind a main number, opened in place under a link. The link says the caller's `label` and, once open, its `hideLabel`
 * (the `label` again when there is none, and only `aria-expanded` changes). The block loads the caller's `Rows`, again in place
 * whenever the state version moves while it is open, and draws the as-of line over one real table in a container: the heading
 * row, the total row first under a rule, then every row in the served order. A row is text only. A row a rule leaves out carries the
 * "Left out" pill after the words of its first cell, and a row with a note has its assumption note on a row of its own right under
 * it, at the note column's width. A chased row carries the "chased" pill and its time. `open` is whether the block is open: a press
 * of the link changes it and says so through `openChange`, and a write from outside opens or closes the block as a press does. With
 * `link` false no link is drawn and the caller's own control opens the block through `open`, naming the block by the `region` id it
 * gives; with `bare` the table stands on the caller's surface, with no box of its own.
 */
@Component({
  selector: 'ocu-figure-rows',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [AssumptionNoteComponent, InPlaceComponent, StatusPillComponent, TextPipe],
  templateUrl: './figure-rows.component.html',
  styleUrl: './figure-rows.component.css',
})
export class FigureRowsComponent {
  /** The link's words while the rows are closed, as the API serves them. */
  readonly label = input.required<string>();
  /** The link's words while the rows are open, as the API serves them; absent, the link keeps its `label`. */
  readonly hideLabel = input<string>();
  /** Reads the rows; called again on each opening and, while open, whenever the state version moves or `reloadKey` changes. */
  readonly load = input.required<() => Promise<Rows>>();
  /** Whether an open block loads again when the state version moves; a caller whose rows come with its own view turns it off. */
  readonly reloadOnVersion = input(true);
  /** A value whose change, while the block is open, loads it again in place. */
  readonly reloadKey = input<unknown>();
  /** Whether the shell's link is drawn; false when the caller's own control opens the block through `open`. */
  readonly link = input(true);
  /** The id of the block's region, for the caller's own control's `aria-controls`; absent, one is generated. */
  readonly region = input<string>();
  /** Whether the table stands on the caller's surface, with no box of its own. */
  readonly bare = input(false);
  /** Whether the rows are open; a write from outside opens or closes them as a press of the link does. */
  readonly open = model(false);

  protected view(rows: Rows): RowsView {
    return rowsView(rows);
  }
}
