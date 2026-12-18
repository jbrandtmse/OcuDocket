import type { ShellApi } from '../shell/shell-api';

/**
 * The id of the log entry whose pack list the result notice can open: `logEntry`, when reading the decision `uid` answers that it is
 * settled, names that same log entry, and carries a pack list in its record (a JSON null is none). Null when it does not, and when the read fails: a
 * failed read leaves the notice as it is.
 */
export async function packListEntry(api: Pick<ShellApi, 'getDecision'>, uid: string, logEntry: string): Promise<string | null> {
  try {
    const { data } = await api.getDecision(uid);
    return data.state === 'settled' && data.logEntry === logEntry && data.record?.packList != null ? logEntry : null;
  } catch {
    return null;
  }
}
