/**
 * The names of the events a view reports through `Guide.report(event, detail?)`. A view reports an event only from real API state,
 * never from a guide control. A guide file may name any string; these are the ones the product's own views send. An applied action
 * (`approveApplied`, `confirmApplied`) sends the detail `title`, `figure`, `before` and `after`, each the API's display text. Every
 * event that completes a task step carries a `CheckSummary` (`checkSummary(check)`) as its detail, `taskTwoAnswered` included, which
 * the task 2 view reports once its check has answered: the guide's finish counts the task from that detail alone.
 */
export const GUIDE_EVENT = {
  decisionOpen: 'decision-open',
  approvePressed: 'approve-pressed',
  approveApplied: 'approve-applied',
  confirmPressed: 'confirm-pressed',
  confirmApplied: 'confirm-applied',
  jobRowsOpen: 'job-rows-open',
  logOpen: 'log-open',
  taskTwoAnswered: 'task-two-answered',
} as const;

/** The name of the event a task check reports when its answer has loaded; its detail is `checkSummary(check)`. */
export function taskCheckLoaded(task: number): string {
  return `task-check-loaded-${task}`;
}
