# Tasks: الأساس (001-foundation)

**Input**: `specs/001-foundation/` (plan.md، spec.md، data-model.md، contracts/api.md)
**Tests**: إلزامية (المادة 5). كل مهمة اختبار يجب أن تفشل قبل مهمة التنفيذ التي تليها.

**الصيغة**: `[ID] [P?] [Story] الوصف`
- **[P]**: يمكن تنفيذها بالتوازي (ملفات مختلفة، بلا اعتماد)
- **[US#]**: قصة المستخدم في spec.md

---

## Phase 1: Setup

- [x] T001 إنشاء الـ monorepo: `apps/server`، `apps/app`، `packages/quran-data`، `infra/`، مع `pnpm-workspace.yaml` و`.editorconfig` و`.gitignore`
- [x] T002 [P] تهيئة NestJS في `apps/server` مع ESLint وPrettier وJest وإعداد `@nestjs/config`
- [x] T003 [P] تهيئة Flutter في `apps/app` لمنصات android وios وwindows وweb، مع Riverpod وgo_router وflutter_lints
- [x] T004 [P] `infra/docker-compose.yml`: postgres:16، redis:7، minio
- [x] T005 [P] إعداد l10n في التطبيق: `l10n/app_ar.arb` و`app_en.arb`، والعربية افتراضية، وRTL، وخط عربي واضح
- [ ] T006 (جزئي: وظيفتا الخادم وFlutter في `.github/workflows/ci.yml` تعملان: lint + build + test + اختبارات العزل + audit + analyze. الباقي: Schemathesis، ويحتاج توليد `openapi.json` من الخادم عبر `@nestjs/swagger` ولا يوجد بعد) GitHub Actions `ci.yml`: lint + test للخادم والتطبيق + اختبارات العزل + فحص المكتبات (`pnpm audit`، `dart pub outdated`)، ويمنع الدمج عند الفشل، ويشمل اختبارات العقود (Schemathesis على OpenAPI)
- [x] T007 [P] `deploy-staging.yml` و`deploy-prod.yml` بصورة Docker للخادم، والإنتاج يتطلب موافقة يدوية

- [x] T008 [P] مكوّن تاريخ مشترك (هجري + ميلادي) حسب التقويم الرسمي الليبي من جدول `hijri_month_starts` (يعمل دون إنترنت)، مع اختبارات: شهر معلن، شهر غير معلن (تقريبي)، تصحيح بداية شهر. وشاشة مشرف المنصة لإدخال بدايات الأشهر
- [x] T009 [P] TLS 1.2+ في الـ reverse proxy، وأن staging والإنتاج على قاعدتين منفصلتين حتى لو على خادم واحد (Oracle Always Free في التجربة)

## Phase 2: Foundational (يحجب كل القصص)

- [x] T010 Prisma schema للجداول المشتركة وجداول المدرسة في `apps/server/prisma/schema.prisma` حسب data-model.md
- [x] T011 سياسات RLS في `apps/server/prisma/rls/*.sql` + سكربت `db:rls` + مستخدم قاعدة بيانات `app_user` بلا BYPASSRLS
- [x] T012 اختبار (Vitest، وpostgres محلي أو خدمة CI بدل Testcontainers): `test/isolation/rls.spec.ts` يتصل كـ `app_user` دون ضبط `app.school_id` ويتوقع صفر صفوف، ثم بمدرسة A ويتوقع عدم رؤية B
- [x] T013 `common/school-scope`: guard يحدد المدرسة من `X-School-Id` والعضوية، وPrisma extension يغلّف كل استعلام بمعاملة `SET LOCAL app.school_id`
- [x] T014 [P] `common/errors`: فلتر أخطاء موحّد بالرموز في contracts/api.md
- [x] T015 [P] `common/app-version`: interceptor يقرأ `X-App-Version` ويرد 426 لما هو أقدم من `MIN_SUPPORTED_APP_VERSION`
- [x] T016 [P] `common/audit`: interceptor + decorator `@Audited('student.read')` يكتب في `audit_log`
- [x] T017 [P] rate limiting عبر `@nestjs/throttler` مع Redis
- [x] T018 مولّد اختبارات العزل: `test/isolation/endpoints.spec.ts` يمر على كل route في OpenAPI ويحاول الوصول ببيانات مدرسة أخرى، ويتوقع 404 أو 403
- [x] T019 التطبيق: `core/db` بـ Drift + SQLCipher، والمفتاح في `flutter_secure_storage`، وتعطيل التخزين المحلي على الويب (`kIsWeb`)
- [x] T020 [P] التطبيق: `core/api` عميل HTTP بـ dio يضيف الترويسات، ويجدد الرمز تلقائياً، ويعالج 426 بشاشة "حدّث التطبيق"

## Phase 3: User Story 2 - الدخول والأدوار (P1) 🎯

- [x] T030 [US2] اختبارات: `test/integration/auth.spec.ts` — دخول صحيح وخاطئ، قفل بعد 5 محاولات، تدوير refresh، كشف إعادة الاستعمال يلغي العائلة
- [x] T031 [US2] `modules/auth`: login، refresh، logout بـ argon2id وJWT 15 دقيقة
- [x] T032 [US2] اختبارات: `link-code.spec.ts` — كود صالح، منتهٍ، مستعمل، ولي أمر موجود مسبقاً
- [x] T033 [US2] `POST /link-codes` و`POST /auth/link-code/redeem`
- [x] T034 [US2] `GET /me` و`GET /me/features`
- [ ] T035 [US2] (جزئي: منجز كله عدا مسح QR لكود ربط ولي الأمر، ويحتاج حزمة كاميرا أصلية تُجرَّب على جهاز؛ الإدخال اليدوي للكود يعمل) التطبيق (نسخة الويب للإدارة فقط: مدير، مشرف المنصة، الجهة المشرفة، المشرف المخوَّل؛ ومن يدخل بدور معلم أو ولي أمر تظهر له رسالة توجّهه إلى التطبيق): شاشة الدخول، وشاشة ربط ولي الأمر بالكود أو مسح QR، وشاشة اختيار الدور، وقفل PIN محلي
- [x] T036 [US2] التطبيق: widget tests لشاشات الدخول بالعربية RTL

- [x] T037 [US2] خروج تلقائي بعد 15 دقيقة خمول على ويندوز والويب (NFR-018) + اختبار
- [x] T038 [US2] سحب الجهاز: إلغاء الجهاز في الخادم وإرسال أمر مسح البيانات المحلية مع المزامنة (NFR-013) + اختبار
- [x] T039 [US2] كود الدخول الأول للمعلم (مثل كود ولي الأمر) وإعادة تعيين كلمة المرور من المدير (قرارا C3 وC4) + اختبارات

## Phase 4: User Story 1 - المدارس والجهات (P1)

- [x] T040 [US1] اختبارات: إنشاء مدرسة، تعيين مدير، مدير A لا يرى B، الجهة المشرفة ترى إحصائيات بلا أسماء
- [x] T041 [US1] `modules/organizations` و`modules/schools`
- [x] T042 [US1] دالة `org_school_summary(org)` (SECURITY DEFINER) بدل view لأن العزل يمنع القراءة عبر المدارس؛ تُرجع أعداداً فقط بلا بيانات شخصية
- [x] T043 [US1] التطبيق: لوحة مشرف المنصة (إنشاء جهة ومدرسة)، وإعدادات المدرسة للمدير

## Phase 5: User Story 5 - بيانات المصحف (P1)

- [~] T050 [US5] (قالون منجز في 0.5 من استخراج أحمد؛ حفص لاحقاً) `packages/quran-data`: JSON للسور والآيات وجداول الصفحات لطبعتي قالون وحفص، مع ملف `SOURCES.md` يذكر المصدر والترخيص — **محجوبة بسؤال في research.md**
- [x] T051 [US5] (قالون) اختبارات: عدد الآيات لكل سورة، وصفحة آيات معروفة في كل طبعة، وحساب صفحات نطاق
- [x] T052 [US5] `modules/mushaf` + seed + `GET /mushaf/editions/:code/bundle` مع ETag
- [x] T053 [US5] التطبيق: تنزيل الحزمة وتخزينها محلياً (في محرك المزامنة)، ودالة `MushafData.pagesBetween(from, to)` (الحزمة خاصة بطبعة المدرسة)

## Phase 6: User Story 3 - الاستيراد من Excel (P1)

- [x] T060 [US3] اختبارات: ملف صالح، ملف بأخطاء بأرقام صفوفها، ولي أمر مكرر، ترميز عربي، 1,000 صف في أقل من 30 ثانية
- [x] T061 [US3] قالب Excel بأعمدة عربية في `GET /imports/template`
- [x] T062 [US3] (التخزين محلي عبر FileStore؛ S3 لاحقاً) `modules/imports`: رفع إلى S3 ← مهمة BullMQ تحلل بـ exceljs ← معاينة ← commit في معاملة واحدة
- [x] T063 [US3] أكواد أولياء الأمور بعد الحفظ: الخادم يعيدها مرة واحدة في رد `POST /imports/:id/commit` (لا تُخزَّن بنص صريح)، وملف PDF العربي يُولَّد في التطبيق (T064) لأن الخادم بلا خط عربي ولا تشكيل
- [x] T064 [US3] التطبيق: شاشة الاستيراد للمدير (رفع، معاينة، أخطاء، تأكيد)

## Phase 7: People & Halaqat (يخدم US1 وUS3)

- [x] T070 (جزئي: الطلاب والأقسام والحلقات والتسجيل منجزة في 0.6أ؛ بقي المعلمون عبر `/staff`: الآن منجز أيضاً في 0.6ب، فبقي T072 Flutter فقط) اختبارات: CRUD الطلاب والمعلمين والحلقات، والمعلم يرى طلاب حلقاته فقط
- [x] T071 `modules/people` و`modules/halaqat` حسب contracts/api.md
- [x] T072 التطبيق: شاشات المدير لإدارة الطلاب والمعلمين والحلقات (جداول مع بحث وترقيم صفحات)

- [x] T073 صور الطلاب مقفلة: endpoint موافقة ولي الأمر (`photo_consent`)، واختبار أن الصورة لا تُرجَع دونها (NFR-017)
- [x] T074 التخويل (مشرفة البنات مثلاً مخوَّلة بقسم البنات فقط؛ مسؤول أعلى واحد للمدرسة بكل الصلاحيات، ومدير المدرسة الواحد يشمل قسمي البنين والبنات): جدول `access_grants` وendpoints، ودور `supervisor` للقراءة فقط بنطاق (مدرسة/قسم/حلقة)، وتوسيع اختبارات العزل: لا يرى خارج نطاقه، والسحب يوقف الوصول فوراً، وكل منح وسحب في audit_log
- [x] T076 سقف 20 طالباً للحلقة: اختبار أن إضافة الطالب 21 يُرفض برمز `HALAQA_FULL`، وأن الإضافة والإخراج بين الحلقات مفتوحان للمعلم الأساسي حسب الظروف (مع حفظ التاريخ في `enrollments`)
- [x] T075 الأقسام (`sections`) و`halaqa_teachers` (أكثر من معلم للحلقة) وتثبيت رواية المدرسة عند أول تسميع (`riwayah_locked_at`): تُعدَّل قبله من مشرف المنصة فقط، وبعده يُرفض التعديل. وكل حدث يحمل `mushaf_edition_id` + اختبارات

## Phase 8: User Story 4 - مفاتيح الميزات (P2)

- [x] T080 [US4] اختبارات: وحدة مطفأة ترد 403 `FEATURE_DISABLED`، ومدرسة أخرى غير متأثرة
- [x] T081 [US4] `modules/feature-flags` + decorator `@RequireFeature()`
- [x] T082 [US4] التطبيق: `core/flags` يقرأ `/me/features` ويخفي الشاشات المطفأة (الافتراضي مطفأ، ويُحفظ آخر رد للعمل دون اتصال؛ تُخفى حلقات المعلم والمزامنة بـ `daily_record_v1` وبوابة ولي الأمر بـ `guardian_portal`)

## Phase 9: User Story 6 - التصدير (P2)

- [x] T090 [US6] اختبارات: الملف يحوي كل الجداول ولا يحوي صفاً من مدرسة أخرى
- [x] T091 [US6] `modules/exports`: مهمة BullMQ تولّد ZIP (CSV + JSON) ورابط موقّع صالح 24 ساعة

## Phase 10: Polish

- [~] T100 [P] Sentry في الخادم والتطبيق، مع حذف البيانات الشخصية من التقارير — الخادم منجز (0.10)، التطبيق ينتظر Flutter
- [x] T101 [P] نسخ احتياطي يومي مشفّر لقاعدة البيانات + سكربت استرجاع مُختبَر
- [ ] T102 [P] بناء ويندوز MSIX + توقيع + تحديث تلقائي (مسار beta ومسار stable)
- [~] T103 تشغيل quickstart.md من الصفر والتأكد أنه يعمل — جُرِّب جانب الخادم (migrate وrls وتشغيل) ونجح؛ ينقص seed وOpenAPI وخطوات Flutter
- [~] T104 `/speckit.analyze` والتأكد من تغطية كل FR بمهمة — منجز يدوياً في `analysis.md` (ظهرت 3 ثغرات: الشعار وQR وتدقيق القراءة؛ الأخيرة أُصلحت)
- [x] T110 [P] رفع شعار المدرسة (FR-002، اختياري): `PUT/GET/DELETE /school-logo`، PNG أو JPEG بفحص المحتوى، حتى 512 كيلوبايت. طباعته في الشهادات والتقارير تأتي مع وحدتها
- [x] T111 [P] رسم QR لكود ولي الأمر في التطبيق (FR-013) مع PDF الأكواد T064

---

## Dependencies

- Phase 1 ← Phase 2 ← كل القصص.
- US2 (الدخول) قبل US1 وUS3.
- US5 (المصحف) يحجب `002-daily-record`.
- اختبار العزل T018 يُشغَّل بعد كل قصة تضيف endpoints.
