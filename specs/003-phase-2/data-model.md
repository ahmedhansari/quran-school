# Data Model: المرحلة 2

كل الترحيلات مضافة فقط ولها تراجع (المادة 5). كل جدول بمدرسة له `school_id` وسياسة RLS. جداول الأحداث لا UPDATE ولا DELETE.

## exams
- `schools.exam_unit_juz smallint default 1` (1 أو 5)، `schools.exam_pass_mark smallint default 70`.
- `exam_assignments`: `id`, `school_id`, `student_id`, `examiner_membership_id`, `unit_juz`, `from/to_surah:ayah`، `scheduled_for date`, `status` (`assigned|cancelled`)، `created_by`, `created_at`. يُلغى بتغيير الحالة (جدول عمل لا حدث).
- `exam_results` (حدث، بلا تعديل): `id` UUIDv7 من الجهاز، `school_id`, `student_id`, `assignment_id?`, `examiner_membership_id`, `corrects_result_id?`, النطاق `surah:ayah`, `score 0..100`, `outcome` (`pass|retry`), `note?`, `recorded_at`, `received_at`, `device_id`, `app_version`.
- الفجوة تُحسب عند الطلب، ولا تُخزَّن.

## reports
- لا جداول جديدة. تقرأ `attendance_events` و`recitation_events` و`student_progress`.

## staff_attendance
- `staff_attendance_events` (حدث): `id`, `school_id`, `membership_id`, `session_date`, `status`, `recorded_by`, `recorded_at`, `received_at`.

## notes
- `teacher_notes`: `id`, `school_id`, `student_id`, `recitation_event_id?`, `author_membership_id`, `kind` (`text|audio`), `body?`, `audio_key?`, `audio_seconds?`, `created_at`, `audio_deleted_at?`.

## external_notifications
- `guardian_channel_consents`: `guardian_user_id`, `school_id`, `channel`, `granted_at`, `revoked_at?`.
- `outbound_messages`: `id`, `school_id`, `guardian_user_id`, `channel`, `template`, `dedupe_key unique`, `status` (`queued|sent|failed`), `attempts`, `last_error?`, `created_at`, `sent_at?`.
- `schools.external_monthly_cap int default 500`.

## messaging
- `message_threads`: `id`, `school_id`, `guardian_user_id`, `student_id`, `teacher_membership_id?` (فارغ = الإدارة), `created_at`.
- `messages` (حدث): `id`, `thread_id`, `school_id`, `sender_user_id`, `body (<=1000)`, `created_at`.
- `message_reads`: `thread_id`, `user_id`, `read_at`.

## waiting_list
- `waiting_requests`: `id`, `school_id`, `student_name`, `guardian_name`, `guardian_phone`, `gender`, `birth_date?`, `status` (`waiting|accepted|rejected|withdrawn`), `position`, `student_id?`, `created_at`, `decided_at?`.

## transfers
- `transfer_requests`: `id`, `from_school_id`, `to_school_id`, `global_student_id`, `student_id`, `status`, `guardian_consent_at?`, `from_admin_approved_at?`, `to_student_id?`, `created_at`, `completed_at?`. جدول عابر للمدارس: يُقرأ عبر دوال `SECURITY DEFINER` ضيقة فقط.

## org_stats
- `org_daily_stats`: `organization_id`, `school_id`, `stat_date`, مؤشرات مجمعة فقط.
