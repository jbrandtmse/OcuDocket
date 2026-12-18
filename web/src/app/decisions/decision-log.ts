/** The router path of the decision log, the view a link to it opens, while the status lists the `log` feature; null while it does not. */
export function decisionLogPath(features: readonly string[]): string | null {
  return features.includes('log') ? '/log' : null;
}
