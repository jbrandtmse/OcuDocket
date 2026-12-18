import { DOCUMENT } from '@angular/common';
import { ApplicationRef, DestroyRef, Injectable, inject } from '@angular/core';
import { NavigationEnd, NavigationStart, Router } from '@angular/router';

import { Frame } from './frame';

const SCROLL_FIELD = 'ocuScrollY';

/** The quiet time after the last scroll event before the position is written to the history entry. */
const SAVE_AFTER_MS = 200;

/**
 * Where the page is scrolled to, kept for the reader. The browser's own restoration is turned off, and the position of each
 * history entry is kept in that entry's state: a reload and the browser's Back find it there. The home view's position is also
 * remembered when the reader leaves home, and a way back by the back link restores it; the home link does not. The same holds
 * for a view the reader leaves for an address under it (`/log` for `/log/decisions/<uid>`): going back from that address to the
 * view by a link restores where the view was left. Every other way into a view opens it at the top. A position is applied after
 * the first status answer and a stable render, never before the content is there.
 */
@Injectable({ providedIn: 'root' })
export class ScrollKeeper {
  private readonly router = inject(Router);
  private readonly frame = inject(Frame);
  private readonly app = inject(ApplicationRef);
  private readonly document = inject(DOCUMENT);
  private readonly window = this.document.defaultView as Window;
  private homeY = 0;
  /** The view the reader left for an address under it, and where it was scrolled to. */
  private under: { readonly url: string; readonly y: number } | null = null;
  /** The address the latest navigation started from. */
  private leaving = '/';
  private toTop = false;
  private first = true;
  private started = false;
  private placing = 0;
  private placed: Promise<void> = Promise.resolve();
  private saveTimer: ReturnType<typeof setTimeout> | null = null;

  /** Starts keeping; the root calls it once. */
  start(): void {
    if (this.started) return;
    this.started = true;
    try {
      this.window.history.scrollRestoration = 'manual';
    } catch {
      // A browser without the property keeps its own restoration.
    }
    const later = (): void => {
      if (this.saveTimer !== null) clearTimeout(this.saveTimer);
      this.saveTimer = setTimeout(() => this.save(), SAVE_AFTER_MS);
    };
    const now = (): void => this.save();
    this.window.addEventListener('scroll', later, { passive: true });
    this.window.addEventListener('pagehide', now);
    this.window.addEventListener('beforeunload', now);
    const subscription = this.router.events.subscribe((event) => {
      if (event instanceof NavigationStart) {
        // On the browser's Back and Forward the entry has already changed, so its state is the one that is arriving.
        if (event.navigationTrigger !== 'popstate') this.save();
        else if (this.saveTimer !== null) clearTimeout(this.saveTimer);
        const from = this.router.url;
        if (from === '/') this.homeY = this.window.scrollY;
        if (event.url.startsWith(`${from}/`)) this.under = { url: from, y: this.window.scrollY };
        this.leaving = from;
      } else if (event instanceof NavigationEnd) {
        this.placed = this.place(event.urlAfterRedirects);
      }
    });
    inject(DestroyRef).onDestroy(() => {
      this.window.removeEventListener('scroll', later);
      this.window.removeEventListener('pagehide', now);
      this.window.removeEventListener('beforeunload', now);
      if (this.saveTimer !== null) clearTimeout(this.saveTimer);
      subscription.unsubscribe();
    });
  }

  /** The home link: the home view, at the top. */
  async toHome(): Promise<void> {
    this.toTop = true;
    try {
      await this.router.navigateByUrl('/');
    } catch {
      // A navigation that fails leaves the page where it is.
    } finally {
      this.toTop = false;
    }
    this.window.scrollTo(0, 0);
  }

  private save(): void {
    if (this.saveTimer !== null) clearTimeout(this.saveTimer);
    this.saveTimer = null;
    try {
      const history = this.window.history;
      const state: unknown = history.state;
      const held = state !== null && typeof state === 'object' ? (state as Record<string, unknown>) : {};
      if (held[SCROLL_FIELD] === this.window.scrollY) return;
      history.replaceState({ ...held, [SCROLL_FIELD]: this.window.scrollY }, '');
    } catch {
      // A browser that refuses the write keeps the position in memory only.
    }
  }

  /** Where the view at `url` was left when the reader came back from an address under it; the top otherwise. */
  private underTarget(url: string): number {
    const under = this.under;
    return under !== null && under.url === url && this.leaving.startsWith(`${url}/`) ? under.y : 0;
  }

  /** Puts the page where this entry belongs once the first answer is in and the view has rendered. */
  private async place(url: string): Promise<void> {
    const state: unknown = this.window.history.state;
    const kept = state !== null && typeof state === 'object' ? (state as Record<string, unknown>)[SCROLL_FIELD] : undefined;
    const target = this.toTop ? 0 : typeof kept === 'number' ? kept : url === '/' && !this.first ? this.homeY : this.underTarget(url);
    this.first = false;
    const id = ++this.placing;
    await this.frame.whenAnswered();
    await this.app.whenStable();
    await new Promise<void>((resolve) => this.window.requestAnimationFrame(() => resolve()));
    if (id === this.placing) this.window.scrollTo(0, target);
  }

  /** Settles when the page has been put where the latest navigation belongs. */
  async whenPlaced(): Promise<void> {
    await this.app.whenStable();
    await this.placed;
  }
}
