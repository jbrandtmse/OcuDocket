import { ChangeDetectionStrategy, Component, computed, inject, input } from '@angular/core';

/**
 * The shell's one live region: a polite status host with no box of its own whose content is projected. A view puts it in its
 * template once, where its progress lines and notices come and go, and it stays in the page from the first render, so a screen
 * reader hears each change of its content. The notice and progress components carry no role of their own. A region that stands
 * inside another (a button's progress swap inside a notice, say) is only a wrapper: it has no role, so no status stands in a status
 * and the outer one announces what changes inside it. A quiet host only wraps as well (used where another region already in the page
 * speaks its words), and a host inside a quiet one sees an ancestor, so it is quiet too.
 */
@Component({
  selector: 'ocu-status',
  changeDetection: ChangeDetectionStrategy.OnPush,
  templateUrl: './status.component.html',
  styleUrl: './status.component.css',
  host: { '[attr.role]': 'live() ? "status" : null', '[attr.aria-live]': 'live() ? "polite" : null' },
})
export class StatusComponent {
  /** True for a host that only wraps: its words are spoken by a region elsewhere in the page. */
  readonly quiet = input(false);

  private readonly nested = inject(StatusComponent, { optional: true, skipSelf: true }) !== null;
  /** False when another region is an ancestor of this one, or the host is quiet. */
  protected readonly live = computed(() => !this.nested && !this.quiet());
}
