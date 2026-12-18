// The answers the gallery specs stub through page.route: the task checks in every mark state and the KPI tiles of the tile spec. The
// task-check, KPI-tile and guide specs share them, so that the three stubs cannot part.

export const figure = (text: string): { text: string; value: string } => ({ text, value: text });

export interface Row {
  checked: string;
  expected?: unknown;
  now: unknown;
  mark?: string;
}

export interface Check {
  task: number;
  compared: boolean;
  notCompared?: string;
  rows: Row[];
}

export const NOT_COMPARED = 'The served text for a check that compares nothing.';
export const INSTANT_EXPECTED = '2028-03-14T17:00:00Z';
export const INSTANT_NOW = '2028-03-15T08:30:00Z';

export const matching: Row = { checked: 'North supplier', expected: figure('94.4% (287 of 304)'), now: figure('94.4% (287 of 304)'), mark: 'matches' };
export const changed: Row = { checked: 'Expired stock', expected: figure('8 lots holding 5,091 units'), now: figure('1 lot holding 1,766 units'), mark: 'changed' };
export const differing: Row = { checked: 'South supplier', expected: figure('63.7% (186 of 292)'), now: figure('61.0% (178 of 292)'), mark: 'differs' };

export const CHECK_901: Check = { task: 901, compared: true, rows: [matching, changed, differing] };
export const CHECK_902: Check = { task: 902, compared: false, notCompared: NOT_COMPARED, rows: [{ checked: 'West supplier', now: figure('90.0%') }, { checked: 'East supplier', expected: figure('1.0%'), now: figure('91.5%'), mark: 'differs' }] };
export const CHECK_LOTS: Check = { task: 2, compared: true, rows: [{ checked: 'Next-expiring lot', expected: INSTANT_EXPECTED, now: INSTANT_NOW, mark: 'matches' }] };
export const CHECK_HUMIDITY: Check = { task: 3, compared: true, rows: [matching] };

export const definition = (id: string) => ({ counted: `${id}: what is counted`, against: `${id}: the date it is read against`, leftOut: `${id}: what is left out` });

export interface KpiStub {
  id: string;
  name: string;
  figure: { text: string; value: string };
  units: string;
  setting?: string;
  rows?: unknown[];
  definition: ReturnType<typeof definition>;
}

export function tile(id: string, wide: boolean, extra: Partial<KpiStub> = {}): KpiStub {
  const rows = ['North', 'South', 'East', 'West', 'Inland', 'Coast'].map((name, at) => ({
    name: `${name} supplier`,
    value: { text: `${90 + at}.0%`, value: `0.9${at}` },
    counts: { share: { text: `${90 + at}.0%`, value: '0.9' }, count: { text: `${100 + at}`, value: '1' }, total: { text: '120', value: '1' } },
  }));
  return {
    id,
    name: `Tile ${id}`,
    figure: { text: `${1000 + id.length},234`, value: '1' },
    units: 'lots in date',
    definition: definition(id),
    ...(wide ? { rows } : {}),
    ...extra,
  };
}

/** A plan of tiles in order: true is a wide tile, which has rows. */
export const plan = (wide: boolean[], extra: Record<number, Partial<KpiStub>> = {}): KpiStub[] => wide.map((isWide, at) => tile(`K${at + 1}`, isWide, extra[at] ?? {}));

/** The humidity KPI's tile as /v1/kpis serves it (no rows; the humidity tile body shows the call's answer in its place). */
export const HUMIDITY_KPI: KpiStub = {
  id: 'OcuHumidity',
  name: 'Humidity',
  figure: { text: '87%', value: '87' },
  units: 'relative humidity',
  definition: { counted: 'Humidity: what is counted', against: 'Humidity: the time of the data', leftOut: 'Humidity: what is left out' },
};

/** The step 1 plan of seven tiles: six others, then the humidity tile last. */
export const humidityPlan = (): KpiStub[] => [...plan([false, false, false, false, true, false]), HUMIDITY_KPI];

const reading = (text: string, value: string, at: string, dataTime: string, source: string) => ({ humidity: { text, value }, at, dataTime, source });
const LIVE = reading('87%', '87', '2026-12-11T14:00:00Z', '2026-12-11T14:30:00Z', 'weather-source');
const PEAK = reading('92%', '92.5', '2026-12-11T17:00:00Z', '2026-12-11T14:30:00Z', 'weather-source');
const RECORDED = reading('64%', '64', '2026-12-05T10:00:00Z', '2026-12-05T10:00:00Z', 'recorded-sample');
const RECORDED_PEAK = reading('71%', '71.4', '2026-12-05T11:00:00Z', '2026-12-05T10:00:00Z', 'recorded-sample');

export type HumidityState = 'live' | 'stale' | 'recorded' | 'recorded-off' | 'nothing';

/** What /v1/humidity serves in each state of the tile: the live reading, the same reading stale, the recorded sample alone, the same with the live feed switched off (liveOff), nothing. */
export const humidityAnswers: Record<HumidityState, unknown> = {
  live: { live: LIVE, peak: PEAK, recorded: null, stale: false, warnings: [] },
  stale: { live: LIVE, peak: PEAK, recorded: null, stale: true, warnings: [] },
  recorded: { live: null, peak: RECORDED_PEAK, recorded: RECORDED, stale: false, warnings: [] },
  'recorded-off': { live: null, peak: RECORDED_PEAK, recorded: RECORDED, stale: false, liveOff: true, warnings: [] },
  nothing: { live: null, peak: null, recorded: null, stale: false, warnings: [] },
};
