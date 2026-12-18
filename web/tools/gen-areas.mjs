// Areas: the folders under web/src/app/ that hold area.ts. Each area's routes.ts and guide.ts are optional. The output imports
// them and lists their routes, home slots, guide steps and "Other views" entries, each carrying the area's feature. Home slots and
// entries also carry the area's folder, which breaks ties in their order; guide steps carry it so that the guide-file check can name
// the file of a malformed one.
import fs from 'node:fs';
import path from 'node:path';

import { GENERATED_HEADER, GeneratorError } from './common.mjs';

export const OUTPUT = 'areas.ts';
/** The folder of the shell itself: it holds the types an area exports, and is no area. */
const SHELL = 'shell';

export function areaFolders(webDir) {
  const base = path.join(webDir, 'src', 'app');
  if (!fs.existsSync(base)) return [];
  return fs
    .readdirSync(base, { withFileTypes: true })
    .filter((entry) => entry.isDirectory() && entry.name !== SHELL)
    .map((entry) => entry.name)
    .sort((a, b) => (a < b ? -1 : a > b ? 1 : 0));
}

export function areasSource(webDir) {
  const base = path.join(webDir, 'src', 'app');
  const areas = [];
  for (const folder of areaFolders(webDir)) {
    const has = (name) => fs.existsSync(path.join(base, folder, `${name}.ts`));
    if (!has('area')) {
      if (has('routes') || has('guide')) {
        throw new GeneratorError(`areas: web/src/app/${folder} holds routes.ts or guide.ts but no area.ts`);
      }
      continue;
    }
    areas.push({ folder, routes: has('routes'), guide: has('guide') });
  }
  const imports = [
    "import { entriesOf, guideOf, routesOf, slotsOf, sortEntries, sortSlots } from '../app/shell/area';",
    "import type { AreaGuideStep, AreaRoute, AreaViewEntry, HomeSlot } from '../app/shell/area';",
  ];
  const routeLines = [];
  const slotLines = [];
  const guideLines = [];
  const entryLines = [];
  areas.forEach((area, index) => {
    imports.push(`import { area as area${index} } from '../app/${area.folder}/area';`);
    slotLines.push(`  ...slotsOf('${area.folder}', area${index}),`);
    entryLines.push(`  ...entriesOf('${area.folder}', area${index}),`);
    if (area.routes) {
      imports.push(`import { routes as routes${index} } from '../app/${area.folder}/routes';`);
      routeLines.push(`  ...routesOf(area${index}, routes${index}),`);
    }
    if (area.guide) {
      imports.push(`import { guide as guide${index} } from '../app/${area.folder}/guide';`);
      guideLines.push(`  guideOf('${area.folder}', area${index}, guide${index}),`);
    }
  });
  const list = (lines) => (lines.length === 0 ? '[]' : `[\n${lines.join('\n')}\n]`);
  return (
    `${GENERATED_HEADER}\n${imports.join('\n')}\n\n` +
    `export const areaRoutes: AreaRoute[] = ${list(routeLines)};\n\n` +
    `export const homeSlots: HomeSlot[] = sortSlots(${list(slotLines)});\n\n` +
    `export const guideSteps: AreaGuideStep[] = ${list(guideLines)};\n\n` +
    `export const viewEntries: AreaViewEntry[] = sortEntries(${list(entryLines)});\n`
  );
}

export function generateAreas({ webDir }) {
  return [{ name: OUTPUT, content: areasSource(webDir) }];
}
