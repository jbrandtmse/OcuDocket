import { EnvironmentProviders, makeEnvironmentProviders, provideAppInitializer, inject } from '@angular/core';

import { FRAME_PARTS } from '../shell/frame';
import { Guide } from './guide-state';
import { GuideStripComponent } from './guide-strip.component';
import { GuideSwitchComponent } from './guide-switch.component';

/**
 * The guide's providers: its switch and its strip in the frame's two places, and the guide's service started with the app, so that
 * it reads the reader's choice and the session's progress before the first view and keeps tracking steps while it is hidden.
 */
export function provideGuide(): EnvironmentProviders {
  return makeEnvironmentProviders([
    { provide: FRAME_PARTS, useValue: { guideSwitch: GuideSwitchComponent, guideStrip: GuideStripComponent } },
    provideAppInitializer(() => {
      inject(Guide);
    }),
  ]);
}
