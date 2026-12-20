import { SetMetadata } from '@nestjs/common';

export const IS_PUBLIC = 'auth:public';
/** Skips the global JwtAuthGuard (login, refresh, logout, link-code redeem). */
export const Public = () => SetMetadata(IS_PUBLIC, true);
