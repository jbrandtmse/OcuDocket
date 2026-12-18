import { ChangeDetectionStrategy, Component, DestroyRef, computed, effect, inject, signal, untracked } from '@angular/core';
import { toSignal } from '@angular/core/rxjs-interop';
import { ActivatedRoute, Router } from '@angular/router';
import { map } from 'rxjs';

import { ApiError, Decision } from '../../generated/api';
import { GUIDE_EVENT } from '../guide/events';
import { Guide } from '../guide/guide-state';
import { FailureNoticeComponent } from '../shell/failure-notice.component';
import { Frame } from '../shell/frame';
import { LargeAmountStepComponent } from '../shell/large-amount-step.component';
import { ProgressLineComponent } from '../shell/progress-line.component';
import { ShellApi } from '../shell/shell-api';
import { HOME_BACK, ViewComponent } from '../shell/view.component';
import { versionedLoad } from '../shell/versioned-load';
import { ApprovePress } from './approve-press';
import { DecisionDetailComponent } from './decision-detail.component';
import { carriedField, originOf } from './decision-origin';
import { OptionPillsComponent } from './option-pills.component';
import { StatusComponent } from '../shell/status.component';

/**
 * The view of one opened decision at `/decisions/<uid>`: the back link, the title, then the decision. The title shows at once from
 * the title the row passed in the navigation state, and from the answer once it is in. The decision loads when the view opens and
 * again whenever the frame's state version moves, in place; until the first answer a progress line stands under the title, and a
 * failed load shows the failure notice, whose "Try again" loads this decision alone. A decision that is gone (a `not-found`
 * answer, on the first load or on a refetch) gives way to the home view with banner 3. The first answer is reported to the guide
 * as `decision-open`, once per opening, and a refetch reports nothing. Approve goes through the root `ApprovePress`: the view passes it the
 * decision and the option, shows the press the decision carries and whether a press is in flight, and draws the large-amount step
 * for the option that asks first. The step closes with nothing sent when changes stop, when the address names another decision and
 * when the view is left. The block's "Try again" reads this decision again and, once the decision has answered, drops the press it
 * carried. A route may name an origin in its data (the log's `/log/decisions/<uid>` does, and the log entry passes its title as a
 * row does): the view then shows that origin's way back instead of the decision list's, and when the origin allows only a settled
 * answer, any other answer (on the first load or on a refetch) is treated as a decision that is gone, and the view draws no press:
 * no carried press and no large-amount step, whatever the root `ApprovePress` holds.
 */
@Component({
  selector: 'ocu-decision-view',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [DecisionDetailComponent, FailureNoticeComponent, LargeAmountStepComponent, OptionPillsComponent, ProgressLineComponent, StatusComponent, ViewComponent],
  templateUrl: './decision-view.component.html',
  styleUrl: './decision-view.component.css',
})
export class DecisionViewComponent {
  private readonly api = inject(ShellApi);
  private readonly frame = inject(Frame);
  private readonly router = inject(Router);
  protected readonly press = inject(ApprovePress);

  private readonly origin = originOf(inject(ActivatedRoute).snapshot.data);
  /** The way back the view shows: the origin's, else the decision list's. */
  protected readonly back = this.origin?.back ?? HOME_BACK;

  private readonly uid = toSignal(inject(ActivatedRoute).paramMap.pipe(map((params) => params.get('uid') ?? '')), { requireSync: true });
  /** The title the navigation carried: the row's own. */
  private readonly carried = carriedField(this.router, 'title');
  private readonly carriedFor = this.uid();
  private reported: string | null = null;
  /** How many loads have started; only the latest may send the reader home. */
  private reads = 0;
  private destroyed = false;

  private readonly loaded = versionedLoad(() => this.read());

  /** True once the decision is gone: nothing is drawn, and the home view is on its way. */
  protected readonly gone = signal(false);
  /** The latest answer, when it is the decision this address names. */
  protected readonly decision = computed<Decision | undefined>(() => {
    const value = this.loaded.value();
    return value?.uid === this.uid() ? value : undefined;
  });
  /** The address whose load the latest settled answer or failure belongs to. */
  private readonly settledFor = signal<string | null>(null);
  protected readonly phase = computed(() => {
    const state = this.loaded.state();
    if (state === 'failed') return this.settledFor() === this.uid() ? 'failed' : 'loading';
    return state === 'ready' && this.decision() === undefined ? 'loading' : state;
  });
  protected readonly title = computed(() => this.decision()?.title ?? (this.uid() === this.carriedFor ? this.carried : null) ?? '');
  /** The failure notice's "Try again": the one call, then the decision. */
  protected readonly reload = this.loaded.reload;
  /**
   * The press the decision carries: its block's notice, or its progress line. An origin that allows only a settled answer shows no
   * press. A press answered `no-outcome` goes once the decision reads settled or failed: the decision then draws its true result.
   */
  protected readonly carriedPress = computed(() => {
    if (this.origin?.settledOnly) return null;
    const carried = this.press.pressFor(this.uid());
    const state = this.decision()?.state;
    return carried?.view.kind === 'no-outcome' && state !== undefined && state !== 'open' ? null : carried;
  });
  /** The press that asks first, drawn as the large-amount step. An origin that allows only a settled answer draws no step. */
  protected readonly stepAsking = computed(() => (this.origin?.settledOnly ? null : this.press.asking()));
  /** The "Try again" of a press's failure notice: the decision is read again, and the press it left is dropped once it has answered. */
  protected readonly retry = async (): Promise<void> => {
    const uid = this.uid();
    await this.loaded.reload();
    if (this.loaded.state() === 'ready') this.press.clear(uid);
  };

  constructor() {
    const guide = inject(Guide);
    effect(() => {
      const decision = this.decision();
      if (decision === undefined || this.reported === decision.uid) return;
      this.reported = decision.uid;
      const hasNotes = decision.facts.some((fact) => fact.notes.length > 0) || decision.options.some((option) => option.notes.length > 0);
      untracked(() => guide.report(GUIDE_EVENT.decisionOpen, { uid: decision.uid, title: decision.title, state: decision.state, hasNotes }));
    });
    let opened = this.uid();
    effect(() => {
      const uid = this.uid();
      if (uid === opened) return;
      opened = uid;
      untracked(() => {
        this.press.back();
        void this.loaded.reload();
      });
    });
    effect(() => {
      if (this.frame.changesStopped()) untracked(() => this.press.back());
    });
    inject(DestroyRef).onDestroy(() => {
      this.destroyed = true;
      this.press.back();
    });
  }

  private async read(): Promise<Decision> {
    const uid = this.uid();
    const request = (this.reads += 1);
    const latest = (): boolean => request === this.reads && uid === this.uid() && !this.destroyed;
    try {
      const decision = (await this.api.getDecision(uid)).data;
      // From an origin that allows only a settled answer, any other state is a decision that is gone.
      if (this.origin?.settledOnly && decision.state !== 'settled') throw new ApiError(404, 'not-found');
      return decision;
    } catch (error) {
      if (error instanceof ApiError && error.code === 'not-found' && latest()) this.leave();
      throw error;
    } finally {
      if (uid === this.uid()) this.settledFor.set(uid);
    }
  }

  /** The decision is gone: nothing is drawn, banner 3 is raised, and the home view takes the gone address's place in the history. */
  private leave(): void {
    this.gone.set(true);
    this.frame.notAvailable();
    void this.router.navigateByUrl('/', { replaceUrl: true });
  }
}
