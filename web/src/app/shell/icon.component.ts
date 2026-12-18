import { ChangeDetectionStrategy, Component, computed, input } from '@angular/core';
import { Check, ChevronLeft, ChevronRight, Clock, ExternalLink, Info, LoaderCircle, TriangleAlert } from 'lucide';

/** The eight icons of the screen, by Lucide name. */
export const ICON_NAMES = ['clock', 'check', 'triangle-alert', 'loader-circle', 'info', 'chevron-right', 'chevron-left', 'external-link'] as const;
export type IconName = (typeof ICON_NAMES)[number];
export type IconSize = 'sm' | 'md' | 'lg';

/** The element tags the template draws; a node of another tag would be left out of the icon, so the component test refuses one. */
export const ICON_TAGS = ['path', 'circle', 'line', 'rect', 'polyline'] as const;

export type IconNode = readonly [tag: string, attributes: Readonly<Record<string, string | number | undefined>>];

/** The nodes of each icon, from Lucide 1.84.0's named exports: only these eight reach the bundle. */
export const ICON_NODES: Readonly<Record<IconName, readonly IconNode[]>> = {
  clock: Clock,
  check: Check,
  'triangle-alert': TriangleAlert,
  'loader-circle': LoaderCircle,
  info: Info,
  'chevron-right': ChevronRight,
  'chevron-left': ChevronLeft,
  'external-link': ExternalLink,
};

/** One Lucide outline icon inline, in the current text color: a 24 grid, a 2 stroke, round caps and joins. */
@Component({
  selector: 'ocu-icon',
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './icon.component.html',
  styleUrl: './icon.component.css',
})
export class IconComponent {
  readonly name = input.required<IconName>();
  readonly size = input<IconSize>('md');

  protected readonly nodes = computed(() => ICON_NODES[this.name()]);
}
