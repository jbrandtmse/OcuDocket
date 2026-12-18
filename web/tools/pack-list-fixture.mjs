// The pack list the screen's tests are answered with: the contract's `with-pack-list` answer of listLogEntries with its record's
// groups and lines replaced by the measured shape of the supplied dataset (131 lines that ship and 8 that wait, interleaved in the
// order a plan serves them). Every text and figure is written out as the server serves it; nothing is computed from the lines, so a
// screen that added would disagree with the groups' revenue. Each group's count text equals its number of lines, as the server's is,
// so a screen that counted is caught only by a case that serves another count text (pack-list.spec.ts SERVED COUNTS). Test data only:
// the real lines come from a plan (Story 23.2).
import { readExample } from './contract-examples.mjs';

export const SHIP_LINES = 131;
export const WAIT_LINES = 8;

/** The place of each waiting line among the 139 lines: every 17th, from the 4th. */
const WAITING = new Set(Array.from({ length: WAIT_LINES }, (_, place) => 3 + 17 * place));

function money(cents) {
  const whole = Math.floor(cents / 100);
  const text = String(whole).replace(/\B(?=(\d{3})+(?!\d))/g, ',');
  return { text: `$${text}.${String(cents % 100).padStart(2, '0')}`, value: `${whole}.${String(cents % 100).padStart(2, '0')}` };
}

function line(place) {
  const group = WAITING.has(place) ? 'wait' : 'ship';
  return {
    group,
    store: `Store ${place + 1}`,
    basket: `B-${2001 + place}`,
    quantity: { text: String((place % 5) + 1), value: (place % 5) + 1 },
    requestedShipDate: { text: `Monday, December ${14 + (place % 7)}, 2026`, value: `2026-12-${String(14 + (place % 7)).padStart(2, '0')}` },
    units: { text: String(6 + (place % 9)), value: 6 + (place % 9) },
    revenue: money(1800 + place * 7),
    revenuePerUnit: money(150 + (place % 4)),
  };
}

/** The pack list: the seven served headings, the two groups with their served counts and revenue, and the 139 lines. */
export function packList() {
  const example = readExample('log', 'listLogEntries', 'with-pack-list');
  const { columns, groups } = example.data[0].record.packList;
  return {
    columns,
    groups: {
      ship: { ...groups.ship, count: { text: `${SHIP_LINES} lines`, value: SHIP_LINES }, revenue: { text: '$6,733.69', value: '6733.69' } },
      wait: { ...groups.wait, count: { text: `${WAIT_LINES} lines`, value: WAIT_LINES }, revenue: { text: '$279.92', value: '279.92' } },
    },
    lines: Array.from({ length: SHIP_LINES + WAIT_LINES }, (_, place) => line(place)),
  };
}

/** The envelope of the log answer with one entry whose record holds `packList()`, as a copy the caller may change. */
export function packListAnswer() {
  const answer = readExample('log', 'listLogEntries', 'with-pack-list');
  answer.data[0].record = { packList: packList() };
  return answer;
}
