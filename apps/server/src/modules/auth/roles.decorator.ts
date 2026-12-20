import { SetMetadata } from '@nestjs/common';

export const ROLES = 'auth:roles';
/** Role(s) the caller needs in the current school (after SchoolScopeGuard). */
export const Roles = (...roles: string[]) => SetMetadata(ROLES, roles);
