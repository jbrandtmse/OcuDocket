import type { LogEntry, PackList } from '../src/generated/api';

export const SHIP_LINES: number;
export const WAIT_LINES: number;
export function packList(): PackList;
export function packListAnswer(): { asOf: string; asOfText: string; dataset: string; stateVersion: string; data: LogEntry[] };
