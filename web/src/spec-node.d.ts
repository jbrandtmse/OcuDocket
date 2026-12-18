// The one Node call the component tests make: a source file read by its path from the web folder, for the "never" rules that are
// read from source. The workspace has no Node typings.
declare module 'node:fs' {
  export function readFileSync(path: string, encoding: 'utf8'): string;
}
