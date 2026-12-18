// Tier 1 check of the screen's dependencies against the owner's license rule (ruling U-6). Reads package.json, package-lock.json,
// license-exceptions.json and the root's THIRD-PARTY-NOTICES.md; needs no node_modules. Standard library only.
//   - every dependency in package.json has an exact version (no ^, ~, range or tag);
//   - the lockfile lists packages (a lockfile with none passes nothing);
//   - every package of the lockfile is under MIT, BSD-2-Clause, BSD-3-Clause, Apache-2.0, ISC or 0BSD, or an SPDX expression made
//     only of these with AND or OR, or is one of the named exceptions;
//   - an exception is for build or test use only (the lockfile marks it dev), at the version the ruling names, under the license
//     it names, and a credited one is in THIRD-PARTY-NOTICES.md.
// Usage: node tools/licenses.mjs [<web folder>]   Prints one line per finding and exits 1 on any. The root is OCD_ROOT when set.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

export const ALLOWED = new Set(['MIT', 'BSD-2-Clause', 'BSD-3-Clause', 'Apache-2.0', 'ISC', '0BSD']);
const DEPENDENCY_FIELDS = ['dependencies', 'devDependencies', 'optionalDependencies', 'peerDependencies'];

/** Whether the license is an allowed identifier or an expression of allowed identifiers joined by AND or OR, with parentheses. */
export function allowedExpression(license) {
  if (typeof license !== 'string' || license.trim() === '') return false;
  const tokens = license.replace(/([()])/g, ' $1 ').trim().split(/\s+/);
  let depth = 0;
  let expectOperand = true;
  for (const token of tokens) {
    if (token === '(') {
      if (!expectOperand) return false;
      depth += 1;
    } else if (token === ')') {
      depth -= 1;
      if (depth < 0 || expectOperand) return false;
    } else if (token === 'AND' || token === 'OR') {
      if (expectOperand) return false;
      expectOperand = true;
    } else {
      if (!expectOperand || !ALLOWED.has(token)) return false;
      expectOperand = false;
    }
  }
  return depth === 0 && !expectOperand;
}

const nameOf = (key) => key.slice(key.lastIndexOf('node_modules/') + 'node_modules/'.length);

export function checkLicenses(webDir, root) {
  const findings = [];
  const read = (file) => JSON.parse(fs.readFileSync(path.join(webDir, file), 'utf8'));
  const manifest = read('package.json');
  const lock = read('package-lock.json');
  const exceptions = read('license-exceptions.json');
  const notices = fs.existsSync(path.join(root, 'THIRD-PARTY-NOTICES.md')) ? fs.readFileSync(path.join(root, 'THIRD-PARTY-NOTICES.md'), 'utf8') : '';

  for (const field of DEPENDENCY_FIELDS) {
    for (const [name, version] of Object.entries(manifest[field] ?? {})) {
      if (!/^\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?$/.test(version)) findings.push(`package.json: ${name} is "${version}", not an exact version`);
    }
  }

  let checked = 0;
  for (const [key, entry] of Object.entries(lock.packages ?? {})) {
    if (key === '' || entry.link) continue;
    checked += 1;
    const name = nameOf(key);
    const label = `${name}@${entry.version} (${entry.license ?? 'no license field'})`;
    if (allowedExpression(entry.license)) continue;
    const exception = exceptions.packages?.[name];
    if (!exception) {
      findings.push(`package-lock.json: ${label} is under a license outside the allowed ones and is not a named exception`);
      continue;
    }
    if (entry.license !== exception.license) findings.push(`package-lock.json: ${label} is not under ${exception.license}, the license its exception names`);
    if (exception.version !== undefined && entry.version !== exception.version) findings.push(`package-lock.json: ${label} is not at ${exception.version}, the version its exception names`);
    if (entry.dev !== true) findings.push(`package-lock.json: ${label} is an exception for build or test use only, and the lockfile does not mark it dev`);
    if (exception.credit === true && !notices.includes(name)) findings.push(`THIRD-PARTY-NOTICES.md: ${name} is credited by its exception and is not named there`);
  }
  if (checked === 0) findings.push('package-lock.json: it lists no package to check (a lockfile without a packages map, or an empty one)');
  return { findings, checked };
}

if (process.argv[1] && fs.realpathSync(process.argv[1]) === fs.realpathSync(fileURLToPath(import.meta.url))) {
  const webDir = process.argv[2] ? path.resolve(process.argv[2]) : path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
  const root = process.env.OCD_ROOT ? path.resolve(process.env.OCD_ROOT) : path.resolve(webDir, '..');
  const { findings, checked } = checkLicenses(webDir, root);
  for (const finding of findings) console.error(`licenses: ${finding}`);
  if (findings.length > 0) process.exitCode = 1;
  else console.log(`licenses: ${checked} lockfile packages hold the license rule, every dependency is pinned`);
}
