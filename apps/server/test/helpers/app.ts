import type { INestApplication } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import argon2 from 'argon2';
import { randomUUID } from 'node:crypto';
import type pg from 'pg';
import { AuthModule } from '../../src/modules/auth/auth.module.js';
import { OrganizationsModule } from '../../src/modules/organizations/organizations.module.js';
import { SchoolsModule } from '../../src/modules/schools/schools.module.js';
import { HalaqatModule } from '../../src/modules/halaqat/halaqat.module.js';
import { PeopleModule } from '../../src/modules/people/people.module.js';
import { AccessGrantsModule } from '../../src/modules/access-grants/access-grants.module.js';
import { StorageModule } from '../../src/common/storage/file-store.js';
import { ExportsModule } from '../../src/modules/exports/exports.module.js';
import { FeatureFlagsModule } from '../../src/modules/feature-flags/feature-flags.module.js';
import { HealthModule } from '../../src/modules/health/health.module.js';
import { MushafModule } from '../../src/modules/mushaf/mushaf.module.js';
import { ImportsModule } from '../../src/modules/imports/imports.module.js';
import { AttendanceModule } from '../../src/modules/attendance/attendance.module.js';
import { PlansModule } from '../../src/modules/plans/plans.module.js';
import { PilotModule } from '../../src/modules/pilot/pilot.module.js';
import { DashboardModule } from '../../src/modules/dashboard/dashboard.module.js';
import { PlatformModule } from '../../src/modules/platform/platform.module.js';
import { GuardianModule } from '../../src/modules/guardian/guardian.module.js';
import { NotificationsModule } from '../../src/modules/notifications/notifications.module.js';
import { SyncModule } from '../../src/modules/sync/sync.module.js';
import { ExamsModule } from '../../src/modules/exams/exams.module.js';
import { ReportsModule } from '../../src/modules/reports/reports.module.js';
import { StaffAttendanceModule } from '../../src/modules/staff-attendance/staff-attendance.module.js';
import { NotesModule } from '../../src/modules/notes/notes.module.js';
import { ExternalNotificationsModule } from '../../src/modules/external-notifications/external-notifications.module.js';
import { MessagingModule } from '../../src/modules/messaging/messaging.module.js';
import { WaitingListModule } from '../../src/modules/waiting-list/waiting-list.module.js';
import { TransfersModule } from '../../src/modules/transfers/transfers.module.js';
import { OrgStatsModule } from '../../src/modules/org-stats/org-stats.module.js';
import { configureApp } from '../../src/app.setup.js';
import type { NestExpressApplication } from '@nestjs/platform-express';
import { CommonModule } from '../../src/common/common.module.js';
import { PrismaModule } from '../../src/common/prisma/prisma.module.js';

export async function createApp(): Promise<INestApplication> {
  const mod = await Test.createTestingModule({
    imports: [PrismaModule, AuthModule, OrganizationsModule, SchoolsModule, HalaqatModule, PeopleModule, AccessGrantsModule, ExportsModule, ImportsModule, FeatureFlagsModule, HealthModule, MushafModule, SyncModule, ExamsModule, ReportsModule, StaffAttendanceModule, NotesModule, ExternalNotificationsModule, MessagingModule, WaitingListModule, TransfersModule, OrgStatsModule, PlansModule, AttendanceModule, GuardianModule, NotificationsModule, DashboardModule, PilotModule, PlatformModule, StorageModule, CommonModule.forRoot({ ipLimit: 1e6, userLimit: 1e6 })],
  }).compile();
  const app = mod.createNestApplication<NestExpressApplication>();
  configureApp(app);
  await app.init();
  return app;
}

export const PASSWORD = 'correct-horse-9';
let seq = 0;
// Test files run in parallel worker processes: the process id keeps their phone numbers apart.
export const uniquePhone = () => `+21891${String(process.pid % 1000).padStart(3, '0')}${String(seq++ % 10000).padStart(4, '0')}`;

/** Seeds a user (optionally a platform admin) directly through the admin connection. */
export async function seedUser(admin: pg.Pool, opts: { phone?: string; name?: string; platformAdmin?: boolean } = {}) {
  const id = randomUUID();
  const phone = opts.phone ?? uniquePhone();
  const hash = await argon2.hash(PASSWORD, { type: argon2.argon2id });
  await admin.query(
    `INSERT INTO users (id, phone, password_hash, display_name, is_platform_admin) VALUES ($1,$2,$3,$4,$5)`,
    [id, phone, hash, opts.name ?? 'Test User', opts.platformAdmin ?? false],
  );
  return { id, phone };
}

export async function seedSchool(admin: pg.Pool, name = 'school') {
  const edition = randomUUID();
  await admin.query(`INSERT INTO mushaf_editions (id, code, riwayah, name) VALUES ($1,$2,'qalun','t')`, [edition, `e-${edition}`]);
  const id = randomUUID();
  await admin.query(`INSERT INTO schools (id, name, mushaf_edition_id) VALUES ($1,$2,$3)`, [id, name, edition]);
  // Test schools are pilot schools; a test that needs the module off removes this.
  await admin.query(`INSERT INTO feature_flags (school_id, feature, enabled) VALUES ($1,'daily_record_v1',true)`, [id]);
  return { id, edition };
}

export async function seedMembership(admin: pg.Pool, userId: string, schoolId: string, role: string) {
  await admin.query(`INSERT INTO memberships (user_id, school_id, role) VALUES ($1,$2,$3)`, [userId, schoolId, role]);
}

export async function seedStudent(admin: pg.Pool, schoolId: string, name = 'student') {
  const id = randomUUID();
  await admin.query(
    `INSERT INTO students (id, global_student_id, school_id, full_name, gender) VALUES ($1,$2,$3,$4,'m')`,
    [id, randomUUID(), schoolId, name],
  );
  return id;
}

export async function cleanup(admin: pg.Pool, ids: { users?: string[]; schools?: string[]; orgs?: string[] }) {
  const users = ids.users ?? [];
  const schools = ids.schools ?? [];
  await admin.query(`DELETE FROM refresh_tokens WHERE user_id = ANY($1)`, [users]);
  await admin.query(`DELETE FROM login_attempts WHERE phone IN (SELECT phone FROM users WHERE id = ANY($1))`, [users]);
  await admin.query(`DELETE FROM audit_log WHERE actor_user_id = ANY($1)`, [users]);
  for (const t of ['waiting_requests', 'message_reads', 'messages', 'message_threads', 'outbound_messages', 'guardian_channel_consents', 'teacher_notes', 'staff_attendance_events', 'exam_results', 'exam_assignments', 'recitation_events', 'attendance_events', 'memorization_plans', 'student_progress', 'daily_school_stats', 'sync_cursors', 'guardian_notification_prefs', 'imports', 'exports', 'access_grants', 'enrollments', 'halaqa_teachers', 'notifications', 'sync_daily_stats', 'sections', 'guardian_links', 'link_codes', 'setup_codes', 'feature_flags', 'memberships', 'students']) {
    await admin.query(`DELETE FROM ${t} WHERE school_id = ANY($1)`, [schools]);
  }
  await admin.query(`DELETE FROM audit_log WHERE school_id = ANY($1)`, [schools]);
  await admin.query(`DELETE FROM halaqat WHERE school_id = ANY($1)`, [schools]);
  await admin.query(`DELETE FROM org_memberships WHERE user_id = ANY($1)`, [users]);
  await admin.query(`DELETE FROM users WHERE id = ANY($1)`, [users]);
  await admin.query(`DELETE FROM schools WHERE id = ANY($1)`, [schools]);
  await admin.query(`DELETE FROM organizations WHERE id = ANY($1)`, [ids.orgs ?? []]);
}
