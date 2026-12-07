# Implementation Plan: الأساس (001-foundation)

**Branch**: `001-foundation` | **Date**: 2026-12-05 | **Spec**: [spec.md](./spec.md)

## Summary

بناء الهيكل الذي تقوم عليه كل الميزات: مستودع واحد (monorepo) فيه تطبيق Flutter وخادم NestJS، وقاعدة PostgreSQL بعزل RLS، والدخول والأدوار، واستيراد Excel، ومفاتيح الميزات، وبيانات المصحف، والتصدير، وخط CI بثلاث بيئات.

## Technical Context

**Language/Version**: TypeScript 5 (Node.js 22 LTS)، Dart 3 / Flutter 3 stable
**Primary Dependencies**: NestJS 10+، Prisma، Riverpod، go_router، Drift، sqlcipher_flutter_libs، flutter_secure_storage، BullMQ، exceljs، pdfkit (للخادم) وحزمة pdf (للتطبيق)
**Storage**: PostgreSQL 16 مع RLS، Redis 7، تخزين متوافق مع S3، وSQLite مشفّرة على الأجهزة
**Testing**: Vitest + Supertest + postgres حقيقي (خدمة CI محلياً أو `pg_ctlcluster`) بدل Testcontainers لأن بيئة التطوير بلا Docker daemon (الخادم) — قرار 2026-12-07: NestJS 12 يولّد مشروع ESM بـ Vitest، وJest مع ESM أصعب، فاعتُمد Vitest بدل Jest، flutter_test + integration_test (التطبيق)، Schemathesis (عقود OpenAPI)
**Target Platform**: Android 8+، iOS 15+، Windows 10+، الويب (Chrome/Edge حديث)، وخادم Linux في Docker
**Project Type**: mobile + desktop + web (Flutter واحد) + API
**Performance Goals**: p95 < 300ms للـ API، واستيراد 1,000 صف < 30 ثانية
**Constraints**: العمل دون إنترنت، وتشفير البيانات المحلية، وعزل المدارس، وعربية RTL أولاً
**Scale/Scope**: الهدف الأول 50 مدرسة و15,000 طالب، والتصميم يتحمل 1,000 مدرسة

## Constitution Check

| المادة | الحالة | كيف تتحقق في هذه الخطة |
| --- | --- | --- |
| 1. النواة أولاً | ✅ | مفاتيح الميزات تُبنى هنا قبل أي وحدة |
| 3. دون إنترنت | ✅ | Drift + SQLCipher وUUID من الجهاز منذ البداية |
| 4. العزل والأمان | ✅ | RLS + حارس `SchoolScopeGuard` + اختبارات عزل لكل endpoint |
| 5. الاختبار أولاً | ✅ | كل مهمة في tasks.md تبدأ باختبار |
| 6. التوافق | ✅ | Prisma migrations إضافية فقط، وترويسة `X-App-Version` |
| 7. الإطلاق الآمن | ✅ | ثلاث بيئات في GitHub Actions |
| 8. المصحف | ✅ | حزمة `quran-data` بجدول صفحات لكل طبعة |
| 10. التقنيات | ✅ | لا تقنية خارج القائمة |

لا مخالفات.

## Project Structure

### Documentation (this feature)

```text
specs/001-foundation/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   └── api.md
└── tasks.md
```

### Source Code (repository root)

```text
apps/
├── server/                     # NestJS
│   ├── src/
│   │   ├── common/             # guards, interceptors, school-scope, audit
│   │   ├── modules/
│   │   │   ├── auth/
│   │   │   ├── organizations/
│   │   │   ├── schools/
│   │   │   ├── people/         # users, memberships, students, guardians
│   │   │   ├── imports/
│   │   │   ├── feature-flags/
│   │   │   ├── mushaf/
│   │   │   └── exports/
│   │   └── main.ts
│   ├── prisma/
│   │   ├── schema.prisma
│   │   ├── migrations/
│   │   └── rls/                # SQL policies, تُطبَّق بعد كل migration
│   └── test/
│       ├── isolation/          # اختبارات العزل الإلزامية
│       ├── integration/
│       └── unit/
└── app/                        # Flutter (android, ios, windows, web)
    ├── lib/
    │   ├── core/               # db (drift), sync, auth, flags, l10n, theme
    │   ├── features/
    │   │   ├── auth/
    │   │   ├── school_admin/
    │   │   ├── teacher/
    │   │   └── guardian/
    │   └── main.dart
    ├── l10n/                   # app_ar.arb, app_en.arb
    └── test/ , integration_test/
packages/
└── quran-data/                 # JSON للسور والآيات وجداول الصفحات + سكربت seed
infra/
├── docker-compose.yml          # postgres, redis, minio للتطوير
├── docker/                     # Dockerfile للخادم
└── github/workflows/           # ci.yml, deploy-staging.yml, deploy-prod.yml
```

**Structure Decision**: monorepo بتطبيق Flutter واحد لكل المنصات وخادم واحد. الواجهة تختار الشاشات حسب الدور، ونسخة الويب تعطّل التخزين المحلي عبر `kIsWeb`.

## Key Design Decisions

1. **العزل:** كل طلب يمر بـ `SchoolScopeGuard` الذي يحدد `school_id` من العضوية، ثم يفتح معاملة Prisma ويضبط `SET LOCAL app.school_id = '<id>'`. سياسات RLS تقرأ `current_setting('app.school_id')`. المستخدم الذي تتصل به قاعدة البيانات من الخادم لا يملك صلاحية `BYPASSRLS`.
2. **الهوية:** JWT صالح 15 دقيقة، وrefresh token يُخزَّن مجزّأً (hashed) ويُدوَّر في كل استعمال. إعادة استعمال refresh token قديم تُلغي كل الجلسات.
3. **مفاتيح الميزات:** جدول `feature_flags` + decorator `@RequireFeature('exams')` على المتحكمات + نقطة `GET /me/features` يقرؤها التطبيق ويخزّنها.
4. **الاستيراد:** الرفع ← مهمة BullMQ تحلل الملف وتخزّن المعاينة ← المدير يؤكد ← حفظ في معاملة واحدة.
5. **التوافق:** ترويسة `X-App-Version` إلزامية. الخادم يرد 426 برمز `APP_UPDATE_REQUIRED` لما هو أقدم من `MIN_SUPPORTED_APP_VERSION`.

## Complexity Tracking

لا يوجد.
