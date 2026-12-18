// The five read tools and the one approve tool. Each read tool makes ONE call of the generated client and returns the API's answer
// as one text block, unchanged (the on-time tool keeps only its KPI). A failure is a tool error carrying the API's error body, or one
// fixed line. The tool descriptions are the contract's summaries, word for word, except the on-time tool's, which names the one KPI
// it keeps. The approve tool sends the contract's one Approve for an option and an amount the person names, after it has checked them
// against the decision as the API serves it; when the API refuses the press as not open it adds the current decision list. The server
// holds no figure or sort of its own, and no check or sentence but the approve tool's guard lines (lines.ts), which compare a request
// with what the API served.
import { McpServer } from '@modelcontextprotocol/server';
import type { CallToolResult } from '@modelcontextprotocol/server';
import { z } from 'zod';
import type { ApiClient } from '../generated/api.ts';
import { amountForNone, amountRequired, partsMissing, UID_MISSING, unknownOption, wrongAmount } from './lines.ts';
import { ApiError } from './transport.ts';

/** The id of the on-time KPI (the KPI's name in the product). */
export const ON_TIME_KPI_ID = 'OcuOnTime';

function text(value: string, isError: boolean): CallToolResult {
  return isError ? { isError: true, content: [{ type: 'text', text: value }] } : { content: [{ type: 'text', text: value }] };
}

function failure(error: unknown): string {
  if (error instanceof ApiError) return error.text;
  return error instanceof Error ? error.message : String(error);
}

function refusal(...blocks: string[]): CallToolResult {
  return { isError: true, content: blocks.map((block) => ({ type: 'text' as const, text: block })) };
}

async function answerWith(call: () => Promise<unknown>): Promise<CallToolResult> {
  try {
    return text(JSON.stringify(await call()), false);
  } catch (error) {
    return text(failure(error), true);
  }
}

interface ApproveArguments {
  readonly uid: string;
  readonly optionId?: string | undefined;
  readonly amountShown?: string | null | undefined;
}

/**
 * The approve tool. The request is checked before any call (the uid, the option, the amount stated), then against one read of the
 * decision (the option is one of its options, the amount is the option's served amount, null for an option with none), then it is
 * pressed once with the body the screen sends. A press the API refuses as not open comes back with the list of decisions as it stands.
 */
async function approve(client: ApiClient, request: ApproveArguments): Promise<CallToolResult> {
  const { uid, optionId, amountShown } = request;
  if (uid === '' || uid === '.' || uid === '..') return text(UID_MISSING, true);
  const noOption = optionId === undefined || optionId === '';
  if (noOption || amountShown === undefined) return text(partsMissing(noOption, amountShown === undefined), true);

  let served: string | null;
  try {
    const option = (await client.getDecision(uid)).data.options.find((candidate) => candidate.id === optionId);
    if (option === undefined) return text(unknownOption(optionId), true);
    served = option.amount?.value ?? null;
  } catch (error) {
    return text(failure(error), true);
  }
  if (served !== amountShown) {
    if (served === null) return text(amountForNone(optionId), true);
    return text(amountShown === null ? amountRequired(optionId) : wrongAmount(optionId), true);
  }

  try {
    return text(JSON.stringify(await client.approveDecision(uid, { optionId, amountShown })), false);
  } catch (error) {
    const own = failure(error);
    if (!(error instanceof ApiError) || error.code !== 'not-open') return text(own, true);
    try {
      return refusal(own, JSON.stringify(await client.listDecisions()));
    } catch (listing) {
      return refusal(own, failure(listing));
    }
  }
}

export function registerTools(server: McpServer, client: ApiClient): void {
  server.registerTool(
    'list_decisions',
    { description: 'The decision list: the count of open decisions and the deadline groups.', inputSchema: z.object({}) },
    () => answerWith(() => client.listDecisions()),
  );

  server.registerTool(
    'get_decision',
    {
      description: 'One decision as it stands, open, settled or failed.',
      inputSchema: z.object({ uid: z.string().describe('The uid of the decision.') }),
    },
    ({ uid }) => answerWith(() => client.getDecision(uid)),
  );

  server.registerTool(
    'get_next_expiring_lot',
    {
      description: 'The part\'s next lot to expire that can ship, with the lots left out.',
      inputSchema: z.object({
        part: z.string().describe('The part to look up.'),
        asOf: z.string().optional().describe('The date to work from; the install\'s as-of date when it is left out.'),
        minimumDays: z.number().optional().describe('The days a lot must still last; 21 when it is left out.'),
      }),
    },
    ({ part, asOf, minimumDays }) => answerWith(() => client.getNextExpiringLot({ part, asOf, minimumDays })),
  );

  server.registerTool(
    'get_on_time_share',
    {
      description: 'The KPIs at the install\'s as-of date, each with its figure, rows and definition. Only the KPI OcuOnTime, the on-time share by supplier, is kept.',
      inputSchema: z.object({}),
    },
    () =>
      answerWith(async () => {
        const answer = await client.listKpis();
        return { ...answer, data: answer.data.filter((kpi) => kpi.id === ON_TIME_KPI_ID) };
      }),
  );

  server.registerTool(
    'get_storm_warning',
    { description: 'The humidity readings and the warnings.', inputSchema: z.object({}) },
    () => answerWith(() => client.getHumidity()),
  );

  server.registerTool(
    'approve_decision',
    {
      description: 'Approve an option of an open decision, resting on the option and the amount shown.',
      inputSchema: z.object({
        uid: z.string().describe('The uid of the decision.'),
        optionId: z.string().optional(),
        amountShown: z
          .string()
          .nullable()
          .optional()
          .describe('The amount the reader was shown, as a decimal string with two places; null states that the option has none.'),
      }),
    },
    (request) => approve(client, request),
  );
}
