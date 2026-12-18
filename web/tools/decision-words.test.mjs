// The words of stop buying that the web fixtures keep by hand: the notes of the `withNotes` fixture (the first fact's forecast
// and expiry notes as one, cancel's note and defer's note), and the first fact's
// sentence and the two agree labels of the contract's open and failed examples (the fixtures and the specs read them). The
// catalog is the source of these words, so each one is pinned to its template: a change to the catalog's words that leaves a
// fixture behind fails here, before a spec that only repeats the fixture can notice. The option names of the contract examples
// ("Cancel the lines that can still be stopped") are a stand-in, not a render of the catalog, and are not compared (the screen
// shows them as served, and the API probe on a stack pins what the product serves).
import assert from 'node:assert/strict';
import { test } from 'node:test';

import { repositoryRoot, runCi } from './common.mjs';
import { decisionAnswers, readContract } from './contract-examples.mjs';

const root = repositoryRoot(process.cwd());
const catalog = JSON.parse(runCi(root, 'catalogs.py', ['dump', root]));
const answers = decisionAnswers(readContract('decisions'));

const escape = (text) => text.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');

/** The values a text holds for the placeholders of a template, or a failed assertion that names both. */
function valuesOf(key, text) {
  const template = catalog[key];
  assert.equal(typeof template, 'string', `the catalog has ${key}`);
  const names = [];
  const pattern = template
    .split(/(\{[A-Za-z]+\})/)
    .map((piece) => {
      const holder = /^\{([A-Za-z]+)\}$/.exec(piece);
      if (holder === null) return escape(piece);
      names.push(holder[1]);
      return '(.+?)';
    })
    .join('');
  const found = new RegExp(`^${pattern}$`).exec(text);
  assert.notEqual(found, null, `${key} renders "${text}"\n  template: ${template}`);
  return Object.fromEntries(names.map((name, index) => [name, found[index + 1]]));
}

const fill = (key, values) => catalog[key].replace(/\{([A-Za-z]+)\}/g, (_, name) => values[name]);

for (const name of ['open', 'failed']) {
  test(`the ${name} example's first fact and agree labels are renders of the catalog's templates`, () => {
    const { facts, options } = answers[name].data;
    const fact = valuesOf('stop-buying.fact.on-order', facts[0].sentence);
    const cancel = valuesOf('stop-buying.option.cancel.agree', options[0].agreeLabel);
    const defer = valuesOf('stop-buying.option.defer.agree', options[1].agreeLabel);
    assert.deepEqual(cancel, defer, 'cancel and defer agree to the same lines and the same value');
    assert.match(fact.horizon, /^\w+day, \w+ \d+, \d{4}$/, 'the horizon is a date as the screen words it');
  });
}

test('the withNotes fixture\'s notes are the catalog\'s notes, the defer note filled with the horizon of the first fact', () => {
  const horizon = valuesOf('stop-buying.fact.on-order', answers.open.data.facts[0].sentence).horizon;
  const [cancel, defer] = answers.withNotes.data.options;
  assert.deepEqual(defer.notes, [fill('stop-buying.note.defer', { horizon })]);
  assert.match(defer.notes[0], /The deferred lines still arrive after .+\.$/);
  assert.deepEqual(cancel.notes, [catalog['stop-buying.note.cancel']]);
  assert.deepEqual(answers.withNotes.data.facts[0].notes, [`${catalog['stop-buying.note.forecast']} ${catalog['stop-buying.note.expiry']}`]);
});
