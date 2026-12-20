import { SetMetadata } from '@nestjs/common';

export const SKIP_APP_VERSION = 'app-version:skip';
/** For endpoints called by machines, not by the app (health checks). */
export const SkipAppVersion = () => SetMetadata(SKIP_APP_VERSION, true);
