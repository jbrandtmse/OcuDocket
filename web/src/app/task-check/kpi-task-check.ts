import type { TaskCheck } from '../../generated/api';
import type { ShellApi } from '../shell/shell-api';

/** The KPI task check of one task (1 or 4) from the API's list; it rejects when the list holds none for the task. */
export async function kpiTaskCheck(api: ShellApi, task: number): Promise<TaskCheck> {
  const found = (await api.listKpiTaskChecks()).data.find((check) => check.task === task);
  if (found === undefined) throw new Error(`the KPI task checks hold none for task ${task}`);
  return found;
}
