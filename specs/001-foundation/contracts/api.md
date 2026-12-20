# API Contracts: الأساس (001-foundation)

- الأساس: `/api/v1`
- كل الطلبات (عدا الدخول) تحمل `Authorization: Bearer <access_token>`.
- كل الطلبات تحمل `X-App-Version: <semver>` و`X-Device-Id: <uuid>`.
- الطلبات الخاصة بمدرسة تحمل `X-School-Id: <uuid>`، ويتحقق الخادم من العضوية.
- مصدر الحقيقة ملف OpenAPI يولّده NestJS في `apps/server/openapi.json`، وتُختبر العقود عليه في CI.

## رموز الأخطاء الموحدة

```json
{ "error": { "code": "FEATURE_DISABLED", "message": "..." } }
```

| HTTP | code | المعنى |
| --- | --- | --- |
| 401 | `UNAUTHENTICATED` | رمز مفقود أو منتهٍ |
| 403 | `FORBIDDEN` | الدور لا يسمح |
| 403 | `FEATURE_DISABLED` | الوحدة مطفأة لهذه المدرسة |
| 403 | `SCHOOL_SUSPENDED` | المدرسة معطّلة |
| 404 | `NOT_FOUND` | غير موجود، أو موجود في مدرسة أخرى (لا نكشف الفرق) |
| 409 | `CONFLICT` | تكرار |
| 422 | `VALIDATION_FAILED` | بيانات غير صالحة، مع `details[]` |
| 426 | `APP_UPDATE_REQUIRED` | نسخة التطبيق أقدم من المدعوم |
| 429 | `RATE_LIMITED` | تجاوز عدد الطلبات |

## Auth

| Method | Path | الوصف |
| --- | --- | --- |
| POST | `/auth/login` | `{phone, password}` ← `{access_token, refresh_token, user, memberships[]}` |
| POST | `/auth/refresh` | `{refresh_token}` ← زوج جديد، والقديم يُلغى |
| POST | `/auth/logout` | يلغي refresh token الحالي |
| POST | `/auth/link-code/redeem` | `{code, phone, password, display_name}` ← ينشئ حساب ولي الأمر أو يربطه |
| GET | `/me` | المستخدم وعضوياته |
| GET | `/me/features` | `{school_id: {feature: bool}}` لكل مدارس المستخدم |

## Platform / Organizations / Schools

| Method | Path | الدور |
| --- | --- | --- |
| POST | `/organizations` | platform_admin |
| GET | `/organizations/:id/summary` | org_admin — إحصائيات مجمّعة فقط |
| POST | `/schools` | platform_admin |
| GET | `/schools/:id` | أعضاء المدرسة |
| PATCH | `/schools/:id` | school_admin |
| PUT | `/schools/:id/features/:feature` | platform_admin — `{enabled}` |

## People

| Method | Path | الدور |
| --- | --- | --- |
| GET | `/students?halaqa_id=&q=&page=` | school_admin، teacher (حلقاته فقط) |
| POST | `/students` | school_admin |
| PATCH | `/students/:id` | school_admin |
| POST | `/students/:id/guardians` | school_admin |
| POST | `/staff` | school_admin — `{phone, display_name, role}` |
| POST | `/link-codes` | school_admin — `{guardian_phone, student_ids[]}` ← الكود + رابط PDF |

| POST/DELETE | `/access-grants` | school_admin — تخويل مشرف بنطاق (مدرسة/قسم/حلقة) وسحبه |
| GET/POST | `/sections` | school_admin |
| PUT | `/platform/hijri-months/:year/:month` | platform_admin — `{gregorian_start}` |
| GET | `/hijri-months` | أي مستخدم — يخزّنها التطبيق محلياً |

## Halaqat

| Method | Path | الدور |
| --- | --- | --- |
| GET/POST | `/halaqat` | school_admin |
| PATCH | `/halaqat/:id` | school_admin |
| POST | `/halaqat/:id/enrollments` | school_admin — `{student_id}` |
| POST | `/enrollments/:id/end` | school_admin |

## Imports / Exports

| Method | Path | الوصف |
| --- | --- | --- |
| GET | `/imports/template` | قالب Excel |
| POST | `/imports` | رفع ملف (multipart) ← `{import_id}` |
| GET | `/imports/:id` | الحالة والمعاينة والأخطاء |
| POST | `/imports/:id/commit` | الحفظ |
| POST | `/exports` | طلب تصدير |
| GET | `/exports/:id` | الحالة ورابط التنزيل |

## Mushaf

| Method | Path | الوصف |
| --- | --- | --- |
| GET | `/mushaf/editions` | الطبعات |
| GET | `/mushaf/editions/:code/bundle` | حزمة كاملة يخزّنها التطبيق محلياً (مع ETag) |

> حقول الحزمة: `surahs` و`pages` و`juz_starts`، و`ayah_lines` (مصفوفة مسطّحة من أزواج `[start_line, end_line]` لكل آية بترتيب السورة والآية؛ الصفحات من `pages`)، و`page_lines` (`[page, line, type]` للأسطر غير النصية)، و`divisions` (480 عنصراً بترتيب الثمن `[surah, ayah, page, line]`؛ الربع والحزب والجزء تُشتق من رقم الثمن).
