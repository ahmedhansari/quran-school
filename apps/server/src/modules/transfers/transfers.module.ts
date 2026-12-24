import { Module } from '@nestjs/common';
import { ProgressModule } from '../progress/progress.module.js';
import { GuardianTransfersController, TransfersController } from './transfers.controller.js';
import { TransfersService } from './transfers.service.js';

@Module({ imports: [ProgressModule], controllers: [TransfersController, GuardianTransfersController], providers: [TransfersService] })
export class TransfersModule {}
