# Data Model: السجل اليومي (002-daily-record)

يكمّل `specs/001-foundation/data-model.md`. كل الجداول هنا تحمل `school_id` وRLS.

## recitation_events (append-only)

| الحقل | النوع | ملاحظات |
| --- | --- | --- |
| id | uuid PK | **يولّده الجهاز** (UUIDv7 ليكون مرتباً زمنياً) |
| school_id | uuid | |
| student_id | uuid FK | |
| halaqa_id | uuid FK | الحلقة وقت التسجيل |
| teacher_membership_id | uuid FK | |
| type | enum(new, minor_review, major_review, correction) | |
| corrects_event_id | uuid NULL | لحدث `correction` فقط |
| mushaf_edition_id | uuid | طبعة المصحف وقت التسجيل (ترقيم الآيات يختلف بين الروايات). رواية المدرسة تُثبَّت بعد أول تسميع |
| session_slot | smallint NULL | رقم جلسة الحلقة (1 أو 2) تملؤه الواجهة تلقائياً |
| from_surah, from_ayah, to_surah, to_ayah | smallint | |
| grade | smallint CHECK 1..5 | |
| error_tags | text[] | hifz، tajweed، tashkeel، hesitation |
| note | text NULL | |
| recorded_at | timestamptz | ساعة الجهاز |
| received_at | timestamptz | ساعة الخادم |
| device_id | text | |
| app_version | text | |
| schema_version | smallint | لدعم النسخ القديمة |

- ممنوع `UPDATE` و`DELETE` على هذا الجدول لمستخدم التطبيق (`REVOKE UPDATE, DELETE`).
- فهارس: `(school_id, student_id, recorded_at)`، `(school_id, halaqa_id, recorded_at)`.
- يُقسَّم حسب الشهر عند تجاوز 10 ملايين صف.

## attendance_events (append-only)

| الحقل | النوع | ملاحظات |
| --- | --- | --- |
| id | uuid PK | من الجهاز |
| school_id, student_id, halaqa_id | uuid | |
| session_date | date | |
| session_slot | smallint NOT NULL DEFAULT 1 | بعض الحلقات تنعقد مرتين في اليوم |
| status | enum(present, absent, late, excused) | |
| recorded_at, received_at | timestamptz | |
| device_id, app_version | text | |

الحالة النهائية للطالب في (يوم، جلسة) = الحدث ذو أحدث `recorded_at`. تُحسب في view `attendance_current`.

## memorization_plans

| الحقل | النوع | ملاحظات |
| --- | --- | --- |
| student_id | uuid PK | |
| school_id | uuid | |
| direction | enum(forward, backward) | forward = من البقرة، backward = من الناس |
| start_surah, start_ayah | smallint | |
| daily_new_ayahs | smallint NULL | |
| daily_new_lines | smallint NULL | بديل بالأسطر |
| daily_new_thumns | smallint NULL | بديل بالأثمان (1 ثمن، 2 ربع، 4 نصف حزب، 8 حزب)، يُستعمل إن غابت الآيات والأسطر لا يتقدمان عليه: الترتيب آيات ثم أثمان ثم أسطر |
| minor_review_pages | smallint | |
| major_review_juz | numeric(3,1) | |
| major_review_thumns | smallint NULL | مقدار المراجعة الكبرى بالأثمان (1 ثمن، 2 ربع، 4 نصف حزب، 8 حزب، 16 جزء)، وإن وُجد حلّ محل `major_review_juz` |
| updated_at, updated_by | | بيانات إدارية: يفوز آخر تعديل |

## student_progress (projection)

| الحقل | النوع | ملاحظات |
| --- | --- | --- |
| student_id | uuid PK | |
| school_id | uuid | |
| last_new_surah, last_new_ayah | smallint | آخر موضع حفظ جديد |
| total_pages_memorized | numeric | |
| solid_pages | numeric | ما نالت مراجعته الأخيرة 4 أو 5 |
| last_recitation_at | timestamptz | |
| struggling_reason | text NULL | |
| computed_at | timestamptz | |

يُعاد حسابه للطالب بعد كل دفعة مزامنة تخصه (مهمة BullMQ)، وكاملاً كل ليلة. يُحسب في الخادم وفي التطبيق بنفس الخوارزمية (حزمة اختبارات مشتركة بنفس الحالات).

## daily_school_stats

`(school_id, halaqa_id NULL, stat_date, attendance_rate, new_pages, solid_pages, review_success_rate, struggling_count)` — يُملأ ليلاً الساعة 02:00 بتوقيت المدرسة.

## sync_cursors

`(device_id, user_id, school_id, last_pulled_at, last_seen_app_version)`

## guardian_notification_prefs

`(guardian_user_id, frequency enum(daily, weekly, off), channel enum(push, whatsapp, sms))`

## جلسات الحلقة

موعد كل جلسة يحدده المعلم الأساسي للحلقة بنفسه في `halaqat.schedule` (يوم، رقم الجلسة، وقت البداية)، وللمدير تعديله. الجلسة الحالية في التطبيق تُحدَّد من الوقت الحالي وأقرب جلسة في الجدول.

## الجداول على الجهاز (Drift)

نفس الأعمدة لما يخص حلقات المعلم فقط، إضافة إلى:

- `outbox(id, entity_type, entity_id, payload json, created_at, attempts, last_error)`
- `sync_state(key, value)` — يحفظ `last_pulled_at` و`school_id`
- بيانات المصحف المحلية من حزمة `/mushaf/editions/:code/bundle`
