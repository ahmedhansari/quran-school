import { Module } from '@nestjs/common';
import { ProgressModule } from '../progress/progress.module.js';
import { GuardianController } from './guardian.controller.js';
import { GuardianService } from './guardian.service.js';

@Module({ imports: [ProgressModule], controllers: [GuardianController], providers: [GuardianService] })
export class GuardianModule {}
