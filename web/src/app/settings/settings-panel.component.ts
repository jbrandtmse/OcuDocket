import { ChangeDetectionStrategy, Component, computed, effect, inject, signal, untracked } from '@angular/core';
import { RouterLink } from '@angular/router';

import type { MinimumDaysChoice, Setting } from '../../generated/api';
import { ApproveNoticeComponent } from '../decisions/approve-notice.component';
import { decisionLogPath } from '../decisions/decision-log';
import { HomeNoticeValue } from '../decisions/home-notice';
import { ButtonPrimaryComponent, Unavailable } from '../shell/button-primary.component';
import { FailureNoticeComponent } from '../shell/failure-notice.component';
import { Frame } from '../shell/frame';
import { IconComponent } from '../shell/icon.component';
import { PressLock } from '../shell/press-lock';
import { ProgressLineComponent, ProgressWords } from '../shell/progress-line.component';
import { ResultNoticeComponent } from '../shell/result-notice.component';
import { ShellApi } from '../shell/shell-api';
import { StatusComponent } from '../shell/status.component';
import { TextPipe } from '../shell/text.pipe';
import { versionedLoad } from '../shell/versioned-load';
import { ViewComponent } from '../shell/view.component';
import { SettingsPress } from './settings-press';

/**
 * The settings view at `/settings`: the back link, the title, then one container with one row per setting the API serves, in its
 * order. A row holds the setting's name over the muted line of what it affects, and its value at the right; a setting that cannot be
 * changed also says "Set at install" and has no control. The minimum days, while changes are not stopped, also holds its choices as
 * one native radio group of equal segments (the current one checked and drawn in the action fill, with a check), "Saves" and "Shelf
 * life left for stores" under each, and the button "Change to {days} days", which is unavailable with "Choose another value." while
 * the chosen value is the current one, and with no words while another press of the screen is out. Choosing sends nothing; the button
 * sends one change through `SettingsPress`, which says what the row shows next. Every name, value and figure is the API's as served;
 * the only number the screen passes on is the choice's own `days`, as a template parameter and in the press. The settings load when
 * the view opens and again whenever the frame's state version moves, in place; until the first answer a loading line stands where
 * the container will be, and a failed load shows the failure notice, whose "Try again" loads once more and presses nothing. The
 * failure notice that a change left in the row reads the list the same way and then goes. A change answered 503 `no-outcome` leaves
 * a warning notice that says the outcome is not known yet, which goes for good when the list reads the pressed value as current,
 * whether or not changes are stopped.
 */
@Component({
  selector: 'ocu-settings-panel',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [
    ApproveNoticeComponent,
    ButtonPrimaryComponent,
    FailureNoticeComponent,
    IconComponent,
    ProgressLineComponent,
    ResultNoticeComponent,
    RouterLink,
    StatusComponent,
    TextPipe,
    ViewComponent,
  ],
  templateUrl: './settings-panel.component.html',
  styleUrl: './settings-panel.component.css',
})
export class SettingsPanelComponent {
  private readonly api = inject(ShellApi);
  private readonly frame = inject(Frame);
  private readonly lock = inject(PressLock);
  private readonly press = inject(SettingsPress);
  private readonly loaded = versionedLoad<Setting[]>(async () => (await this.api.listSettings()).data);

  protected readonly state = this.loaded.state;
  protected readonly settings = this.loaded.value;
  /** The failure notice's "Try again": the one call that reads the list. */
  protected readonly reload = this.loaded.reload;
  /** The "Try again" of the change's failure notice: the list is read again, and the notice the change left goes once the list has answered. It presses nothing. */
  protected readonly retry = async (): Promise<void> => {
    const shown = this.view();
    await this.loaded.reload();
    if (shown !== null && this.state() === 'ready') this.press.clear(shown);
  };
  protected readonly stopped = this.frame.changesStopped;
  /**
   * What the minimum days' row shows of the press: the press's view, except that a `no-outcome` notice goes once the served list reads
   * the value that was pressed as the current choice (the change was applied after all), and the press is then cleared, so that a
   * later change of the value does not bring the notice back. The list states no more than that value, so a list that still reads
   * the old one keeps the notice, whose log pointer gives the answer.
   */
  protected readonly view = computed(() => {
    const view = this.press.view();
    return view?.kind === 'no-outcome' && this.servedDays() === view.days ? null : view;
  });
  /** The pointer to the decision log, while the status lists the `log` feature. */
  protected readonly logPath = computed(() => decisionLogPath(this.frame.features()));
  protected readonly applied = computed<HomeNoticeValue | null>(() => {
    const view = this.view();
    return view?.kind === 'applied' ? view.notice : null;
  });
  /** The refusal the row shows: the refusal message, or the not-ready message for a not-ready refusal. */
  protected readonly refused = computed<HomeNoticeValue>(() => {
    const view = this.view();
    return view?.kind === 'refused' && view.notReady === true ? { kind: 'refused', notReady: true } : { kind: 'refused' };
  });

  /** The value the reader chose and the current one it was chosen against: it stands only while that current value does, or while a press is out. */
  private readonly picked = signal<{ readonly days: number; readonly base: number } | null>(null);

  /** The choices of the setting that can change, as served, whether or not changes are stopped, or null. */
  private readonly served = computed<readonly MinimumDaysChoice[] | null>(() => this.settings()?.find((setting) => setting.changeable && setting.choices !== undefined)?.choices ?? null);
  /** The days of the served current choice, or null. */
  private readonly servedDays = computed(() => this.served()?.find((choice) => choice.current)?.days ?? null);
  /** The choices of the setting that can change, or null: the row has a control only while changes are not stopped. */
  protected readonly choices = computed<readonly MinimumDaysChoice[] | null>(() => (this.stopped() ? null : this.served()));
  protected readonly current = computed<MinimumDaysChoice | null>(() => this.choices()?.find((choice) => choice.current) ?? null);
  protected readonly chosen = computed<MinimumDaysChoice | null>(() => {
    const choices = this.choices();
    const current = this.current();
    if (choices === null || current === null) return null;
    const picked = this.picked();
    const standing = picked !== null && (picked.base === current.days || this.lock.busy());
    return (standing ? choices.find((choice) => choice.days === picked.days) : undefined) ?? current;
  });
  protected readonly unavailable = computed<Unavailable | null>(() => {
    if (this.chosen()?.days === this.current()?.days) return { reason: 'settings.panel.same' };
    return this.lock.busy() ? {} : null;
  });
  /** The progress line that takes the button's place while the change is out. */
  protected readonly progress = computed<ProgressWords | null>(() => {
    const view = this.view();
    return view?.kind === 'progress' ? { text: 'settings.panel.changing', params: { days: view.days }, later: 'press.progress.later' } : null;
  });

  constructor() {
    effect(() => {
      const view = this.press.view();
      if (view?.kind === 'no-outcome' && this.servedDays() === view.days) untracked(() => this.press.clear(view));
    });
  }

  protected choose(days: number): void {
    const current = this.current();
    if (current !== null) this.picked.set({ days, base: current.days });
  }

  protected change(): void {
    const chosen = this.chosen();
    const current = this.current();
    if (chosen !== null && current !== null) void this.press.change(chosen, current);
  }
}
