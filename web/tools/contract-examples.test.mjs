// Tests of the contract-example reader and of the decision-list fixtures it derives.
import assert from 'node:assert/strict';
import { test } from 'node:test';

import { repositoryRoot, runCi } from './common.mjs';
import { confirmAnswers, decisionAnswers, decisionLists, exampleOf, pressAnswers, readContract, readExample, rowsAnswers, schemaProblems, stripAnswers } from './contract-examples.mjs';

const decisions = readContract('decisions');
const documents = { decisions, common: readContract('common'), humidity: readContract('humidity'), codes: readContract('codes'), strip: readContract('strip') };
const listSchema = decisions.components.schemas.DecisionList;
const lists = decisionLists(decisions);
const answers = decisionAnswers(decisions);
const decisionSchema = decisions.components.schemas.Decision;
const strip = readContract('strip');
const rowsSchema = decisions.components.schemas.Rows;
const rows = rowsAnswers(decisions, strip);

test('exampleOf: returns the example envelope as a copy, and says what is missing', () => {
  const first = exampleOf(decisions, 'listDecisions', 'fresh-must-ship');
  assert.equal(first.data.count.text, '2 decisions');
  first.data.count.text = 'changed';
  assert.equal(exampleOf(decisions, 'listDecisions', 'fresh-must-ship').data.count.text, '2 decisions');
  assert.throws(() => exampleOf(decisions, 'listDecisions', 'no-such-example'), /no example "no-such-example"/);
  assert.throws(() => exampleOf(decisions, 'noSuchOperation', 'x'), /no operation noSuchOperation/);
  assert.throws(() => exampleOf(decisions, 'listDecisions', 'fresh-must-ship', '404'), /no example/);
});

test('readExample: reads contract/<file>.json from the working directory', () => {
  assert.deepEqual(readExample('decisions', 'listDecisions', 'none-left'), exampleOf(decisions, 'listDecisions', 'none-left'));
});

test('decisionLists: the contract examples come back verbatim', () => {
  assert.deepEqual(lists.mustShip, exampleOf(decisions, 'listDecisions', 'fresh-must-ship'));
  assert.deepEqual(lists.noneLeft, exampleOf(decisions, 'listDecisions', 'none-left'));
  assert.deepEqual(lists.mustShip.data.groups[1].decisions.map((row) => row.deadline), ['2026-12-13', '2026-12-12']);
});

for (const name of Object.keys(lists)) {
  test(`decisionLists: ${name} fits the DecisionList schema, field by field`, () => {
    assert.deepEqual(schemaProblems(documents, 'decisions', listSchema, lists[name].data, 'data'), []);
  });
}

test('decisionLists: each derived list has the shape the states need', () => {
  const rows = (list) => list.data.groups.flatMap((group) => group.decisions);
  assert.deepEqual(lists.fullPlan.data.groups.map((group) => group.id), ['today', 'this-week']);
  assert.equal(rows(lists.fullPlan).length, 5);
  assert.deepEqual(rows(lists.fullPlan).filter((row) => row.dueToday).map((row) => row.title), ['Candy canes are short today']);
  assert.deepEqual(rows(lists.withFailed).map((row) => row.state), ['failed', 'open']);
  assert.equal(lists.withFailed.data.count.text, '1 decision');
  assert.deepEqual(lists.withLater.data.groups.map((group) => group.id), ['today', 'this-week', 'later']);
  assert.equal(rows(lists.oneDecision).length, 1);
  for (const list of Object.values(lists)) assert.equal(new Set(rows(list).map((row) => row.uid)).size, rows(list).length, 'the uids differ within a list');
});

test('decisionLists: no two lists share an object, so a test may change one and leave the others as they are', () => {
  const fresh = decisionLists(decisions);
  fresh.mustShip.data.groups[1].decisions[0].title = 'changed';
  fresh.mustShip.data.groups[0].name = 'changed';
  assert.equal(fresh.fullPlan.data.groups[1].decisions[0].title, 'Stop buying parts that are already covered');
  assert.equal(fresh.withLater.data.groups[0].name, 'Today');
  assert.equal(fresh.oneDecision.data.groups[1].decisions[0].title, 'Stop buying parts that are already covered');
});

test('decisionAnswers: the three contract examples come back verbatim', () => {
  assert.deepEqual(answers.open, exampleOf(decisions, 'getDecision', 'open'));
  assert.deepEqual(answers.settled, exampleOf(decisions, 'getDecision', 'settled'));
  assert.deepEqual(answers.failed, exampleOf(decisions, 'getDecision', 'failed'));
});

for (const name of Object.keys(answers)) {
  test(`decisionAnswers: ${name} fits the Decision schema, field by field`, () => {
    assert.deepEqual(schemaProblems(documents, 'decisions', decisionSchema, answers[name].data, 'data'), []);
  });
}

test('decisionAnswers: each derived answer has the shape its state needs', () => {
  const notes = (answer) => [...answer.data.facts.flatMap((fact) => fact.notes), ...answer.data.options.flatMap((option) => option.notes)];
  assert.deepEqual(answers.withNotes.data.facts.map((fact) => fact.notes.length), [1, 0]);
  assert.deepEqual(answers.withNotes.data.options.map((option) => option.notes.length), [1, 1, 1]);
  assert.equal(notes(answers.withNotes).length, 4);
  assert.equal(answers.dueToday.data.dueToday, true);
  assert.equal(answers.dueToday.data.deadlineText, 'Today, December 11');
  assert.equal(answers.failedProduct.data.cause, 'product');
  assert.equal(answers.failedProduct.data.failure, 'This decision could not be made ready. It cannot be approved before the next reset.');
  assert.equal(answers.failed.data.cause, 'action');
  assert.deepEqual(answers.outOfOrder.data.options.map((option) => option.id), ['keep', 'defer', 'cancel']);
  assert.deepEqual(answers.open.data.options.map((option) => option.id), ['cancel', 'defer', 'keep']);
});

test('decisionAnswers: the rows link carries its hide words, except in withoutHide', () => {
  assert.equal(answers.open.data.rows.label, 'See the lines');
  assert.equal(answers.open.data.rows.hideLabel, 'Hide the lines');
  assert.equal('hideLabel' in answers.withoutHide.data.rows, false);
  assert.equal(answers.withoutHide.data.rows.label, 'See the lines');
});

test('decisionAnswers: withWeeks has a three-column, four-week table with its link words, and withShare a fact with two counts', () => {
  const weeks = answers.withWeeks.data.weeks;
  assert.equal(weeks.label, 'See supply against need by week');
  assert.equal(weeks.hideLabel, 'Hide supply against need by week');
  assert.equal(weeks.columns.length, 3);
  assert.equal(weeks.weeks.length, 4);
  assert.ok(weeks.weeks.every((week) => week.cells.length === 3));
  assert.equal('weeks' in answers.open.data, false);
  const counts = answers.withShare.data.facts.filter((fact) => fact.counts !== undefined);
  assert.deepEqual(counts.map((fact) => [fact.counts.share.text, fact.counts.count.text, fact.counts.total.text]), [['52.6%', '1,766', '3,356']]);
});

for (const name of Object.keys(rows)) {
  test(`rowsAnswers: ${name} fits the Rows schema, field by field`, () => {
    assert.deepEqual(schemaProblems(documents, 'decisions', rowsSchema, rows[name].data, 'data'), []);
  });
}

test('rowsAnswers: the two contract examples come back verbatim and the others are derived from them', () => {
  assert.deepEqual(rows.decisionRows, exampleOf(decisions, 'getDecisionRows', 'stop-buying'));
  assert.deepEqual(rows.jobRows, exampleOf(strip, 'getJobRows', 'expired-stock'));
  assert.equal(rows.jobRows.data.rows.at(-1).kind, 'left-out');
  assert.deepEqual(rows.rowNote.data.rows.map((row) => row.note), [undefined, 'The unit count rests on the purchase orders as entered.', undefined]);
  assert.deepEqual(rows.chased.data.rows.map((row) => row.chasedAt).filter((at) => at !== undefined), ['2026-12-10T15:20:00Z']);
  assert.equal(rows.wide.data.columns.length, 7);
  assert.ok(rows.wide.data.rows.every((row) => row.cells.length === 7));
  assert.equal(rows.wide.data.rows.at(-1).kind, 'left-out');
});

test('rowsAnswers: a chasedAt without its Z does not fit the Rows schema', () => {
  const bad = structuredClone(rows.chased.data);
  bad.rows.find((row) => row.chasedAt !== undefined).chasedAt = '2026-12-10T15:20:00';
  assert.match(schemaProblems(documents, 'decisions', rowsSchema, bad, 'data')[0], /chasedAt: "2026-12-10T15:20:00" does not match/);
});

test('rowsAnswers: no two answers share an object', () => {
  const fresh = rowsAnswers(decisions, strip);
  fresh.decisionRows.data.rows[1].cells[0].text = 'changed';
  assert.equal(rows.rowNote.data.rows[1].cells[0].text, 'Peppermint Bark');
  assert.equal(fresh.rowNote.data.rows[1].cells[0].text, 'Peppermint Bark');
});

test('decisionAnswers: no two answers share an object, so a test may change one and leave the others as they are', () => {
  const fresh = decisionAnswers(decisions);
  fresh.open.data.options[0].name = 'changed';
  fresh.open.data.facts[0].notes.push('changed');
  fresh.open.data.facts[1].sentence = 'changed';
  fresh.failed.data.options[0].name = 'changed';
  assert.equal(fresh.withNotes.data.facts[1].sentence, answers.withNotes.data.facts[1].sentence);
  assert.equal(fresh.dueToday.data.options[0].name, 'Cancel the lines that can still be stopped');
  assert.deepEqual(fresh.outOfOrder.data.facts[0].notes, []);
  assert.equal(fresh.failedProduct.data.options[0].name, answers.failedProduct.data.options[0].name);
});

test('schemaProblems: checks const and pattern, and a oneOf fits only when exactly one form fits', () => {
  const check = (schema, value) => schemaProblems(documents, 'decisions', schema, value, 'v');
  assert.deepEqual(check({ type: 'string', const: 'open' }, 'open'), []);
  assert.deepEqual(check({ type: 'string', const: 'open' }, 'failed'), ['v: "failed" is not "open"']);
  assert.deepEqual(check({ type: 'string', pattern: '^[0-9]+$' }, '12a'), ['v: "12a" does not match ^[0-9]+$']);
  const amountShown = decisions.components.schemas.ApproveRequest.properties.amountShown;
  assert.deepEqual(check(amountShown, '10000.00'), []);
  assert.deepEqual(check(amountShown, null), []);
  assert.deepEqual(check(amountShown, '10000'), ['v: fits 0 of the 2 forms, not exactly one']);
  assert.deepEqual(check({ oneOf: [{ type: 'string' }, { type: 'string' }] }, 'x'), ['v: fits 2 of the 2 forms, not exactly one']);
});

test('schemaProblems: every example of contract/decisions.json fits the schema of its answer', () => {
  for (const methods of Object.values(decisions.paths)) {
    for (const operation of Object.values(methods)) {
      for (const [status, answer] of Object.entries(operation.responses ?? {})) {
        const content = answer.content?.['application/json'];
        for (const [name, example] of Object.entries(content?.examples ?? {})) {
          assert.deepEqual(schemaProblems(documents, 'decisions', content.schema, example.value, 'body'), [], `${operation.operationId} ${status} ${name}`);
        }
      }
    }
  }
});

test('schemaProblems: names a missing field, an unknown field, a wrong enum, a wrong type and a wrong date', () => {
  const row = structuredClone(lists.mustShip.data.groups[1].decisions[0]);
  const rowSchema = decisions.components.schemas.DecisionRow;
  const check = (change) => schemaProblems(documents, 'decisions', rowSchema, change(structuredClone(row)), 'row');
  assert.deepEqual(check((value) => value), []);
  assert.deepEqual(check((value) => { delete value.title; return value; }), ['row: lacks title']);
  assert.deepEqual(check((value) => ({ ...value, extra: 1 })), ['row: has extra, which the schema does not know']);
  assert.match(check((value) => ({ ...value, state: 'done' }))[0], /row\.state: "done" is not one of open, failed/);
  assert.match(check((value) => ({ ...value, dueToday: 'no' }))[0], /row\.dueToday: is string, not boolean/);
  assert.deepEqual(check((value) => ({ ...value, deadline: 'Sunday' })), ['row.deadline: is not a date']);
  assert.deepEqual(check((value) => ({ ...value, moneyAtRisk: { text: '$1' } })), ['row.moneyAtRisk: lacks value']);
});

const presses = pressAnswers(decisions);
const answerSchema = decisions.components.schemas.PressAnswer;
const errorSchema = documents.common.components.schemas.Error;
const ANSWERS = ['applied', 'recorded', 'withMoved', 'failed'];
const ERRORS = ['refused', 'notReady', 'stopped', 'noOutcome', 'gone'];

for (const name of ANSWERS) {
  test(`pressAnswers: ${name} fits the PressAnswer schema, field by field`, () => {
    assert.deepEqual(schemaProblems(documents, 'decisions', answerSchema, presses[name].data, 'data'), []);
  });
}

for (const name of ERRORS) {
  test(`pressAnswers: ${name} fits the common Error schema`, () => {
    assert.deepEqual(schemaProblems(documents, 'common', errorSchema, presses[name], 'error'), []);
  });
}

test('pressAnswers: applied is the contract example verbatim and the others are derived from it', () => {
  assert.deepEqual(presses.applied, exampleOf(decisions, 'approveDecision', 'applied'));
  assert.deepEqual(presses.recorded.data.effect, []);
  assert.equal(presses.recorded.data.sentence, 'You kept the 3-week rule. Nothing was changed.');
  assert.equal(presses.recorded.data.outcome, 'applied');
  assert.deepEqual(presses.withMoved.data.moved.map((figure) => figure.id), ['OcuExpiredUnits']);
  assert.equal(presses.withMoved.data.effect.length, 1);
  assert.equal(presses.failed.data.outcome, 'failed');
  assert.deepEqual([presses.failed.data.effect, presses.failed.data.moved, presses.failed.data.remaining], [[], [], '']);
  assert.deepEqual(ERRORS.map((name) => [presses[name].code, presses.errorStatus[name]]), [['not-open', 409], ['not-ready', 409], ['changes-stopped', 409], ['no-outcome', 503], ['not-found', 404]]);
});

test('pressAnswers: each error body carries the message the text catalog has for its code', () => {
  const catalog = JSON.parse(runCi(repositoryRoot(process.cwd()), 'catalogs.py', ['dump', repositoryRoot(process.cwd())]));
  for (const name of ERRORS) assert.equal(presses[name].message, catalog[`common.error.${presses[name].code}`], name);
});

test('pressAnswers: no two answers share an object, so a test may change one and leave the others as they are', () => {
  const fresh = pressAnswers(decisions);
  fresh.applied.data.effect[0].after.text = 'changed';
  fresh.applied.data.moved.push({ id: 'x' });
  assert.equal(fresh.withMoved.data.effect[0].after.text, '$72,437.00');
  assert.deepEqual(fresh.recorded.data.moved, []);
  assert.equal(pressAnswers(decisions).applied.data.effect[0].after.text, '$72,437.00');
});

const confirms = confirmAnswers(documents.strip);

for (const name of Object.keys(confirms)) {
  test(`confirmAnswers: ${name} fits the PressAnswer schema, field by field`, () => {
    assert.deepEqual(schemaProblems(documents, 'decisions', answerSchema, confirms[name].data, 'data'), []);
  });
}

test('confirmAnswers: applied is the contract example verbatim and the others are derived from it', () => {
  assert.deepEqual(confirms.applied, exampleOf(documents.strip, 'confirmJob', 'applied'));
  assert.deepEqual([confirms.applied.data.effect[0].before.text, confirms.applied.data.effect[0].after.text, confirms.applied.data.moved], ['8 lots', '1 lot', []]);
  assert.deepEqual(
    [confirms.withMoved.data.effect[0].before.text, confirms.withMoved.data.effect[0].after.text, confirms.withMoved.data.moved.map((figure) => figure.id)],
    ['5,091 units', '1,766 units', ['OcuExpiredUnits']],
  );
  assert.equal(confirms.withMoved.data.sentence, confirms.applied.data.sentence);
  assert.deepEqual([confirms.failed.data.outcome, confirms.failed.data.effect, confirms.failed.data.moved, confirms.failed.data.remaining], ['failed', [], [], '']);
});

test('confirmAnswers: no two answers share an object, so a test may change one and leave the others as they are', () => {
  const fresh = confirmAnswers(documents.strip);
  fresh.applied.data.effect[0].after.text = 'changed';
  fresh.applied.data.moved.push({ id: 'x' });
  assert.equal(fresh.withMoved.data.effect[0].after.text, '1,766 units');
  assert.deepEqual(fresh.failed.data.moved, []);
  assert.equal(confirmAnswers(documents.strip).applied.data.effect[0].after.text, '1 lot');
});

const stripSchema = documents.strip.components.schemas.Strip;
const strips = stripAnswers(documents.strip);

for (const name of Object.keys(strips)) {
  test(`stripAnswers: ${name} fits the Strip schema, field by field`, () => {
    assert.deepEqual(schemaProblems(documents, 'strip', stripSchema, strips[name].data, 'data'), []);
  });
}

test('stripAnswers: mustShip is the contract example verbatim and the others are derived from it', () => {
  assert.deepEqual(strips.mustShip, exampleOf(documents.strip, 'getStrip', 'fresh-must-ship'));
  assert.deepEqual(strips.withLive.data.warnings.map((warning) => warning.source), ['weather-source', 'recorded-sample']);
  assert.deepEqual(strips.withLive.data.jobs, strips.mustShip.data.jobs);
  assert.equal(strips.withSoftGoods.data.warnings[0].softGoods.groups.length, 2);
  assert.equal('softGoods' in strips.mustShip.data.warnings[0], false);
  assert.deepEqual([strips.emptyList.data.jobs[1].figures, strips.emptyList.data.jobs[1].sentence], ['0 lots \u00b7 0 units \u00b7 $0.00', null]);
  const failed = strips.failedJob.data.jobs[0];
  assert.deepEqual([failed.state, failed.rows, failed.confirm, failed.sentence], ['failed', null, false, '1 packaging lot is left out.']);
  assert.equal(strips.failedWarning.data.warnings[0].state, 'failed');
});

test('stripAnswers: the confirm states are the job as it stands after a Confirm', () => {
  const [confirmed] = strips.confirmed.data.jobs;
  assert.deepEqual(
    [confirmed.state, confirmed.confirm, confirmed.asksFirst, confirmed.figures, confirmed.amount, confirmed.agreeLabel, confirmed.progressText],
    ['confirmed', false, false, '0 lots \u00b7 0 units \u00b7 $0.00', null, null, null],
  );
  assert.deepEqual(strips.jobLeft.data.jobs.map((job) => job.uid), ['pack-first-list__all']);
  const failedConfirm = strips.failedConfirm.data.jobs[0];
  assert.deepEqual([failedConfirm.state, failedConfirm.cause, failedConfirm.rows, failedConfirm.confirm, failedConfirm.asksFirst, failedConfirm.agreeLabel, failedConfirm.progressText], ['failed', 'action', null, false, false, null, null]);
  assert.equal(failedConfirm.failure, 'This job failed when it was confirmed. It cannot be confirmed again before the next reset.');
  const [noAsk] = strips.noAsk.data.jobs;
  assert.deepEqual([noAsk.asksFirst, noAsk.confirm, noAsk.amount?.value, noAsk.agreeLabel], [false, true, '19302.50', 'Agree to remove $19,302.50']);
});

test('stripAnswers: no two answers share an object, so a test may change one and leave the others as they are', () => {
  const fresh = stripAnswers(documents.strip);
  fresh.mustShip.data.jobs[0].title = 'changed';
  fresh.withLive.data.warnings[1].title = 'changed';
  assert.equal(fresh.failedJob.data.jobs[0].title, 'Remove expired stock');
  assert.equal(fresh.withLive.data.jobs[0].title, 'Remove expired stock');
  assert.equal(stripAnswers(documents.strip).mustShip.data.jobs[0].title, 'Remove expired stock');
  const recorded = 'Storm warning: high humidity for 14 hours, up to 93%.';
  assert.deepEqual([fresh.mustShip.data.warnings[0].title, fresh.withSoftGoods.data.warnings[0].title, fresh.failedWarning.data.warnings[0].title], [recorded, recorded, recorded]);
});
