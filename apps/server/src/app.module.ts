import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { CommonModule } from './common/common.module.js';
import { AuthModule } from './modules/auth/auth.module.js';
import { OrganizationsModule } from './modules/organizations/organizations.module.js';
import { SchoolsModule } from './modules/schools/schools.module.js';
import { HalaqatModule } from './modules/halaqat/halaqat.module.js';
import { PeopleModule } from './modules/people/people.module.js';
import { AccessGrantsModule } from './modules/access-grants/access-grants.module.js';
import { FeatureFlagsModule } from './modules/feature-flags/feature-flags.module.js';
import { StorageModule } from './common/storage/file-store.js';
import { ExportsModule } from './modules/exports/exports.module.js';
import { ImportsModule } from './modules/imports/imports.module.js';
import { HealthModule } from './modules/health/health.module.js';
import { StorageCleanupModule } from './modules/storage-cleanup/storage-cleanup.module.js';
import { MushafModule } from './modules/mushaf/mushaf.module.js';
import { AttendanceModule } from './modules/attendance/attendance.module.js';
import { PlansModule } from './modules/plans/plans.module.js';
import { PlatformModule } from './modules/platform/platform.module.js';
import { PilotModule } from './modules/pilot/pilot.module.js';
import { DashboardModule } from './modules/dashboard/dashboard.module.js';
import { GuardianModule } from './modules/guardian/guardian.module.js';
import { NotificationsModule } from './modules/notifications/notifications.module.js';
import { SyncModule } from './modules/sync/sync.module.js';
import { ExamsModule } from './modules/exams/exams.module.js';
import { ReportsModule } from './modules/reports/reports.module.js';
import { StaffAttendanceModule } from './modules/staff-attendance/staff-attendance.module.js';
import { NotesModule } from './modules/notes/notes.module.js';
import { ExternalNotificationsModule } from './modules/external-notifications/external-notifications.module.js';
import { MessagingModule } from './modules/messaging/messaging.module.js';
import { WaitingListModule } from './modules/waiting-list/waiting-list.module.js';
import { TransfersModule } from './modules/transfers/transfers.module.js';
import { OrgStatsModule } from './modules/org-stats/org-stats.module.js';
import { PrismaModule } from './common/prisma/prisma.module.js';
import { AppController } from './app.controller.js';
import { AppService } from './app.service.js';

@Module({
  imports: [ConfigModule.forRoot({ isGlobal: true }), PrismaModule, AuthModule, OrganizationsModule, SchoolsModule, HalaqatModule, PeopleModule, AccessGrantsModule, FeatureFlagsModule, ExportsModule, ImportsModule, HealthModule, MushafModule, SyncModule, ExamsModule, ReportsModule, StaffAttendanceModule, NotesModule, ExternalNotificationsModule, MessagingModule, WaitingListModule, TransfersModule, OrgStatsModule, PlansModule, AttendanceModule, GuardianModule, NotificationsModule, DashboardModule, PilotModule, PlatformModule, StorageCleanupModule, StorageModule, CommonModule.forRoot()],
  controllers: [AppController],
  providers: [AppService],
})
export class AppModule {}
