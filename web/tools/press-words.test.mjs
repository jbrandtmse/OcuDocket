// The words of a press that depend on a setting: the large-amount step says "Amounts of {the large amount} or more ask first." and
// no field of the API serves that sentence, so the catalog holds it. This test pins the sentence to the value that
// contract/settings.json serves for the `large-amount` setting and to the default that the setting's declaration writes; a
// change to either one fails here.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { test } from 'node:test';

import { repositoryRoot, runCi } from './common.mjs';
import { readContract } from './contract-examples.mjs';

const root = repositoryRoot(process.cwd());
const catalog = JSON.parse(runCi(root, 'catalogs.py', ['dump', root]));

/** The `large-amount` setting as the first example of the settings answer that lists it serves it. */
function servedSetting() {
  const found = [];
  const visit = (value) => {
    if (Array.isArray(value)) value.forEach(visit);
    else if (value !== null && typeof value === 'object') {
      if (value.id === 'large-amount' && typeof value.value === 'string') found.push(value);
      Object.values(value).forEach(visit);
    }
  };
  visit(readContract('settings'));
  return found;
}

test('the sentence of the step names the value that contract/settings.json serves for the large-amount setting', () => {
  const served = servedSetting();
  assert.ok(served.length > 0, 'the settings contract serves the large-amount setting');
  for (const setting of served) {
    assert.equal(setting.value, '$10,000.00');
    assert.equal(setting.changeable, false);
    assert.equal(catalog['press.step.rule'], `Amounts of ${setting.value} or more ask first.`);
  }
});

test('the declaration of the setting keeps the default whose dollars the sentence names', () => {
  const source = fs.readFileSync(path.join(root, 'src', 'OcuDocket', 'Ops', 'LargeAmountSetting.cls'), 'utf8');
  const declared = /^Parameter Default = "([0-9]+\.[0-9]{2})";$/m.exec(source)?.[1];
  assert.equal(declared, '10000.00');
  const [dollars, cents] = declared.split('.');
  const shown = `$${dollars.replace(/\B(?=(\d{3})+(?!\d))/g, ',')}.${cents}`;
  assert.ok(catalog['press.step.rule'].includes(shown), `the sentence names ${shown}`);
});
