import { ChangeDetectionStrategy, Component, computed, inject, input } from '@angular/core';
import { RouterLink } from '@angular/router';

import { StringKey, strings } from '../../generated/strings';
import { Frame } from '../shell/frame';
import { ResultNoticeComponent } from '../shell/result-notice.component';
import { TextPipe, fill } from '../shell/text.pipe';
import { decisionLogPath } from './decision-log';
import { HomeNotice, HomeNoticeValue } from './home-notice';

/**
 * The words of a home notice for a screen reader: the visible notice's words without its links and buttons, from the same catalog
 * strings and served sentences, joined with single spaces and never parsed. For a notice that took effect: the lead, the API's
 * sentence, each effect line in its spoken form and the decisions left, the empty parts dropped. For a refusal: the one refusal message, or the not-ready message for a not-ready refusal.
 */
export function noticeWords(notice: HomeNoticeValue): string {
  if (notice.kind === 'refused') return notice.notReady === true ? strings['common.error.not-ready'] : strings['common.error.not-open'];
  const lead = strings[notice.lead === 'recorded' ? 'press.notice.recorded' : 'press.notice.done'];
  const effects = notice.effect.map((line) => fill(strings['press.notice.effect-spoken'], { name: line.name, before: line.before.text, after: line.after.text }));
  return [lead, notice.sentence, ...effects, notice.remaining].filter((part) => part !== '').join(' ');
}

/**
 * The notice above the decision count after an Approve: for one that took effect, a success notice with its lead ("Done." or
 * "Recorded."), the API's sentence, one line for each stated effect (drawn before to after and read as from before to after), the
 * decisions left as the API says it, the link to the decision log and, after it, "See the pack list" when the settled decision's log
 * entry holds a pack list (it opens the log at that entry, the entry's id carried in the navigation state); for a refused press, a warning notice with the one refusal
 * message, or, for a press refused because OcuDocket is not ready, with the not-ready message. It takes no focus; nothing in it is formatted or compared. It carries no live role of its own: the caller's host speaks
 * it, or, where that host is quiet (the home notice in the count slot, a Confirm's notice alone in the strip), a region already in
 * the page speaks its words (`noticeWords`). It shows the home notice, unless the caller gives it a `notice` of its own (a Confirm's,
 * in a job's row or alone in the strip, or a settings change's), which it then shows in the same form.
 */
@Component({
  selector: 'ocu-approve-notice',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [ResultNoticeComponent, RouterLink, TextPipe],
  templateUrl: './approve-notice.component.html',
  styleUrls: ['./spoken.css', './approve-notice.component.css'],
  host: { '[class.own]': 'notice() !== undefined' },
})
export class ApproveNoticeComponent {
  /** The notice to show in place of the home notice; while it is `undefined` the home notice shows. */
  readonly notice = input<HomeNoticeValue | null | undefined>(undefined);

  private readonly home = inject(HomeNotice).notice;
  private readonly frame = inject(Frame);
  private readonly shown = computed(() => {
    const own = this.notice();
    return own === undefined ? this.home() : own;
  });

  protected readonly applied = computed(() => {
    const notice = this.shown();
    return notice?.kind === 'applied' ? notice : null;
  });
  protected readonly refusal = computed(() => this.shown()?.kind === 'refused');
  /** Whether the refusal is the not-ready one, which reads its own message in place of the refusal message. */
  protected readonly notReady = computed(() => {
    const notice = this.shown();
    return notice?.kind === 'refused' && notice.notReady === true;
  });
  protected readonly lead = computed<StringKey>(() => (this.applied()?.lead === 'recorded' ? 'press.notice.recorded' : 'press.notice.done'));
  /** The link to the decision log, while the status lists the `log` feature. */
  protected readonly logPath = computed(() => decisionLogPath(this.frame.features()));
}
