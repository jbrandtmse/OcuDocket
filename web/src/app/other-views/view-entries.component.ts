import { NgComponentOutlet } from '@angular/common';
import { ChangeDetectionStrategy, Component, computed, inject } from '@angular/core';
import { RouterLink } from '@angular/router';

import { AreaViewEntry, sortEntries } from '../shell/area';
import { Frame } from '../shell/frame';
import { IconComponent } from '../shell/icon.component';
import { TextPipe } from '../shell/text.pipe';
import { VIEW_ENTRIES } from './entries';

/**
 * The home view's "Other views": a heading and the entries whose area's feature the status lists, in the fixed order, in two columns,
 * with the guide on or hidden. An entry that opens a route is a link to it; one that opens a new tab is a link with the words about the
 * new tab after its name and the external-link icon in the chevron's place, and its area's own `under` line stands under it in the
 * same cell. With no entry present it renders nothing, not even the heading.
 */
@Component({
  selector: 'ocu-view-entries',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [IconComponent, NgComponentOutlet, RouterLink, TextPipe],
  templateUrl: './view-entries.component.html',
  styleUrls: ['../task-check/way.css', './view-entries.component.css'],
})
export class ViewEntriesComponent {
  private readonly frame = inject(Frame);
  private readonly all = inject(VIEW_ENTRIES);

  protected readonly entries = computed<AreaViewEntry[]>(() => sortEntries(this.all.filter((entry) => this.frame.features().includes(entry.feature))));

  /** The route of an entry that opens one, or null. */
  protected route(entry: AreaViewEntry): string | null {
    return 'route' in entry.opens ? entry.opens.route : null;
  }

  /** The address of an entry that opens a new tab, or null. */
  protected newTab(entry: AreaViewEntry): string | null {
    return 'newTab' in entry.opens ? entry.opens.newTab : null;
  }
}
