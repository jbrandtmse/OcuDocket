import { execFile } from 'node:child_process';
import path from 'node:path';

import { Page } from '@playwright/test';

import { repositoryRoot } from '../tools/common.mjs';

// What the browser specs that run against a ci/stack.sh stack share: the stack and the account they read from the environment
// (OCD_SCREEN_STACK, OCD_SCREEN_URL with its trailing slash, OCD_SCREEN_USER and OCD_SCREEN_PASSWORD, which are never printed), an
// SC session of the stack (by its name, or, when OCD_SCREEN_STACK_DIR names the folder, of the stack in that folder, such as a README
// install tree of the rehearsal), the step list, the weather feed's failed reads, the test KPIs of OcuDocket.Test.Product.KpiFixture, and the
// sign-in form. Nothing here
// reads web/src/generated/, because the install tier runs the specs in a checkout where the generators have not run.

export const stackName = process.env['OCD_SCREEN_STACK'] ?? '';
export const stackDir = process.env['OCD_SCREEN_STACK_DIR'] ?? '';
export const address = process.env['OCD_SCREEN_URL'] ?? '';
export const user = process.env['OCD_SCREEN_USER'] ?? '';
export const password = process.env['OCD_SCREEN_PASSWORD'] ?? '';
export const root = repositoryRoot(process.cwd());

/** The lines on stdin in an SC session of the stack; the lines the session printed after "RES ", one each. */
export function session(lines: string[]): Promise<string[]> {
  return new Promise((resolve, reject) => {
    const which = stackDir !== '' ? ['--dir', stackDir] : ['--name', stackName];
    const child = execFile('bash', [path.join(root, 'ci', 'stack.sh'), 'session', ...which, 'SC'], { timeout: 240_000, maxBuffer: 16 * 1024 * 1024 }, (error, stdout) => {
      if (error) reject(error);
      else
        resolve(
          stdout
            .split('\n')
            .map((line) => line.replace(/\r$/, ''))
            .filter((line) => line.startsWith('RES '))
            .map((line) => line.slice(4)),
        );
    });
    child.stdin?.end(`${lines.join('\n')}\nHalt\n`);
  });
}

/** The step list as the stack holds it: [$Data, value]. */
export async function readSteps(): Promise<[string, string]> {
  const [line] = await session(['Write !,"RES ",$Data(^OcuDocket.Config("steps")),"|",$Get(^OcuDocket.Config("steps"))']);
  if (!line || !line.includes('|')) throw new Error('the stack\'s step list could not be read');
  const at = line.indexOf('|');
  return [line.slice(0, at), line.slice(at + 1)];
}

/** How many feed events of an outcome other than good the stack holds: the failed reads of the weather source. */
export async function failedReads(): Promise<number> {
  const [line] = await session(['Set result = ##class(%SQL.Statement).%ExecDirect(, "SELECT COUNT(*) AS n FROM SC_Data.OcuFeedEvent WHERE outcome <> ?", "good")', 'Do result.%Next()', 'Write !,"RES ",+result.n']);
  if (line === undefined || !/^\d+$/.test(line)) throw new Error('the stack\'s feed events could not be counted');
  return Number(line);
}

/** Waits until the stack holds at least `atLeast` failed reads of the weather source, for at most `seconds`. */
export async function waitForFailedReads(atLeast: number, seconds: number): Promise<void> {
  const until = Date.now() + seconds * 1000;
  while ((await failedReads()) < atLeast) {
    if (Date.now() > until) throw new Error(`the stack held fewer than ${atLeast} failed reads of the weather source after ${seconds} seconds`);
    await new Promise((done) => setTimeout(done, 3000));
  }
}

export const quote = (value: string): string => `"${value.replace(/"/g, '""')}"`;

/** Runs the lines in an SC session of the stack and requires the session to print `expected` as its one acknowledgement. */
export async function acknowledged(lines: string[], expected: string): Promise<void> {
  const [printed] = await session(lines);
  if (printed !== expected) throw new Error(`the stack's session did not acknowledge "${expected}"`);
}

export async function writeSteps(steps: string): Promise<void> {
  await acknowledged([`Set ^OcuDocket.Config("steps") = ${quote(steps)}`, 'Write !,"RES set"'], 'set');
}

/** Puts the step list back as `readSteps` found it; the caller reads it back. */
export async function restoreSteps(found: [string, string]): Promise<void> {
  await acknowledged(found[0] === '0' ? ['Kill ^OcuDocket.Config("steps")', 'Write !,"RES put back"'] : [`Set ^OcuDocket.Config("steps") = ${quote(found[1])}`, 'Write !,"RES put back"'], 'put back');
}

/** Whether the test KPIs are on the stack: the class of one of their declarations is compiled there. */
export async function fixturePresent(): Promise<boolean> {
  const [line] = await session(['Write !,"RES ",##class(%Dictionary.CompiledClass).%ExistsId("OcuDocket.Test.Product.ZzKpiLots")']);
  if (line !== '0' && line !== '1') throw new Error('the stack\'s test KPIs could not be looked up');
  return line === '1';
}

/** Loads the test KPIs (it compiles classes and builds a cube) and returns the load's own text: "ok" or the error. */
export async function loadFixture(): Promise<string | undefined> {
  const [loaded] = await session(['Set sc = ##class(OcuDocket.Test.Product.KpiFixture).Load()', 'Write !,"RES ",$Select(sc: "ok", 1: $SYSTEM.Status.GetErrorText(sc))']);
  return loaded;
}

/** Takes the test KPIs off the stack again. */
export async function unloadFixture(): Promise<void> {
  await acknowledged(['Do ##class(OcuDocket.Test.Product.KpiFixture).Unload()', 'Write !,"RES unloaded"'], 'unloaded');
}

/** Signs in on an opened address, when the sign-in shows. */
export async function signIn(page: Page): Promise<void> {
  await page.locator('ocu-sign-in form').waitFor();
  await page.locator('#ocu-sign-in-name').fill(user);
  await page.locator('#ocu-sign-in-password').fill(password);
  await page.locator('ocu-sign-in ocu-button-primary button').click();
  await page.locator('ocu-app-header .readout').waitFor();
}
