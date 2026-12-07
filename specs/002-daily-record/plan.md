# Implementation Plan: السجل اليومي (002-daily-record)

**Branch**: `002-daily-record` | **Date**: 2026-12-05 | **Spec**: [spec.md](./spec.md)

## Summary

بناء النواة التي تُختبر ميدانياً: شاشة تسميع المعلم وشاشة الحضور دون إنترنت، ومحرك مزامنة بصندوق صادر، وحساب التقدم والحفظ الثابت، وملخص ولي الأمر وإشعاراته، ولوحة المدير بخمسة مؤشرات، وتقرير الطالب PDF.

## Technical Context

نفس `001-foundation/plan.md`، إضافة إلى:

- **Background sync**: `workmanager` على أندرويد وiOS، ومؤقت داخل التطبيق على ويندوز، ومزامنة عند كل عودة اتصال (`connectivity_plus`).
- **Notifications**: Firebase Cloud Messaging لأندرويد وiOS. ويندوز والويب: إشعارات داخل التطبيق فقط.
- **UUIDv7**: حزمة `uuid` في Dart، والتحقق من الصيغة في الخادم.
- **PDF**: حزمة `pdf` في Flutter مع خط عربي مضمّن.

## Constitution Check

| المادة | الحالة | التحقق |
| --- | --- | --- |
| 2. البساطة | ✅ | اختبار واجهة يقيس عدد اللمسات = 3 |
| 3. دون إنترنت | ✅ | الأحداث append-only بـ UUID من الجهاز |
| 4. العزل | ✅ | `/sync/pull` يُرجع حلقات المعلم فقط، واختبار عزل للمزامنة |
| 5. الاختبار أولاً | ✅ | tasks.md |
| 6. التوافق | ✅ | `schema_version` في كل حدث، والخادم يدعم آخر نسختين |
| 8. المصحف | ✅ | النطاقات بـ surah:ayah، والصفحات محسوبة |
| 9. المؤشرات | ✅ | الحفظ الثابت أساسي، والمقارنات للإدارة فقط |

لا مخالفات.

## Sync Protocol

```text
POST /api/v1/sync/push
Body: { device_id, app_version, events: [ {entity: "recitation"|"attendance", schema_version, data: {...}} ] }  // حتى 500 حدث
Resp: { results: [ {id, status: "accepted"|"duplicate"|"rejected", error?} ] }

GET /api/v1/sync/pull?since=<ISO timestamp>&limit=1000
Resp: { changes: { students:[], enrollments:[], plans:[], recitation_events:[], attendance_events:[], feature_flags:{} },
        removed: { halaqa_ids:[] }, server_time, has_more }
```

- الخادم يعالج كل حدث مستقلاً: الرفض الجزئي لا يُفشل الدفعة.
- `rejected` يبقى في الصندوق الصادر مع الخطأ، ويظهر للمعلم في شاشة "مشاكل المزامنة".
- `since` يعتمد على `received_at` في الخادم، لا على ساعة الجهاز.
- التطبيق يزامن: عند عودة الاتصال، وكل 15 دقيقة في الخلفية، وعند فتح التطبيق، وعند ضغط زر "زامن الآن".

## Next-range Suggestion Algorithm

1. اقرأ آخر حدث `new` للطالب (مع تطبيق التصحيحات).
2. إن كان تقديره ≤ 2: اقترح نفس النطاق.
3. وإلا: ابدأ من الآية التالية في اتجاه الخطة، وتقدّم بمقدار `daily_new_ayahs` (أو بالأسطر عبر جدول الصفحات).
4. المراجعة الصغرى: آخر `minor_review_pages` صفحة قبل موضع الحفظ.
5. المراجعة الكبرى: دورة على المحفوظ بمقدار `major_review_juz`، تبدأ من حيث انتهت آخر مراجعة كبرى.

الخوارزمية تُكتب مرتين (Dart وTypeScript) وتُختبر بملف حالات مشترك `packages/quran-data/test-cases/next-range.json`.

## Project Structure (additions)

```text
apps/server/src/modules/
├── recitations/
├── attendance/
├── plans/
├── progress/          # projection + nightly stats
├── sync/
├── notifications/
└── reports/
apps/app/lib/
├── core/sync/         # outbox, push, pull, scheduler
├── core/progress/     # next-range, solid pages (Dart)
└── features/
    ├── teacher/halaqa_today/, recitation_sheet/, attendance/
    ├── guardian/child_timeline/, progress_chart/
    └── school_admin/dashboard/, student_report/
```

## Complexity Tracking

| التعقيد | لماذا | البديل الأبسط المرفوض |
| --- | --- | --- |
| خوارزمية الاقتراح مكتوبة مرتين | الاقتراح يجب أن يعمل دون إنترنت | حسابها في الخادم فقط يكسر المادة 3 |
