import { bootstrapApplication } from '@angular/platform-browser';

import { appConfig } from './app/shell/app.config';
import { RootComponent } from './app/shell/root.component';

bootstrapApplication(RootComponent, appConfig).catch((error: unknown) => {
  console.error(error);
});
