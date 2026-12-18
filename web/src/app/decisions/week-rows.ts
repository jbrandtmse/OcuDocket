import { Rows, WeekTable } from '../../generated/api';

/**
 * The week-by-week table as rows, so that one table look draws both blocks. The first column has no served heading, so its heading
 * is empty; each week is a `row` whose first cell is its `weekText` and whose other cells are the week's own. The weeks keep their
 * served order, and nothing is sorted, summed or formatted.
 */
export function weekRows(table: WeekTable, asOfText: string): Rows {
  return {
    asOf: '',
    asOfText,
    columns: ['', ...table.columns],
    rows: table.weeks.map((week) => ({
      kind: 'row' as const,
      cells: [{ text: week.weekText, value: week.week }, ...week.cells],
      changedBy: [],
    })),
  };
}
