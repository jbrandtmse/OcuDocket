/** The columns of the KPI grid. */
export const GRID_COLUMNS = 3;

/**
 * How many of the grid's three columns each tile spans, given for each tile in order whether it is wide (two cells) or not (one),
 * and, in `full`, whether it takes a whole row. A tile that does not fit the cells left in its row starts a new row, and the tile
 * before it widens to the row's end. A full tile starts its own row (the tile before it widens to that row's end) and spans all
 * three columns; the tile after it starts a new row. The last tile widens to the end of the last row, so no cell of the grid is
 * empty. With no full tile the spans are those of the wide flags alone.
 */
export function gridSpans(wide: readonly boolean[], full: readonly boolean[] = []): number[] {
  const spans: number[] = [];
  let used = 0;
  wide.forEach((isWide, index) => {
    if (full[index] === true) {
      if (used > 0) spans[spans.length - 1] += GRID_COLUMNS - used;
      spans.push(GRID_COLUMNS);
      used = 0;
      return;
    }
    const cells = isWide ? 2 : 1;
    if (used + cells > GRID_COLUMNS) {
      spans[spans.length - 1] += GRID_COLUMNS - used;
      used = 0;
    }
    spans.push(cells);
    used += cells;
    if (used === GRID_COLUMNS) used = 0;
  });
  if (used > 0) spans[spans.length - 1] += GRID_COLUMNS - used;
  return spans;
}
