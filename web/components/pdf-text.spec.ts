import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { deflateSync } from 'node:zlib';

import { expect, test } from '@playwright/test';

import { pdfPages } from '../browser/pdf-text';

// The PDF text reader of the browser cases (web/browser/pdf-text.ts), on PDFs that Chromium makes in the test itself from a page it is
// given: no committed binary, no stack and no gallery build, only a Chromium. The cases are the ones the print checks of the decision
// log and the pack list depend on: the text of each page in page order, text that the kerning of a font splits into many runs, a
// ligature, tabular numerals and a contextual hyphen in the bundled Inter (glyphs that Chromium names with an ActualText span), an
// element that repeats on every page, and the page number of a margin box. A caller compares text with its whitespace removed, as
// these cases do. A second block builds a minimal PDF in the test (DW-668): its content stream is deflated, and the stream's last byte
// (the low byte of the Adler-32 checksum) is 0x0d or 0x0a, which the reader keeps because it takes exactly the stream's /Length; the
// data is framed with a line feed or a carriage return and line feed before `endstream`, and /Length is direct or indirect.
const squash = (text: string): string => text.replace(/\s+/g, '');
const SIZE = { width: '8.5in', height: '5in' };

test.describe('pdfPages on a PDF Chromium makes', () => {
  test('reads each page in page order, with none of another page in it', async ({ page }) => {
    await page.setContent(
      '<style>body{font:24px serif} p{margin:0} .page{break-after:page}</style>' +
        '<p class="page">First page: alpha beta gamma</p><p class="page">Second page: delta epsilon</p><p>Third page: zeta eta theta</p>',
    );
    const pages = pdfPages(await page.pdf(SIZE));
    expect(pages).toHaveLength(3);
    expect(squash(pages[0])).toBe(squash('First page: alpha beta gamma'));
    expect(squash(pages[1])).toBe(squash('Second page: delta epsilon'));
    expect(squash(pages[2])).toBe(squash('Third page: zeta eta theta'));
  });

  test('reads text that kerning splits into many runs as the words that were written', async ({ page }) => {
    const kerned = 'AVATAR Tolkien WAVE To Ty Yo Wa We Vo Ta';
    await page.setContent(`<style>body{font:32px serif;font-kerning:normal;text-rendering:optimizeLegibility} p{margin:0}</style><p>${kerned}</p>`);
    const [first] = pdfPages(await page.pdf(SIZE));
    expect(squash(first)).toBe(squash(kerned));
  });

  test('reads a ligature as the letters it stands for, and digits, punctuation and a long line with a break inside it', async ({ page }) => {
    const line = 'The office findings: 14 decisions, $9,999.99 at risk (3 due) - "fluff" & more. ';
    const text = line.repeat(4).trim();
    await page.setContent(`<style>body{font:20px serif;font-variant-ligatures:common-ligatures} p{margin:0;width:6in}</style><p>${text.replace('&', '&amp;')}</p>`);
    const pages = pdfPages(await page.pdf(SIZE));
    expect(pages).toHaveLength(1);
    expect(squash(pages[0])).toBe(squash(text));
  });

  test('reads tabular numerals and a contextual hyphen in Inter, which Chromium names with an ActualText span, as the characters written', async ({ page }) => {
    const inter = readFileSync(resolve('public', 'fonts', 'Inter-Regular.woff2')).toString('base64');
    const text = 'Revenue $1,234.50 for 12 baskets of B-2001';
    await page.setContent(`<style>@font-face{font-family:Inter;src:url(data:font/woff2;base64,${inter}) format('woff2')} body{font:20px Inter;font-variant-numeric:tabular-nums} p{margin:0}</style><p>${text}</p>`);
    expect(await page.evaluate(async () => (await document.fonts.load('20px Inter')).length), 'Inter is loaded').toBeGreaterThan(0);
    const [first] = pdfPages(await page.pdf(SIZE));
    expect(squash(first)).toBe(squash(text));
  });

  test('reads an element that repeats on every page, and the page number a margin box counts, on each page', async ({ page }) => {
    const rows = Array.from({ length: 24 }, (_, at) => `<p class="row">Row ${at + 1} of the list</p>`).join('');
    await page.setContent(
      '<style>@page{margin:1in 0.5in;@bottom-right{content:counter(page);font-size:12px}} body{font:20px serif;margin:0} p{margin:0}' +
        ' .head{position:fixed;top:0;left:0} main{padding-top:0.5in;box-decoration-break:clone} .row{break-inside:avoid;height:0.4in}</style>' +
        `<p class="head">Data as of Friday</p><main>${rows}</main>`,
    );
    const pages = pdfPages(await page.pdf(SIZE));
    expect(pages.length).toBeGreaterThanOrEqual(3);
    let seen = 0;
    for (const [at, text] of pages.entries()) {
      expect(squash(text), `page ${at + 1} repeats the header`).toContain(squash('Data as of Friday'));
      expect(text.split('\n'), `page ${at + 1} has its number`).toContain(String(at + 1));
      seen += (text.match(/Row \d+ of the list/g) ?? []).length;
    }
    expect(seen, 'every row is on exactly one page').toBe(24);
    expect(squash(pages.join('\n'))).toContain(squash('Row 24 of the list'));
  });

  test('reads no text from a page that has none', async ({ page }) => {
    await page.setContent('<style>body{margin:0}</style><div style="height:1in;background:#ccc"></div>');
    expect(pdfPages(await page.pdf(SIZE)).map(squash)).toEqual(['']);
  });
});

// A one-page PDF with a content stream that shows `text`. The page's text is a literal string, so no font map is needed.
interface Built {
  readonly pdf: Buffer;
}

function minimalPdf(text: string, framing: string, length: 'direct' | 'indirect' | 'none', last: number): Built {
  let counter = 0;
  let data = deflateSync(Buffer.from(`BT /F1 12 Tf 10 10 Td (${text} ${counter}) Tj ET`, 'latin1'));
  while (data[data.length - 1] !== last) {
    counter += 1;
    if (counter > 100000) throw new Error(`no deflate stream ends in ${last} within ${counter} tries`);
    data = deflateSync(Buffer.from(`BT /F1 12 Tf 10 10 Td (${text} ${counter}) Tj ET`, 'latin1'));
  }
  const entry = length === 'direct' ? `/Length ${data.length} ` : length === 'indirect' ? '/Length 6 0 R ' : '';
  const head = Buffer.from(
    '%PDF-1.4\n1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n2 0 obj\n<< /Type /Pages /Kids [3 0 R] /Count 1 >>\nendobj\n' +
      '3 0 obj\n<< /Type /Page /Parent 2 0 R /Contents 5 0 R >>\nendobj\n' +
      `5 0 obj\n<< ${entry}/Filter /FlateDecode >>\nstream\n`,
    'latin1',
  );
  const tail = Buffer.from(`${framing}endstream\nendobj\n${length === 'indirect' ? `6 0 obj\n${data.length}\nendobj\n` : ''}trailer\n<< /Root 1 0 R >>\n%%EOF\n`, 'latin1');
  return { pdf: Buffer.concat([head, data, tail]) };
}

test.describe('pdfPages on a PDF whose deflate data ends in a line-end byte', () => {
  for (const [name, last] of [['0x0d', 0x0d], ['0x0a', 0x0a]] as const) {
    for (const [framing, label] of [['\n', 'a line feed'], ['\r\n', 'a carriage return and line feed']] as const) {
      for (const length of ['direct', 'indirect'] as const) {
        test(`reads a stream that ends in ${name}, framed with ${label}, with ${length === 'direct' ? 'a direct' : 'an indirect'} /Length`, () => {
          const built = minimalPdf('Marker text', framing, length, last);
          const framingAt = built.pdf.lastIndexOf(`${framing}endstream`);
          expect(built.pdf[framingAt - 1], 'the byte before the framing, the deflate data\'s last, is the byte under test').toBe(last);
          const pages = pdfPages(built.pdf);
          expect(pages).toHaveLength(1);
          expect(squash(pages[0])).toMatch(/^Markertext\d+$/);
        });
      }
    }
  }

  test('names the object when a stream has no /Length', () => {
    const built = minimalPdf('Marker text', '\n', 'none', 0x0d);
    expect(() => pdfPages(built.pdf)).toThrow('the stream of object 5 has no /Length');
  });
});
