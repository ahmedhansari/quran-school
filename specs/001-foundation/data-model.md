# Data Model: الأساس (001-foundation)

كل الجداول بأسماء إنجليزية بصيغة snake_case. كل جدول خاص بمدرسة يحمل `school_id NOT NULL` وتُطبَّق عليه سياسة RLS. المعرّفات كلها `uuid`.

## الجداول المشتركة (بلا school_id)

### organizations
| الحقل | النوع | ملاحظات |
| --- | --- | --- |
| id | uuid PK | |
| name | text | |
| status | enum(active, suspended) | |
| created_at | timestamptz | |

### users
| الحقل | النوع | ملاحظات |
| --- | --- | --- |
| id | uuid PK | |
| phone | text UNIQUE | بصيغة E.164، مثل +2189XXXXXXXX |
| password_hash | text | argon2id |
| display_name | text | |
| is_platform_admin | boolean | default false |
| locale | text | default 'ar' |
| created_at, updated_at | timestamptz | |

### refresh_tokens
| الحقل | النوع | ملاحظات |
| --- | --- | --- |
| id | uuid PK | |
| user_id | uuid FK | |
| token_hash | text | |
| family_id | uuid | كل سلسلة تدوير لها عائلة؛ إعادة الاستعمال تُلغي العائلة |
| device_id | text | |
| expires_at, revoked_at | timestamptz | |

### Mushaf (بيانات مرجعية)
- `mushaf_editions(id, code, riwayah, name)` — مثل `qalun-libya`، `hafs-madinah`
- `surahs(number PK, name_ar, ayah_count)`
- `ayahs(id, surah, ayah, UNIQUE(surah, ayah))` — ترقيم الآيات قد يختلف بين الروايات، لذلك يحمل `edition_id` حين يلزم
- `ayah_pages(edition_id, surah, ayah, page, juz, hizb_quarter)`

## جداول المدرسة (تحمل school_id + RLS)

### schools
| الحقل | النوع | ملاحظات |
| --- | --- | --- |
| id | uuid PK | هو نفسه school_id |
| organization_id | uuid FK NULL | |
| name | text | |
| logo_key | text NULL | مفتاح في S3 |
| mushaf_edition_id | uuid FK | |
| timezone | text | default 'Africa/Tripoli' |
| study_days | smallint[] | default الأحد–الخميس |
| weekly_summary_day | smallint | default السبت |
| weekly_summary_time | time | default 18:00 |
| riwayah_locked_at | timestamptz NULL | تُختار الرواية عند إنشاء المدرسة (قالون أو حفص)، وتُثبَّت عند أول تسميع فلا تتغير. قبل أول تسميع (أي أثناء التجربة) يعدّلها مشرف المنصة |
| hijri_adjust_days | smallint | default 0 |
| status | enum(active, suspended) | |

### memberships
| الحقل | النوع | ملاحظات |
| --- | --- | --- |
| id | uuid PK | |
| user_id | uuid FK | |
| school_id | uuid FK | |
| role | enum(school_admin, supervisor, teacher, guardian, student) | supervisor = مشرف مخوَّل بقراءة نطاق محدد |
| status | enum(active, disabled) | |
| UNIQUE | (user_id, school_id, role) | |

`org_admin` يُخزَّن في `org_memberships(user_id, organization_id)`.

### students
| الحقل | النوع | ملاحظات |
| --- | --- | --- |
| id | uuid PK | |
| global_student_id | uuid | ثابت عبر المدارس، يُستعمل عند النقل |
| school_id | uuid FK | |
| full_name | text | |
| gender | enum(m, f) | |
| birth_date | date NULL | |
| photo_key | text NULL | مقفلة افتراضياً |
| photo_consent | boolean | default false |
| status | enum(active, graduated, transferred, left) | |
| user_id | uuid FK NULL | إن كانت له واجهة طالب |

### guardian_links
| الحقل | النوع | ملاحظات |
| --- | --- | --- |
| guardian_user_id | uuid FK | |
| student_id | uuid FK | |
| school_id | uuid FK | |
| relation | enum(father, mother, other) | |
| PK | (guardian_user_id, student_id) | |

### link_codes
| الحقل | النوع | ملاحظات |
| --- | --- | --- |
| id | uuid PK | |
| school_id | uuid FK | |
| code_hash | text | الكود نفسه لا يُخزَّن |
| guardian_phone | text | |
| student_ids | uuid[] | |
| expires_at | timestamptz | 30 يوماً |
| used_at | timestamptz NULL | استعمال واحد |

### halaqat و enrollments
- `halaqat(id, school_id, name, section_id NULL, level, schedule jsonb, status)` — `schedule` يحدد جلسات كل يوم: `[{day, slot, start_time}]`
- `halaqa_teachers(halaqa_id, membership_id, school_id, is_primary)` — الحلقة لها معلم أساسي، ويجوز معلم مساعد
- `halaqat.max_students smallint default 20` — السقف 20 طالباً في الحلقة، والخادم يرفض الإضافة بعده (إلا بإعداد يرفعه المدير صراحةً)
- `sections(id, school_id, name, gender enum(m, f), location)` — قسم بنين/بنات اختياري
- `enrollments(id, school_id, student_id, halaqa_id, from_date, to_date NULL)`

### feature_flags
| الحقل | النوع | ملاحظات |
| --- | --- | --- |
| school_id | uuid FK | |
| feature | text | مثل `exams`، `fees`، `student_app` |
| enabled | boolean | |
| updated_by, updated_at | | |
| PK | (school_id, feature) | |

### imports
`imports(id, school_id, uploaded_by, file_key, status enum(parsing, preview, committing, done, failed), preview jsonb, error_count, row_count)`

### exports
`exports(id, school_id, requested_by, status, file_key, expires_at)`

### audit_log
| الحقل | النوع | ملاحظات |
| --- | --- | --- |
| id | bigserial PK | |
| school_id | uuid NULL | |
| actor_user_id | uuid | |
| action | text | مثل `student.read`، `student.update` |
| entity_type, entity_id | text, uuid | |
| at | timestamptz | |
| ip, device_id | text | |

جدول يُضاف إليه فقط، ويُقسَّم شهرياً (partitioning).

### access_grants (التخويل)
| الحقل | النوع | ملاحظات |
| --- | --- | --- |
| id | uuid PK | |
| school_id | uuid FK | |
| membership_id | uuid FK | المشرف المخوَّل (role = supervisor) |
| scope_type | enum(school, section, halaqa) | |
| scope_id | uuid NULL | |
| granted_by, granted_at, revoked_at | | المدير وحده يمنح ويسحب، وكلاهما في audit_log |

قراءة فقط. المشرف لا يسجّل تسميعاً إلا إن عُيّن معلماً.

### hijri_month_starts (مرجعي مشترك، بلا school_id)
`hijri_month_starts(hijri_year, hijri_month, gregorian_start, announced boolean)` — التقويم الرسمي الليبي، يحدّثه مشرف المنصة عند كل إعلان رسمي. للأشهر غير المعلنة يُعرض حساب تقريبي. كل التواريخ في قاعدة البيانات ميلادية، والهجري للعرض فقط. يُنزَّل إلى الأجهزة مع المزامنة.

## جداول تُضاف في 002-daily-record

`recitation_events`، `attendance_events`، `memorization_plans`، `student_progress`. تفاصيلها في `specs/002-daily-record/data-model.md`.

## سياسة RLS (نموذج يطبَّق على كل جدول مدرسة)

```sql
ALTER TABLE students ENABLE ROW LEVEL SECURITY;
ALTER TABLE students FORCE ROW LEVEL SECURITY;

CREATE POLICY school_isolation ON students
  USING (school_id = current_setting('app.school_id', true)::uuid)
  WITH CHECK (school_id = current_setting('app.school_id', true)::uuid);
```

- إن لم يُضبط `app.school_id` تُرجع السياسة صفر صفوف (fail closed).
- مستخدم قاعدة البيانات للتطبيق `app_user` بلا `BYPASSRLS`. مستخدم الـ migrations منفصل.
- عمليات الجهة المشرفة والإحصائيات المجمّعة تمر عبر views مخصصة لا تكشف أسماء الطلاب.

## الفهارس الأساسية

- كل جدول مدرسة: فهرس يبدأ بـ `school_id`.
- `users(phone)` فريد.
- `enrollments(halaqa_id) WHERE to_date IS NULL`.
- `ayah_pages(edition_id, surah, ayah)`.
