# CLAUDE.md — منصة المدرسة القرآنية

## Project

منصة متعددة المدارس لإدارة مدارس تحفيظ القرآن. قلبها السجل اليومي للحلقة (تسميع وحضور) يعمل دون إنترنت.

- **Spec-driven**: كل عمل يبدأ من `specs/<NNN-feature>/`. الدستور في `.specify/memory/constitution.md` ويعلو على أي شيء.
- **Stack**: Flutter (android, ios, windows, web) في `apps/app`، NestJS في `apps/server`، PostgreSQL + RLS، Redis + BullMQ.

## Non-negotiable rules

1. **Tests first.** Write the failing test, run it, see it fail, then implement. Never mark a task done with failing tests.
2. **Tenant isolation.** Every school-scoped table has `school_id` + RLS policy. Every new endpoint must be covered by `test/isolation/endpoints.spec.ts`. Return 404 (not 403) for other schools' records.
3. **Events are append-only.** Never UPDATE or DELETE `recitation_events` / `attendance_events`. Corrections are new events.
4. **Device-generated UUIDv7** for every event. Server inserts with `ON CONFLICT (id) DO NOTHING`.
5. **Migrations are additive.** No column drop/rename in the same release that stops using it. Every migration has a rollback.
6. **Feature flags.** Every non-core module is behind `@RequireFeature()` on the server and `core/flags` in the app, default OFF.
7. **No secrets in the app.** No hardcoded keys. Local DB is SQLCipher-encrypted; key in `flutter_secure_storage`. Web build stores no student data locally (`kIsWeb`).
8. **Arabic RTL first.** All UI strings in `l10n/*.arb`. Never hardcode Arabic strings in widgets.
9. **Quran ranges** are stored as `surah:ayah`. Page numbers are computed from `ayah_pages` for the school's mushaf edition (default Qalun).
10. **Teacher flow budget:** recording a recitation = max 3 taps on the default path. A widget test enforces this.

## Server scaffold notes (NestJS 12)

- ESM only: relative imports end in `.js`; no `__dirname` (use `import.meta.dirname`).
- Tests run on **Vitest** (`vi.fn()`, not `jest.fn()`). The constitution's "Jest" means Vitest here (see `specs/001-foundation/plan.md`).
- No third-party telemetry: `@nestjs/observe` was removed from the scaffold. Monitoring is Sentry only (T100).
- pnpm workspace root is the repo root; one lockfile at `pnpm-lock.yaml`.

## Commands

```bash
# server
cd apps/server
pnpm test            # unit + integration
pnpm test:isolation  # tenant isolation (must pass before merge)
pnpm prisma migrate dev && pnpm db:rls
# app
cd apps/app
flutter test
flutter test integration_test -d windows
dart run build_runner build --delete-conflicting-outputs
```

## Workflow

1. Read `constitution.md`, then the feature's `spec.md`, `plan.md`, `data-model.md`, `tasks.md`.
2. Work tasks in order; respect `[P]` and Dependencies.
3. Tick `- [x]` in `tasks.md` only when the task's tests pass.
4. If something in a spec is unclear or contradicts the constitution, stop and ask — mark it `[NEEDS CLARIFICATION: ...]`.
5. One feature branch per spec folder (`001-foundation`, `002-daily-record`, …).

## Code conventions

- Server: one NestJS module per domain under `src/modules/`. DTOs validated with class-validator. All school-scoped queries go through the `SchoolScope` Prisma extension.
- App: feature-first folders under `lib/features/`, Riverpod providers, repositories read from Drift first (offline), sync writes through `core/sync/outbox`.
- Names in English (code, DB, files). User-facing text in Arabic via l10n.
