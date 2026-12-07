import { type CanActivate, type ExecutionContext, Inject, Injectable } from '@nestjs/common';
import semver from 'semver';
import { AppError } from '../errors/app-error.js';

export const MIN_APP_VERSION = Symbol('MIN_APP_VERSION');

/**
 * X-App-Version below MIN_SUPPORTED_APP_VERSION => 426 APP_UPDATE_REQUIRED.
 * A missing or malformed version counts as too old. A minimum of 0.0.0 disables the check.
 */
@Injectable()
export class AppVersionGuard implements CanActivate {
  constructor(@Inject(MIN_APP_VERSION) private readonly min: string) {}

  canActivate(context: ExecutionContext): boolean {
    if (!semver.valid(this.min) || semver.eq(this.min, '0.0.0')) return true;
    const header = context.switchToHttp().getRequest().headers['x-app-version'];
    const v = typeof header === 'string' ? semver.valid(header) : null;
    if (!v || semver.lt(v, this.min)) {
      throw new AppError(426, 'APP_UPDATE_REQUIRED', `Update the app to ${this.min} or newer`);
    }
    return true;
  }
}
