import { DOCUMENT } from '@angular/common';
import { ChangeDetectionStrategy, Component, DestroyRef, ElementRef, Injector, afterNextRender, effect, inject, input, output, untracked, viewChild } from '@angular/core';

import { ButtonPairComponent } from './button-pair.component';
import { ButtonPrimaryComponent } from './button-primary.component';
import { ButtonSecondaryComponent } from './button-secondary.component';
import { Frame } from './frame';
import { TextPipe } from './text.pipe';

let nextStep = 0;

/**
 * The step that asks first before a large amount: a native modal dialog over the scrim, with the projected pills (`pills`), the
 * name, the amount and the agree words as the API serves them, the rule line, and the buttons "Go back" and agree; focus goes to "Go back", the first control. While `open`
 * is true the dialog is shown and the frame holds its state version (`Frame.pause`); the hold is released when the dialog closes
 * and when the component is destroyed. The dialog is named by the name and described by the amount and the rule line. "Go back"
 * and Escape close it, emit `wentBack` and give focus back to the element that had it when the dialog opened, so a caller whose
 * button a click may leave unfocused (Safari) focuses that button before it opens the step; agree closes it and emits `agreed`
 * once. A click on the backdrop does nothing. Nothing here calls the API.
 */
@Component({
  selector: 'ocu-large-amount-step',
  changeDetection: ChangeDetectionStrategy.OnPush,
  imports: [ButtonPairComponent, ButtonPrimaryComponent, ButtonSecondaryComponent, TextPipe],
  templateUrl: './large-amount-step.component.html',
  styleUrl: './large-amount-step.component.css',
})
export class LargeAmountStepComponent {
  readonly open = input(false);
  readonly name = input.required<string>();
  readonly amount = input.required<string>();
  readonly agree = input.required<string>();

  readonly agreed = output<void>();
  readonly wentBack = output<void>();

  private readonly frame = inject(Frame);
  private readonly document = inject(DOCUMENT);
  private readonly injector = inject(Injector);
  private readonly dialog = viewChild.required<ElementRef<HTMLDialogElement>>('dialog');
  private release: (() => void) | null = null;
  private opener: HTMLElement | null = null;

  private readonly serial = nextStep++;
  protected readonly nameId = `ocu-step-name-${this.serial}`;
  protected readonly amountId = `ocu-step-amount-${this.serial}`;
  protected readonly ruleId = `ocu-step-rule-${this.serial}`;
  protected readonly describedBy = `${this.amountId} ${this.ruleId}`;

  constructor() {
    effect(() => {
      const open = this.open();
      untracked(() => {
        if (open) afterNextRender(() => this.show(), { injector: this.injector });
        else this.close();
      });
    });
    inject(DestroyRef).onDestroy(() => this.release?.());
  }

  /** Escape: the same as "Go back"; the dialog is closed here, not by the browser. */
  protected escaped(event: Event): void {
    event.preventDefault();
    this.goBack();
  }

  protected goBack(): void {
    if (this.release === null) return;
    this.close();
    this.wentBack.emit();
  }

  protected confirm(): void {
    if (this.release === null) return;
    this.close(false);
    this.agreed.emit();
  }

  /** Shows the dialog once its buttons are drawn, so that the first of them can take focus. */
  private show(): void {
    if (!this.open() || this.release !== null) return;
    const active = this.document.activeElement;
    this.opener = active instanceof HTMLElement && active !== this.document.body ? active : null;
    this.release = this.frame.pause();
    const dialog = this.dialog().nativeElement;
    dialog.showModal();
    dialog.querySelector<HTMLElement>('button')?.focus();
  }

  /** Closes the dialog and lets go of the hold; focus goes back to the opener unless the caller says otherwise. */
  private close(refocus = true): void {
    if (this.release === null) return;
    const dialog = this.dialog().nativeElement;
    if (dialog.open) dialog.close();
    this.release();
    this.release = null;
    const opener = this.opener;
    this.opener = null;
    if (refocus && opener !== null && opener.isConnected) opener.focus();
  }
}
