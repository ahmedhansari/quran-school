import { Module } from '@nestjs/common';
import { ProgressModule } from '../progress/progress.module.js';
import { DashboardController, StudentReportController } from './dashboard.controller.js';
import { DashboardService } from './dashboard.service.js';

@Module({ imports: [ProgressModule], controllers: [DashboardController, StudentReportController], providers: [DashboardService], exports: [DashboardService] })
export class DashboardModule {}
