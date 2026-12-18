// The reader of the contract's examples: the fixtures that the screen's tests answer the API with. An example is read at test time
// from contract/<file>.json, never generated into the build (AD-18 fixes five generators), so a test names the operation and the
// example it wants and gets a copy it may change. `decisionLists`, `decisionAnswers`, `rowsAnswers`, `pressAnswers`, `confirmAnswers` and `stripAnswers` add the lists, the opened decisions
// and the rows of the states that the contract does not draw as examples; each is a spread of the contract's own example, and
// `schemaProblems` checks any fixture against its schema.
import fs from 'node:fs';
import path from 'node:path';

import { repositoryRoot } from './common.mjs';

const JSON_TYPE = 'application/json';

/** The envelope of the example `name` of the answer `status` of the operation `operationId`, as a copy. Throws when there is none. */
export function exampleOf(contractJson, operationId, name, status = '200') {
  for (const methods of Object.values(contractJson.paths ?? {})) {
    for (const operation of Object.values(methods)) {
      if (operation?.operationId !== operationId) continue;
      const example = operation.responses?.[status]?.content?.[JSON_TYPE]?.examples?.[name];
      if (example === undefined) throw new Error(`${operationId} has no example "${name}" in its ${status} answer`);
      return structuredClone(example.value);
    }
  }
  throw new Error(`no operation ${operationId}`);
}

/** The contract file contract/<file>.json, parsed. `webDir` is the web folder (default: the working directory). */
export function readContract(file, webDir = process.cwd()) {
  return JSON.parse(fs.readFileSync(path.join(repositoryRoot(webDir), 'contract', `${file}.json`), 'utf8'));
}

/** The example of an operation of contract/<file>.json. */
export function readExample(file, operationId, name, status = '200', webDir = process.cwd()) {
  return exampleOf(readContract(file, webDir), operationId, name, status);
}

/** One open row of the decision list as the API serves it. */
function decisionRow(uid, title, deadline, deadlineText, dueToday, money, value, recommended, state = 'open') {
  return { uid, state, title, deadline, deadlineText, dueToday, moneyAtRisk: { text: money, value }, recommended };
}

/**
 * The lists of the decision list's states. `mustShip` and `noneLeft` are the contract's examples, verbatim. The others are spreads of
 * `mustShip`: `fullPlan` (five decisions, one due today), `withFailed` (two rows, one failed, counted as one), `withLater` (a "Later"
 * group after "This week") and `oneDecision`. Their texts are UX-DR67 and UX-DR150's and the width table of DESIGN.md's. Each list is a
 * copy of its own: no two lists share an object, so a test may change one and leave the others as they are.
 */
export function decisionLists(contractJson) {
  const mustShip = exampleOf(contractJson, 'listDecisions', 'fresh-must-ship');
  const noneLeft = exampleOf(contractJson, 'listDecisions', 'none-left');
  const [today, thisWeek] = mustShip.data.groups;
  const [stopBuying, shippingRule] = thisWeek.decisions;
  const candyCanes = decisionRow('short-today__candy-canes', 'Candy canes are short today', '2026-12-11', 'Today, December 11', true, '$499.90', '499.90', 'Pack first the orders that earn the most per candy cane: 131 lines ship, 8 wait');
  const orderShort = decisionRow('order-short-parts__all', 'Order the parts that will run short', '2026-12-14', 'Monday, December 14', false, '$145,311.08', '145311.08', 'Order the full shortfall: $55,322.50');
  const moveSuppliers = decisionRow('move-suppliers__all', 'Move orders away from unreliable suppliers', '2026-12-12', 'Saturday, December 12', false, '$131,166.50', '131166.50', 'Move 12 lines: $8,233.00');
  const later = decisionRow('order-short-parts__later', 'Order the parts that will run short', '2026-12-21', 'Monday, December 21', false, '$145,311.08', '145311.08', 'Order the full shortfall: $55,322.50');
  const listed = (count, countText, groups, stateVersion = mustShip.stateVersion) => ({
    ...mustShip,
    stateVersion,
    data: { count: { text: countText, value: count }, noneLeft: null, groups },
  });
  const week = (decisions) => ({ ...thisWeek, decisions });
  const nothingToday = (line) => ({ ...today, empty: line });
  const lists = {
    mustShip,
    noneLeft,
    fullPlan: listed('5', '5 decisions', [{ id: 'today', name: today.name, decisions: [candyCanes] }, week([stopBuying, orderShort, moveSuppliers, shippingRule])]),
    withFailed: listed('1', '1 decision', [nothingToday('Nothing is due today. 1 decision is due this week.'), week([{ ...stopBuying, state: 'failed' }, shippingRule])]),
    withLater: listed('3', '3 decisions', [today, week([stopBuying, shippingRule]), { id: 'later', name: 'Later', decisions: [later] }]),
    oneDecision: listed('1', '1 decision', [nothingToday('Nothing is due today. 1 decision is due this week.'), week([stopBuying])]),
  };
  return Object.fromEntries(Object.entries(lists).map(([name, list]) => [name, structuredClone(list)]));
}

/**
 * The answers of one opened decision, in each state the screen draws. `open`, `settled` and `failed` are the `getDecision` examples,
 * verbatim. The others are spreads of them: `withNotes` (the assumption notes of the Decision mockup on the first fact and on the
 * options that cancel and defer), `dueToday` (due today, "Today, December 11"), `failedProduct` (a decision the product did not make
 * ready), `outOfOrder` (the options served as keep, defer, cancel), `withoutHide` (the rows link without its hide words), `withWeeks`
 * (a three-column, four-week table with its link words) and `withShare` (a third fact with a share and its two counts). Each answer
 * is a copy of its own: no two share an object.
 */
export function decisionAnswers(contractJson) {
  const open = exampleOf(contractJson, 'getDecision', 'open');
  const settled = exampleOf(contractJson, 'getDecision', 'settled');
  const failed = exampleOf(contractJson, 'getDecision', 'failed');
  const [cancel, defer, keep] = open.data.options;
  const [firstFact, ...otherFacts] = open.data.facts;
  const withData = (answer, data) => ({ ...answer, data: { ...answer.data, ...data } });
  const answers = {
    open,
    settled,
    failed,
    withNotes: withData(open, {
      facts: [{ ...firstFact, notes: ['This rests on the demand forecast. Received goods carry no expiry date in the data.'] }, ...otherFacts],
      options: [
        { ...cancel, notes: ['Nothing in the data says an order can be canceled, or at what cost.'] },
        { ...defer, notes: ['Nothing in the data says an order can be deferred, or at what cost. The deferred lines still arrive after Sunday, January 31, 2027.'] },
        keep,
      ],
    }),
    dueToday: withData(open, { deadline: '2026-12-11', deadlineText: 'Today, December 11', dueToday: true }),
    failedProduct: withData(failed, { cause: 'product', failure: 'This decision could not be made ready. It cannot be approved before the next reset.' }),
    outOfOrder: withData(open, { options: [keep, defer, cancel] }),
    withoutHide: withData(open, { rows: { label: open.data.rows.label, path: open.data.rows.path } }),
    withWeeks: withData(open, {
      weeks: {
        label: 'See supply against need by week',
        hideLabel: 'Hide supply against need by week',
        columns: ['Supply', 'Need', 'Short by'],
        weeks: [
          ['2026-12-14', 'Monday, December 14, 2026', '1,200 units', '1,500 units', '300 units', '1200', '1500', '300'],
          ['2026-12-21', 'Monday, December 21, 2026', '900 units', '1,400 units', '500 units', '900', '1400', '500'],
          ['2026-12-28', 'Monday, December 28, 2026', '1,000 units', '1,000 units', '0 units', '1000', '1000', '0'],
          ['2027-01-04', 'Monday, January 4, 2027', '800 units', '1,300 units', '500 units', '800', '1300', '500'],
        ].map(([week, weekText, supply, need, short, supplyValue, needValue, shortValue]) => ({
          week,
          weekText,
          cells: [
            { text: supply, value: supplyValue },
            { text: need, value: needValue },
            { text: short, value: shortValue },
          ],
        })),
      },
    }),
    withShare: withData(open, {
      facts: [
        ...open.data.facts,
        {
          sentence: 'Lines on order that are for parts already covered.',
          counts: { share: { text: '52.6%', value: '52.6' }, count: { text: '1,766', value: '1766' }, total: { text: '3,356', value: '3356' } },
          notes: [],
        },
      ],
    }),
  };
  return Object.fromEntries(Object.entries(answers).map(([name, answer]) => [name, structuredClone(answer)]));
}

/**
 * The answers of the rows calls, in each state the screen draws. `decisionRows` is `getDecisionRows`' `stop-buying` example and
 * `jobRows` is `getJobRows`' `expired-stock` example (from strip.json), both verbatim. The others are spreads of them: `rowNote`
 * (`decisionRows` with a note on its first ordinary row), `chased` (`jobRows` with the time one row was chased) and `wide` (seven
 * columns of long texts). Each answer is a copy of its own: no two share an object.
 */
export function rowsAnswers(decisionsJson, stripJson) {
  const decisionRows = exampleOf(decisionsJson, 'getDecisionRows', 'stop-buying');
  const jobRows = exampleOf(stripJson, 'getJobRows', 'expired-stock');
  const withRow = (answer, change) => {
    const copy = structuredClone(answer);
    const index = copy.data.rows.findIndex((row) => row.kind === 'row');
    copy.data.rows[index] = { ...copy.data.rows[index], ...change };
    return copy;
  };
  const longText = 'Hand-packed seasonal assortment of chocolate-dipped pretzel rods, caramel popcorn tins and peppermint bark';
  const cell = (text, value) => ({ text, value });
  const wideRow = (kind, name) => ({
    kind,
    cells: [cell(name, name), cell(`${longText}.`, 'long'), cell('Warehouse Row 14, Bay 3, Upper Level East', 'east'), cell('1,200 units', '1200'), cell('$12,345.67', '12345.67'), cell('Saturday, November 21, 2026', '2026-11-21'), cell('Reorder after the January count', 'reorder')],
    changedBy: [],
  });
  const wide = {
    ...structuredClone(decisionRows),
    data: {
      asOf: decisionRows.data.asOf,
      asOfText: decisionRows.data.asOfText,
      columns: ['Part', 'Description', 'Location', 'Units', 'Value', 'Expired on', 'Next step'],
      rows: [
        { kind: 'total', cells: [cell('172 lines', '172'), cell('', ''), cell('', ''), cell('48,640 units', '48640'), cell('$343,457.50', '343457.50'), cell('', ''), cell('', '')], changedBy: [] },
        wideRow('row', 'Peppermint Bark Assortment'),
        wideRow('row', 'Hot Cocoa Mix Gift Tin'),
        { ...wideRow('left-out', 'Gift Basket & Wrap Set'), note: 'Packaging with an expiry date may be a data error.' },
      ],
    },
  };
  const answers = {
    decisionRows,
    jobRows,
    rowNote: withRow(decisionRows, { note: 'The unit count rests on the purchase orders as entered.' }),
    chased: withRow(jobRows, { chasedAt: '2026-12-10T15:20:00Z' }),
    wide,
  };
  return Object.fromEntries(Object.entries(answers).map(([name, answer]) => [name, structuredClone(answer)]));
}

/**
 * The answers of an Approve, each a copy of its own. `applied` is the `approveDecision` example, verbatim. The others are spreads of
 * it: `recorded` (a choice that changed nothing, with no effect line), `withMoved` (applied, and it moved the KPI `OcuExpiredUnits`)
 * and `failed` (the outcome `failed`, with the sentence of a failure and nothing moved). The error bodies `refused` (`not-open`),
 * `notReady` (`not-ready`), `stopped` (`changes-stopped`), `noOutcome` (`no-outcome`) and `gone` (`not-found`) are the common Error shape with the catalog's
 * message of their code, and `errorStatus` is the HTTP status each is answered with.
 */
export function pressAnswers(decisionsJson) {
  const applied = exampleOf(decisionsJson, 'approveDecision', 'applied');
  const withData = (change) => ({ ...applied, data: { ...applied.data, ...change } });
  const error = (code, message) => ({ code, message });
  const answers = {
    applied,
    recorded: withData({ sentence: 'You kept the 3-week rule. Nothing was changed.', effect: [] }),
    withMoved: withData({ moved: [{ id: 'OcuExpiredUnits', figure: { text: '1,766 units', value: '1766' } }] }),
    failed: withData({ outcome: 'failed', sentence: 'The action failed. Nothing was changed.', effect: [], moved: [], remaining: '' }),
    refused: error('not-open', 'Not applied. Something changed before your press arrived, so your press changed nothing. This screen is up to date now.'),
    notReady: error('not-ready', 'Not applied. OcuDocket has not finished its install or its restart, so your press changed nothing. Wait, then press again.'),
    stopped: error('changes-stopped', 'Changes stopped. An action could not be completed or put back. A reset starts changes again.'),
    noOutcome: error('no-outcome', 'Not known yet. The action has not finished, and it may still be applied.'),
    gone: error('not-found', 'OcuDocket has no such call or item.'),
  };
  return {
    ...Object.fromEntries(Object.entries(answers).map(([name, answer]) => [name, structuredClone(answer)])),
    errorStatus: { refused: 409, notReady: 409, stopped: 409, noOutcome: 503, gone: 404 },
  };
}

/**
 * The answers of a Confirm, each a copy of its own. `applied` is the `confirmJob` example, verbatim ("Expired stock: 8 lots to 1 lot",
 * nothing moved). `withMoved` is the answer of the epics' wording: the same job's effect read in units, and the KPI `OcuExpiredUnits`
 * moved. `failed` is the outcome `failed`, with the sentence of a failure and nothing moved. The error bodies of a Confirm are the
 * Approve's (`pressAnswers`).
 */
export function confirmAnswers(stripJson) {
  const applied = exampleOf(stripJson, 'confirmJob', 'applied');
  const withData = (change) => ({ ...structuredClone(applied), data: { ...structuredClone(applied.data), ...change } });
  const answers = {
    applied,
    withMoved: withData({
      effect: [{ name: 'Expired stock', before: { text: '5,091 units', value: '5091' }, after: { text: '1,766 units', value: '1766' } }],
      moved: [{ id: 'OcuExpiredUnits', figure: { text: '1,766 units', value: '1766' } }],
    }),
    failed: withData({ outcome: 'failed', sentence: 'The action failed. Nothing was changed.', effect: [], moved: [], remaining: '' }),
  };
  return Object.fromEntries(Object.entries(answers).map(([name, answer]) => [name, structuredClone(answer)]));
}

/**
 * The answers of the strip call, in each state the screen draws. `mustShip` is `getStrip`'s `fresh-must-ship` example, verbatim: the
 * job, the pack-first list and the recorded warning. The others are spreads of it: `withLive` (a live warning first, from the weather
 * source), `withSoftGoods` (the recorded warning carries its soft goods block), `emptyList` (the pack-first list with no lot on it),
 * `failedJob` (the job failed, with no rows and its failure sentence), `failedWarning` (the recorded warning failed), `confirmed` (the
 * job confirmed: nothing left on it, no Confirm), `jobLeft` (the job gone, only the list left), `failedConfirm` (the job failed when
 * it was confirmed) and `noAsk` (the job that does not ask first). Each answer is a
 * copy of its own: no two share an object.
 */
export function stripAnswers(stripJson) {
  const mustShip = exampleOf(stripJson, 'getStrip', 'fresh-must-ship');
  const derived = (change) => {
    const copy = structuredClone(mustShip);
    change(copy.data);
    return copy;
  };
  const live = {
    uid: 'storm-warning__weather-source_20261212T0300Z',
    kind: 'storm-warning',
    subject: 'weather-source_20261212T0300Z',
    state: 'open',
    issueUid: 'issue-0006',
    listedAt: '2026-12-11T13:00:00Z',
    title: 'Storm warning: high humidity for 15 hours, up to 95%.',
    facts: [
      { name: 'Humid period starts', at: '2026-12-12T03:00:00Z', notes: [] },
      { name: 'Humid period lasts', figure: { text: '15 hours', value: '15' }, notes: [] },
      { name: 'Highest forecast humidity', figure: { text: '95%', value: '95' }, notes: [] },
    ],
    source: 'weather-source',
    dataTime: '2026-12-11T12:00:00Z',
    assumption: mustShip.data.warnings[0].assumption,
  };
  const softGoods = {
    sentence: '16,823 units of Cookies and Candy worth $91,446.00 are exposed.',
    units: { text: '16,823 units', value: '16823' },
    value: { text: '$91,446.00', value: '91446.00' },
    groups: [
      { name: 'Cookies', units: { text: '12,783 units', value: '12783' }, value: { text: '$67,451.00', value: '67451.00' } },
      { name: 'Candy', units: { text: '4,040 units', value: '4040' }, value: { text: '$23,995.00', value: '23995.00' } },
    ],
  };
  const answers = {
    mustShip,
    withLive: derived((data) => {
      data.warnings = [live, ...data.warnings];
    }),
    withSoftGoods: derived((data) => {
      data.warnings[0].softGoods = softGoods;
    }),
    emptyList: derived((data) => {
      Object.assign(data.jobs[1], { figures: '0 lots \u00b7 0 units \u00b7 $0.00', sentence: null });
    }),
    failedJob: derived((data) => {
      Object.assign(data.jobs[0], {
        state: 'failed',
        cause: 'product',
        rows: null,
        confirm: false,
        asksFirst: false,
        agreeLabel: null,
        progressText: null,
        failure: 'This job could not be made ready. It cannot be confirmed before the next reset.',
      });
    }),
    failedWarning: derived((data) => {
      Object.assign(data.warnings[0], { state: 'failed', cause: 'product' });
    }),
    confirmed: derived((data) => {
      Object.assign(data.jobs[0], {
        state: 'confirmed',
        confirm: false,
        asksFirst: false,
        figures: '0 lots \u00b7 0 units \u00b7 $0.00',
        amount: null,
        agreeLabel: null,
        progressText: null,
      });
    }),
    jobLeft: derived((data) => {
      data.jobs = data.jobs.slice(1);
    }),
    failedConfirm: derived((data) => {
      Object.assign(data.jobs[0], {
        state: 'failed',
        cause: 'action',
        rows: null,
        confirm: false,
        asksFirst: false,
        agreeLabel: null,
        progressText: null,
        failure: 'This job failed when it was confirmed. It cannot be confirmed again before the next reset.',
      });
    }),
    noAsk: derived((data) => {
      data.jobs[0].asksFirst = false;
    }),
  };
  return Object.fromEntries(Object.entries(answers).map(([name, answer]) => [name, structuredClone(answer)]));
}

const DATE = /^\d{4}-\d{2}-\d{2}$/;

/** The schema a `$ref` names: `#/...` in the file the ref stands in, or `<file>.json#/...` in another of `documents`; a ref with no `#` names the whole file. */
function resolve(documents, file, ref) {
  const [target, pointer = ''] = ref.split('#');
  const name = target === '' ? file : target.replace(/\.json$/, '');
  let schema = documents[name];
  for (const part of pointer.split('/').slice(1)) schema = schema?.[part];
  if (schema === undefined) throw new Error(`the schema ${ref} is not in the contract`);
  return { schema, file: name };
}

/**
 * The ways `value` does not fit `schema`, one line each; an empty list means it fits. It checks what the contract's schemas use: a
 * `$ref`, `allOf`, `oneOf` (exactly one form fits), `type`, `enum`, `const`, `pattern`, `required`, `properties`,
 * `additionalProperties: false`, `items` and the `date` format.
 * `documents` maps a contract file's name to its parsed JSON (`{ decisions, common }`), and `file` is the file `schema` is from.
 */
export function schemaProblems(documents, file, schema, value, at = 'value') {
  if (schema.$ref !== undefined) {
    const target = resolve(documents, file, schema.$ref);
    return schemaProblems(documents, target.file, target.schema, value, at);
  }
  if (schema.allOf !== undefined) return schema.allOf.flatMap((part) => schemaProblems(documents, file, part, value, at));
  if (schema.oneOf !== undefined) {
    const fits = schema.oneOf.filter((part) => schemaProblems(documents, file, part, value, at).length === 0).length;
    return fits === 1 ? [] : [`${at}: fits ${fits} of the ${schema.oneOf.length} forms, not exactly one`];
  }
  const problems = [];
  const kind = Array.isArray(value) ? 'array' : value === null ? 'null' : Number.isInteger(value) ? 'integer' : typeof value;
  const types = schema.type === undefined ? [] : [].concat(schema.type);
  if (types.length > 0 && !types.includes(kind) && !(kind === 'integer' && types.includes('number'))) return [`${at}: is ${kind}, not ${types.join(' or ')}`];
  if (schema.enum !== undefined && !schema.enum.includes(value)) problems.push(`${at}: ${JSON.stringify(value)} is not one of ${schema.enum.join(', ')}`);
  if (Object.hasOwn(schema, 'const') && value !== schema.const) problems.push(`${at}: ${JSON.stringify(value)} is not ${JSON.stringify(schema.const)}`);
  if (schema.pattern !== undefined && typeof value === 'string' && !new RegExp(schema.pattern, 'u').test(value)) problems.push(`${at}: ${JSON.stringify(value)} does not match ${schema.pattern}`);
  if (schema.format === 'date' && !(typeof value === 'string' && DATE.test(value))) problems.push(`${at}: is not a date`);
  if (kind === 'object') {
    for (const name of schema.required ?? []) if (!Object.hasOwn(value, name)) problems.push(`${at}: lacks ${name}`);
    const known = schema.properties ?? {};
    for (const [name, inner] of Object.entries(value)) {
      if (Object.hasOwn(known, name)) problems.push(...schemaProblems(documents, file, known[name], inner, `${at}.${name}`));
      else if (schema.additionalProperties === false) problems.push(`${at}: has ${name}, which the schema does not know`);
    }
  }
  if (kind === 'array' && schema.items !== undefined) value.forEach((item, index) => problems.push(...schemaProblems(documents, file, schema.items, item, `${at}[${index}]`)));
  return problems;
}
