import { Module } from '@nestjs/common';
import { DashboardModule } from '../dashboard/dashboard.module.js';
import { ReportsController } from './reports.controller.js';
import { ReportsService } from './reports.service.js';

@Module({ imports: [DashboardModule], controllers: [ReportsController], providers: [ReportsService] })
export class ReportsModule {}
