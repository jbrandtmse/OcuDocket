// Types and the one client: one TypeScript type per schema of the contract bundle (ci/contract.py bundle) and one ApiClient
// method per operationId. The client is the only code of the screen that calls the network.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';

import { GENERATED_HEADER, GeneratorError, jsonAscii, runCi } from './common.mjs';

export const OUTPUT = 'api.ts';

const ANNOTATIONS = new Set(['description', 'title', 'format', 'pattern', 'example', 'examples', 'default', 'deprecated', 'summary', 'minimum', 'maximum', 'minLength', 'maxLength', 'minItems', 'maxItems', 'uniqueItems', 'readOnly', 'writeOnly', '$comment']);
const SCHEMA_KEYS = new Set(['type', 'enum', 'const', 'oneOf', 'anyOf', 'allOf', 'properties', 'required', 'additionalProperties', 'items', '$ref', 'nullable']);
const HTTP_METHODS = ['get', 'put', 'post', 'delete', 'patch', 'head', 'options'];

function fail(pointer, message) {
  throw new GeneratorError(`api: ${pointer}: ${message}`);
}

const pointerPart = (key) => String(key).replace(/~/g, '~0').replace(/\//g, '~1');
const isIdentifier = (name) => /^[A-Za-z_$][A-Za-z0-9_$]*$/.test(name);
const wrap = (code) => (/[|&]/.test(code) && !/^\(.*\)$/.test(code) ? `(${code})` : code);

function refName(ref, pointer) {
  const match = /^#\/components\/schemas\/([A-Za-z0-9_.-]+)$/.exec(ref);
  if (!match) fail(pointer, `the reference "${ref}" is not an internal schema reference`);
  return match[1].replace(/[^A-Za-z0-9_]/g, '_');
}

/** The TypeScript type of a schema. */
export function typeOf(schema, pointer) {
  if (schema === null || typeof schema !== 'object' || Array.isArray(schema)) fail(pointer, 'a schema must be an object');
  for (const key of Object.keys(schema)) {
    if (!SCHEMA_KEYS.has(key) && !ANNOTATIONS.has(key) && !key.startsWith('x-')) fail(`${pointer}/${pointerPart(key)}`, `the keyword "${key}" is not handled`);
  }
  if (schema.$ref !== undefined) return refName(schema.$ref, `${pointer}/$ref`);
  let code;
  if (schema.const !== undefined) {
    code = jsonAscii(schema.const);
  } else if (schema.enum !== undefined) {
    if (!Array.isArray(schema.enum) || schema.enum.length === 0) fail(`${pointer}/enum`, 'an enum must be a non-empty array');
    code = schema.enum.map((value) => jsonAscii(value)).join(' | ');
  } else if (schema.oneOf !== undefined || schema.anyOf !== undefined) {
    const key = schema.oneOf !== undefined ? 'oneOf' : 'anyOf';
    if (!Array.isArray(schema[key]) || schema[key].length === 0) fail(`${pointer}/${key}`, `${key} must be a non-empty array`);
    code = schema[key].map((member, i) => typeOf(member, `${pointer}/${key}/${i}`)).join(' | ');
  } else if (schema.allOf !== undefined) {
    if (!Array.isArray(schema.allOf) || schema.allOf.length === 0) fail(`${pointer}/allOf`, 'allOf must be a non-empty array');
    code = schema.allOf.map((member, i) => wrap(typeOf(member, `${pointer}/allOf/${i}`))).join(' & ');
  } else if (Array.isArray(schema.type)) {
    code = schema.type.map((type) => typeOf({ ...schema, type }, pointer)).join(' | ');
  } else if (schema.type === undefined) {
    code = schema.properties !== undefined ? objectType(schema, pointer) : 'unknown';
  } else {
    switch (schema.type) {
      case 'string':
        code = 'string';
        break;
      case 'integer':
      case 'number':
        code = 'number';
        break;
      case 'boolean':
        code = 'boolean';
        break;
      case 'null':
        code = 'null';
        break;
      case 'array':
        if (schema.items === undefined || Array.isArray(schema.items)) fail(`${pointer}/items`, 'an array needs one items schema');
        code = `${wrap(typeOf(schema.items, `${pointer}/items`))}[]`;
        break;
      case 'object':
        code = objectType(schema, pointer);
        break;
      default:
        fail(`${pointer}/type`, `the type "${schema.type}" is not handled`);
    }
  }
  return schema.nullable === true ? `${code} | null` : code;
}

function objectType(schema, pointer) {
  const extra = schema.additionalProperties;
  if (schema.properties === undefined) {
    if (extra === undefined || extra === true) return 'Record<string, unknown>';
    if (extra === false) return 'Record<string, never>';
    return `Record<string, ${typeOf(extra, `${pointer}/additionalProperties`)}>`;
  }
  if (extra !== undefined && extra !== false && extra !== true) fail(`${pointer}/additionalProperties`, 'properties together with a schema for additional properties are not handled');
  const required = new Set(schema.required ?? []);
  const members = Object.entries(schema.properties).map(([name, member]) => {
    const key = isIdentifier(name) ? name : jsonAscii(name);
    return `${key}${required.has(name) ? '' : '?'}: ${typeOf(member, `${pointer}/properties/${pointerPart(name)}`)}`;
  });
  return `{ ${members.join('; ')} }`;
}

function resolveRef(bundle, ref, pointer) {
  const parts = ref.replace(/^#\//, '').split('/');
  let node = bundle;
  for (const part of parts) {
    node = node?.[part.replace(/~1/g, '/').replace(/~0/g, '~')];
  }
  if (node === undefined) fail(pointer, `the reference "${ref}" does not resolve`);
  return node;
}

function parameterList(bundle, operation, pathItem, pointer) {
  const list = [...(pathItem.parameters ?? []), ...(operation.parameters ?? [])];
  return list.map((parameter, i) => {
    const resolved = parameter.$ref ? resolveRef(bundle, parameter.$ref, `${pointer}/parameters/${i}`) : parameter;
    if (!['path', 'query', 'header'].includes(resolved.in)) fail(`${pointer}/parameters/${i}`, `a ${resolved.in} parameter is not handled`);
    return { name: resolved.name, in: resolved.in, required: resolved.in === 'path' || resolved.required === true, type: typeOf(resolved.schema ?? {}, `${pointer}/parameters/${i}/schema`) };
  });
}

function usesToken(security) {
  return Array.isArray(security) && security.some((requirement) => Object.hasOwn(requirement, 'token'));
}

/**
 * The text of api.ts for a contract bundle (a parsed OpenAPI document). The transport text is placed before the client: the screen's
 * own by default, or another package's (the MCP server's imports its own ApiTransport).
 */
export function apiSource(bundle, transport = CLIENT_BASE) {
  const schemas = bundle.components?.schemas ?? {};
  const out = [GENERATED_HEADER];
  for (const name of Object.keys(schemas).sort()) {
    const pointer = `#/components/schemas/${pointerPart(name)}`;
    out.push(`export type ${refName(`#/components/schemas/${name}`, pointer)} = ${typeOf(schemas[name], pointer)};\n`);
  }
  const base = bundle.servers?.[0]?.url ?? '';
  const methods = [];
  const seen = new Set();
  for (const route of Object.keys(bundle.paths ?? {}).sort()) {
    const pathItem = bundle.paths[route];
    for (const verb of HTTP_METHODS) {
      const operation = pathItem[verb];
      if (!operation) continue;
      const pointer = `#/paths/${pointerPart(route)}/${verb}`;
      const id = operation.operationId;
      if (typeof id !== 'string' || !isIdentifier(id)) fail(`${pointer}/operationId`, 'an operation needs an operationId that is an identifier');
      if (seen.has(id)) fail(`${pointer}/operationId`, `the operationId "${id}" is used twice`);
      seen.add(id);
      const parameters = parameterList(bundle, operation, pathItem, pointer);
      const args = [];
      for (const p of parameters.filter((x) => x.in === 'path')) args.push(`${p.name}: ${p.type}`);
      let body = '';
      if (operation.requestBody) {
        const schema = operation.requestBody.content?.['application/json']?.schema;
        if (!schema) fail(`${pointer}/requestBody`, 'only a JSON request body is handled');
        args.push(`body: ${typeOf(schema, `${pointer}/requestBody/content/application~1json/schema`)}`);
        body = 'body';
      }
      for (const place of ['query', 'header']) {
        const members = parameters.filter((x) => x.in === place);
        if (members.length === 0) continue;
        const anyRequired = members.some((x) => x.required);
        args.push(`${place}${anyRequired ? '' : '?'}: { ${members.map((x) => `${jsonAscii(x.name)}${x.required ? '' : '?'}: ${x.type}`).join('; ')} }`);
      }
      const success = Object.keys(operation.responses ?? {}).filter((code) => /^2[0-9][0-9]$/.test(code)).sort()[0];
      const content = success ? operation.responses[success].content?.['application/json']?.schema : undefined;
      const result = content ? typeOf(content, `${pointer}/responses/${success}/content/application~1json/schema`) : 'void';
      const security = operation.security ?? bundle.security;
      const template = `${base}${route}`.replace(/\{([^}]+)\}/g, (_, name) => `\${encodeURIComponent(${name})}`);
      const request = [
        `method: ${jsonAscii(verb.toUpperCase())}`,
        `path: \`${template}\``,
        `auth: ${usesToken(security)}`,
        body ? 'body' : null,
        parameters.some((x) => x.in === 'query') ? 'query' : null,
        parameters.some((x) => x.in === 'header') ? 'header' : null,
      ].filter(Boolean);
      methods.push(`  ${id}(${args.join(', ')}): Promise<${result}> {\n    return this.send<${result}>({ ${request.join(', ')} });\n  }\n`);
    }
  }
  out.push(transport);
  out.push(`export class ApiClient extends ApiTransport {\n${methods.join('\n')}}\n`);
  return out.join('\n');
}

const CLIENT_BASE = `/** An answer that is not a success: the HTTP status and, when the body is the error shape, its code. */
export class ApiError extends Error {
  constructor(
    readonly status: number,
    readonly code: string | null,
  ) {
    super(\`The call answered \${status}\`);
  }
}

export interface ApiClientOptions {
  /** The access token to send as a Bearer token, or null when there is none. */
  readonly token?: () => string | null;
  /** The channel header of a press. The screen's is 'screen'. */
  readonly channel?: 'screen' | 'mcp';
}

interface ApiRequest {
  readonly method: string;
  readonly path: string;
  readonly auth: boolean;
  readonly body?: unknown;
  readonly query?: Readonly<Record<string, string | number | boolean | undefined>>;
  readonly header?: Readonly<Record<string, string | number | boolean | undefined>>;
}

class ApiTransport {
  constructor(private readonly options: ApiClientOptions = {}) {}

  protected async send<T>(request: ApiRequest): Promise<T> {
    const headers: Record<string, string> = { 'X-OcuDocket-Channel': this.options.channel ?? 'screen' };
    for (const [name, value] of Object.entries(request.header ?? {})) {
      if (value !== undefined) headers[name] = String(value);
    }
    const token = request.auth ? this.options.token?.() : null;
    if (token) headers['Authorization'] = \`Bearer \${token}\`;
    let body: string | undefined;
    if (request.body !== undefined) {
      headers['Content-Type'] = 'application/json';
      body = JSON.stringify(request.body);
    }
    const parameters = new URLSearchParams();
    for (const [name, value] of Object.entries(request.query ?? {})) {
      if (value !== undefined) parameters.set(name, String(value));
    }
    const query = parameters.toString();
    const response = await fetch(query === '' ? request.path : \`\${request.path}?\${query}\`, { method: request.method, headers, body });
    const text = await response.text();
    if (!response.ok) {
      let code: string | null = null;
      try {
        const parsed: unknown = JSON.parse(text);
        if (parsed !== null && typeof parsed === 'object' && 'code' in parsed && typeof parsed.code === 'string') code = parsed.code;
      } catch {
        code = null;
      }
      throw new ApiError(response.status, code);
    }
    return (text === '' ? undefined : JSON.parse(text)) as T;
  }
}
`;

export function generateApi({ root, transport }) {
  const folder = fs.mkdtempSync(path.join(process.env.TMPDIR || os.tmpdir(), 'ocd-api-'));
  try {
    const file = path.join(folder, 'bundle.json');
    runCi(root, 'contract.py', ['bundle', file, root]);
    let bundle;
    try {
      bundle = JSON.parse(fs.readFileSync(file, 'utf8'));
    } catch (error) {
      throw new GeneratorError(`api: the contract bundle is not JSON: ${error.message}`);
    }
    return [{ name: OUTPUT, content: apiSource(bundle, transport) }];
  } finally {
    fs.rmSync(folder, { recursive: true, force: true });
  }
}
