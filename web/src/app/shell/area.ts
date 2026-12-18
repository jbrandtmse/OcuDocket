import type { Route, Routes } from '@angular/router';
import type { Type } from '@angular/core';

import type { StringKey } from '../../generated/strings';

/** The fixed places on the home view, top to bottom. An area's slot takes one of these values as its `order`. */
export const HOME_SLOT_ORDER = {
  decisionCount: 10,
  decisionList: 20,
  todo: 30,
  kpis: 40,
  taskWays: 50,
  otherViews: 60,
} as const;

/** The fixed order of the entries under "Other views": the area that owns an entry takes its value as the entry's `order`. */
export const VIEW_ENTRY_ORDER = {
  decisionLog: 10,
  settings: 20,
  dashboards: 30,
  feedHealth: 40,
} as const;

/**
 * An entry of "Other views" that an area declares. `opens` is a router path of the screen or the address of a new browser tab; `under`
 * is an optional component that renders one muted line under the entry's link, in the same cell.
 */
export interface ViewEntry {
  readonly order: number;
  readonly label: StringKey;
  readonly opens: { readonly route: string } | { readonly newTab: string };
  readonly under?: Type<unknown>;
}

/**
 * What a screen area exports. An area is a folder under web/src/app/ that holds area.ts (exporting `area`), and optionally
 * routes.ts (exporting `routes`) and guide.ts (exporting `guide`). The generated areas.ts gathers them; no shared file is edited.
 */
export interface AreaInfo {
  /** The feature the status call lists when the area is loaded. Every route, slot, guide step and view entry of the area carries it. */
  readonly feature: string;
  /** The area's place on the home view. Absent when the area has none. */
  readonly slot?: {
    readonly order: number;
    readonly component: () => Promise<Type<unknown>>;
    /** The slot shows only while the guide is on. */
    readonly guideOnly?: boolean;
  };
  /** The area's entry under "Other views". Absent when the area has none. */
  readonly entry?: ViewEntry;
}

/** One step of the guide. The fields beyond id belong to the guide's own story. */
export interface GuideStep {
  readonly id: string;
  readonly [field: string]: unknown;
}

export type AreaRoute = Route & { readonly feature: string };

export interface HomeSlot {
  readonly folder: string;
  readonly feature: string;
  readonly order: number;
  readonly component: () => Promise<Type<unknown>>;
  readonly guideOnly?: boolean;
}

export type AreaViewEntry = ViewEntry & { readonly folder: string; readonly feature: string };

/** A guide step with the area it came from: the feature that lists it and the folder under web/src/app/ that holds its guide file. */
export type AreaGuideStep = GuideStep & { readonly feature: string; readonly folder: string };

export function routesOf(areaInfo: AreaInfo, routes: Routes): AreaRoute[] {
  return routes.map((route) => ({ ...route, feature: areaInfo.feature }));
}

export function slotsOf(folder: string, areaInfo: AreaInfo): HomeSlot[] {
  const slot = areaInfo.slot;
  return slot ? [{ folder, feature: areaInfo.feature, order: slot.order, component: slot.component, ...(slot.guideOnly ? { guideOnly: true } : {}) }] : [];
}

export function entriesOf(folder: string, areaInfo: AreaInfo): AreaViewEntry[] {
  return areaInfo.entry ? [{ ...areaInfo.entry, folder, feature: areaInfo.feature }] : [];
}

export function guideOf(folder: string, areaInfo: AreaInfo, step: GuideStep): AreaGuideStep {
  return { ...step, feature: areaInfo.feature, folder };
}

/** The slots by order, then by folder name. */
export function sortSlots(slots: readonly HomeSlot[]): HomeSlot[] {
  return [...slots].sort((a, b) => a.order - b.order || (a.folder < b.folder ? -1 : a.folder > b.folder ? 1 : 0));
}

/** The entries by order, then by folder name. */
export function sortEntries(entries: readonly AreaViewEntry[]): AreaViewEntry[] {
  return [...entries].sort((a, b) => a.order - b.order || (a.folder < b.folder ? -1 : a.folder > b.folder ? 1 : 0));
}

/** The route paths, nested ones included, whose parameters are not at most one `:uid`. */
export function invalidRoutePaths(routes: readonly Route[]): string[] {
  const bad: string[] = [];
  const visit = (list: readonly Route[], prefix: string): void => {
    for (const route of list) {
      const path = prefix === '' ? (route.path ?? '') : `${prefix}/${route.path ?? ''}`;
      const parameters = path.match(/:[^/]*/g) ?? [];
      if (parameters.length > 1 || (parameters.length === 1 && parameters[0] !== ':uid')) {
        bad.push(path);
      }
      if (route.children) {
        visit(route.children, path);
      }
    }
  };
  visit(routes, '');
  return bad;
}
