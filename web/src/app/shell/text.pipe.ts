import { Pipe, PipeTransform } from '@angular/core';

import { StringKey, strings } from '../../generated/strings';

/**
 * The text with each {name} placeholder filled from the parameters, as the server's renderer reads a placeholder: everything
 * between the braces is its name. A placeholder with no parameter of its own (an inherited member does not count) stays as it is.
 */
export function fill(text: string, parameters: Readonly<Record<string, string | number>>): string {
  return text.replace(/\{([^{}]+)\}/g, (whole: string, name: string) => (Object.hasOwn(parameters, name) ? String(parameters[name]) : whole));
}

/**
 * The catalog template split at its first {name}: the text before it and the text after it, as the catalog has them. A
 * template with no such placeholder has all its text before and none after.
 */
export function around(key: StringKey, name: string): { readonly before: string; readonly after: string } {
  const text: string = strings[key];
  const at = text.indexOf(`{${name}}`);
  return at < 0 ? { before: text, after: '' } : { before: text.slice(0, at), after: text.slice(at + name.length + 2) };
}

/** The one way a template shows a catalog string: `{{ 'shell.header.as-of' | ocuText: { date: value } }}`. */
@Pipe({ name: 'ocuText' })
export class TextPipe implements PipeTransform {
  transform(key: StringKey, parameters: Readonly<Record<string, string | number>> = {}): string {
    return fill(strings[key], parameters);
  }
}
