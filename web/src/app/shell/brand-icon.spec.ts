import { TestBed } from '@angular/core/testing';
import { icons } from 'lucide';
import { describe, expect, it } from 'vitest';

import { strings } from '../../generated/strings';
import { BrandComponent } from './brand.component';
import { ICON_NAMES, ICON_NODES, ICON_TAGS, IconComponent, IconName, IconSize } from './icon.component';

const pascal = (name: string): string => name.replace(/(^|-)([a-z])/g, (_whole: string, _dash: string, letter: string) => letter.toUpperCase());

async function renderIcon(name: IconName, size?: IconSize): Promise<HTMLElement> {
  const fixture = TestBed.createComponent(IconComponent);
  fixture.componentRef.setInput('name', name);
  if (size) fixture.componentRef.setInput('size', size);
  await fixture.whenStable();
  return fixture.nativeElement as HTMLElement;
}

describe('ocu-icon', () => {
  it('admits exactly the eight icons of the screen', () => {
    expect([...ICON_NAMES].sort()).toEqual(['check', 'chevron-left', 'chevron-right', 'clock', 'external-link', 'info', 'loader-circle', 'triangle-alert']);
    expect(Object.keys(ICON_NODES).sort()).toEqual([...ICON_NAMES].sort());
    // @ts-expect-error a ninth name is not an IconName
    const other: IconName = 'bell';
    void other;
  });

  for (const name of ICON_NAMES) {
    it(`draws ${name} as one outline svg in the current color, one element per node of the Lucide icon`, async () => {
      const lucideNodes = (icons as unknown as Record<string, ReadonlyArray<readonly [string, Record<string, string | number>]>>)[pascal(name)];
      expect(lucideNodes, `Lucide has no ${name}`).toBeDefined();
      for (const [tag] of lucideNodes) expect(ICON_TAGS as readonly string[], `${name} has a <${tag}> node that ocu-icon does not draw`).toContain(tag);
      const host = await renderIcon(name);
      const svgs = host.querySelectorAll('svg');
      expect(svgs.length).toBe(1);
      const svg = svgs[0];
      expect(svg.getAttribute('viewBox')).toBe('0 0 24 24');
      expect(svg.getAttribute('fill')).toBe('none');
      expect(svg.getAttribute('stroke')).toBe('currentColor');
      expect(svg.getAttribute('stroke-width')).toBe('2');
      expect(svg.getAttribute('stroke-linecap')).toBe('round');
      expect(svg.getAttribute('stroke-linejoin')).toBe('round');
      expect(svg.getAttribute('aria-hidden')).toBe('true');
      expect(svg.getAttribute('focusable')).toBe('false');
      const drawn = Array.from(svg.children);
      expect(drawn.map((element) => element.tagName.toLowerCase())).toEqual(lucideNodes.map(([tag]) => tag));
      lucideNodes.forEach(([, attributes], index) => {
        for (const [attribute, value] of Object.entries(attributes)) expect(drawn[index].getAttribute(attribute), `${name} node ${index} ${attribute}`).toBe(String(value));
        expect(drawn[index].getAttributeNames().filter((attribute) => !attribute.startsWith('_ng')).sort()).toEqual(Object.keys(attributes).sort());
      });
    });
  }

  it('takes its size from icon-sm, icon-md or icon-lg, md by default', async () => {
    expect((await renderIcon('check')).querySelector('svg')?.getAttribute('class')).toBe('md');
    for (const size of ['sm', 'md', 'lg'] as const) expect((await renderIcon('check', size)).querySelector('svg')?.getAttribute('class')).toBe(size);
  });
});

describe('ocu-brand', () => {
  async function renderBrand(): Promise<HTMLElement> {
    const fixture = TestBed.createComponent(BrandComponent);
    await fixture.whenStable();
    return fixture.nativeElement as HTMLElement;
  }

  it('reads "OcuDocket" as one word: two adjacent spans, "Ocu" then "Docket", from the catalog', async () => {
    const element = await renderBrand();
    const wordmark = element.querySelector('.wordmark') as HTMLElement;
    const parts = Array.from(wordmark.children);
    expect(parts.map((part) => part.textContent)).toEqual([strings['shell.brand.ocu'], strings['shell.brand.docket']]);
    expect(wordmark.textContent).toBe('OcuDocket');
    expect(element.textContent).toBe('OcuDocket');
    expect(wordmark.childNodes.length).toBe(2);
    expect(wordmark.classList.contains('type-wordmark')).toBe(true);
  });

  it('shows the mark with empty alt text: the light file, and the dark one for dark mode', async () => {
    const element = await renderBrand();
    const image = element.querySelector('picture > img') as HTMLImageElement;
    expect(image.getAttribute('alt')).toBe('');
    expect(image.getAttribute('src')).toBe('OcuDocket-Mark-light.png');
    const sources = Array.from(element.querySelectorAll('picture > source'));
    expect(sources.length).toBe(1);
    expect(sources[0].getAttribute('media')).toBe('(prefers-color-scheme: dark)');
    expect(sources[0].getAttribute('srcset')).toBe('OcuDocket-Mark-dark.png');
  });
});
