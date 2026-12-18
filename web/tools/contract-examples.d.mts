// The types of contract-examples.mjs for the component tests, which are type-checked. An envelope is whatever the contract's example holds.
export function exampleOf<T = any>(contractJson: unknown, operationId: string, name: string, status?: string): T;
export function readContract(file: string, webDir?: string): any;
export function readExample<T = any>(file: string, operationId: string, name: string, status?: string, webDir?: string): T;
export function decisionLists(contractJson: unknown): Record<'mustShip' | 'noneLeft' | 'fullPlan' | 'withFailed' | 'withLater' | 'oneDecision', any>;
export function decisionAnswers(contractJson: unknown): Record<'open' | 'settled' | 'failed' | 'withNotes' | 'dueToday' | 'failedProduct' | 'outOfOrder' | 'withoutHide' | 'withWeeks' | 'withShare', any>;
export function rowsAnswers(decisionsJson: unknown, stripJson: unknown): Record<'decisionRows' | 'jobRows' | 'rowNote' | 'chased' | 'wide', any>;
export function pressAnswers(decisionsJson: unknown): Record<'applied' | 'recorded' | 'withMoved' | 'failed' | 'refused' | 'notReady' | 'stopped' | 'noOutcome' | 'gone', any> & {
  errorStatus: Record<'refused' | 'notReady' | 'stopped' | 'noOutcome' | 'gone', number>;
};
export function confirmAnswers(stripJson: unknown): Record<'applied' | 'withMoved' | 'failed', any>;
export function stripAnswers(stripJson: unknown): Record<'mustShip' | 'withLive' | 'withSoftGoods' | 'emptyList' | 'failedJob' | 'failedWarning' | 'confirmed' | 'jobLeft' | 'failedConfirm' | 'noAsk', any>;
export function schemaProblems(documents: Record<string, unknown>, file: string, schema: unknown, value: unknown, at?: string): string[];
