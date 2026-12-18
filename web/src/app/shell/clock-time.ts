export type ClockForm = 'date-time' | 'time';

const INSTANT = /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d+)?Z$/;

const formatters = new Map<string, Intl.DateTimeFormat>();

function formatterFor(form: ClockForm, timeZone: string | undefined): Intl.DateTimeFormat {
  const key = `${form}|${timeZone ?? ''}`;
  let formatter = formatters.get(key);
  if (!formatter) {
    const time: Intl.DateTimeFormatOptions = { hour: 'numeric', minute: '2-digit', hourCycle: 'h12', timeZoneName: 'short' };
    const date: Intl.DateTimeFormatOptions = { weekday: 'long', month: 'long', day: 'numeric', year: 'numeric' };
    formatter = new Intl.DateTimeFormat('en-US', { ...(form === 'date-time' ? date : {}), ...time, ...(timeZone ? { timeZone } : {}) });
    formatters.set(key, formatter);
  }
  return formatter;
}

/**
 * The one place the screen formats a date or a time. An instant is ISO 8601 UTC with a `Z`; any other text, a date that does not exist, or a time zone that does not exist answers null.
 * `date-time` reads "Wednesday, November 25, 2026, 5:00 AM EST" and `time` "5:00 AM EST", in the browser's time zone unless
 * `timeZone` names one. The text is joined from the formatter's parts, with plain spaces and no " at ".
 */
export function formatInstant(instant: string, form: ClockForm, timeZone?: string): string | null {
  if (!INSTANT.test(instant)) return null;
  const at = new Date(instant);
  if (Number.isNaN(at.getTime()) || at.toISOString().slice(0, 19) !== instant.slice(0, 19)) return null;
  const part: Record<string, string> = {};
  try {
    for (const { type, value } of formatterFor(form, timeZone).formatToParts(at)) part[type] = value;
  } catch {
    return null;
  }
  const clock = `${part['hour']}:${part['minute']} ${part['dayPeriod']} ${part['timeZoneName']}`;
  return form === 'time' ? clock : `${part['weekday']}, ${part['month']} ${part['day']}, ${part['year']}, ${clock}`;
}

/**
 * The short name of a time zone at `at` in the same en-US formatter as `formatInstant`, for example "EST" in winter and "EDT" in
 * summer: the browser's zone unless `timeZone` names one, at the current moment unless `at` is given. Null when the formatter gives
 * no name or the zone does not exist.
 */
export function zoneName(timeZone?: string, at: Date = new Date()): string | null {
  try {
    const name = formatterFor('time', timeZone).formatToParts(at).find((part) => part.type === 'timeZoneName')?.value;
    return name === undefined || name === '' ? null : name;
  } catch {
    return null;
  }
}
