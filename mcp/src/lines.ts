// The server's own lines: what the server says when it cannot start or cannot reach the API, and the approve tool's guard lines for a
// request it refuses before the press. Everything else a tool says is the API's. The canned request (canned-request.mjs) says its own
// two lines here too: what it says when the packages are missing and when the client cannot be generated.

export function notSet(name: string): string {
  return `${name} is not set.`;
}

export const BAD_URL = 'OCUDOCKET_MCP_URL is not an http or https address.';

export function signInRefused(status: number): string {
  return `The sign-in to OcuDocket was refused (HTTP ${status}).`;
}

export function noAnswer(origin: string): string {
  return `OcuDocket did not answer at ${origin}.`;
}

export function answeredStatus(status: number): string {
  return `OcuDocket answered HTTP ${status}.`;
}

// The approve tool's own lines: what it says when it refuses a request before the API is asked, or after one read of the decision.
// None of them states the option's served amount or lists the options: the person repeats what they were shown.
const NOTHING_APPROVED = 'Nothing was approved.';

export const UID_MISSING = `The uid of the decision is missing or is not a uid. ${NOTHING_APPROVED}`;

const OPTION_MISSING = 'The option is missing.';
const AMOUNT_MISSING = "The amount is missing: repeat the option's amount, or send null for an option that has none.";

/** The line for a request that lacks the option, the amount or both: it names every missing part. */
export function partsMissing(option: boolean, amount: boolean): string {
  return [...(option ? [OPTION_MISSING] : []), ...(amount ? [AMOUNT_MISSING] : []), NOTHING_APPROVED].join(' ');
}

export function unknownOption(optionId: string): string {
  return `The option ${optionId} is not an option of this decision. ${NOTHING_APPROVED}`;
}

export function wrongAmount(optionId: string): string {
  return `The amount is not the amount of the option ${optionId}. ${NOTHING_APPROVED}`;
}

export function amountRequired(optionId: string): string {
  return `The option ${optionId} has an amount: repeat it. ${NOTHING_APPROVED}`;
}

export function amountForNone(optionId: string): string {
  return `The option ${optionId} has no amount: send null to state that it has none. ${NOTHING_APPROVED}`;
}

// The canned request's own lines.
export const PACKAGES_MISSING = "The MCP server's packages are not installed. Run npm ci in the mcp folder, then run this command again.";

export const CLIENT_NOT_GENERATED = 'The API client could not be generated from the contract; the message below says why. Generating it needs Python 3 (python3 on the PATH).';

// The server's start without the generated client.
export const CLIENT_MISSING = 'The API client is missing: run the canned request or node tools/generate.mjs in the mcp folder.';
