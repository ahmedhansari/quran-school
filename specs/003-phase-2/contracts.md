# عقود API لوحدات المرحلة 2

كل المسارات تحتاج `Authorization` و`X-School-Id` (عدا مسار الجهة)، ومفتاح الميزة مطفأ افتراضيا فتُرجع `403 FEATURE_DISABLED`. معرّفات الأحداث UUIDv7 يولدها الجهاز، وإعادة الإرسال تُرجع `status: "duplicate"` بلا أثر.

| الوحدة | المفتاح | المسار | الدور |
| --- | --- | --- | --- |
| exams | `exams` | `GET/PUT /exams/settings` | مدير |
| | | `GET /exams/ready` | مدير، مشرف |
| | | `POST/GET /exams/assignments`، `DELETE /exams/assignments/:id` | مدير (القراءة: الممتحن أيضا) |
| | | `POST /exams/results` (idempotent)، `GET /exams/results?student_id=` | ممتحن معيَّن، (قراءة: مدير/ممتحن) |
| | | `GET /exams/gap` | مدير فقط |
| | | `GET /guardian/children/:id/exams` | ولي أمر (بلا مقارنة) |
| reports | `reports` | `GET /reports/halaqa/:id?from&to`، `GET /reports/teacher/:userId?from&to` | مدير، مشرف مخوَّل |
| staff_attendance | `staff_attendance` | `GET /staff-attendance?date=`، `POST /staff-attendance` | مدير |
| | | `GET /staff-attendance/me` | كل موظف (سجله فقط) |
| notes | `notes` | `POST /notes` (نص ≤500)، `POST /notes/audio` (multipart، ≤60 ث، ≤2MB) | معلم الطالب، مدير |
| | | `GET /notes?student_id=`، `GET /notes/:id/audio` (بث بعد فحص الصلاحية، لا رابط عام) | معلم، مدير، مشرف، ولي أمر لابنه |
| | | `GET /guardian/children/:id/notes` | ولي أمر |
| external_notifications | `external_notifications` | `GET /guardian/channel-consents`، `PUT /guardian/channel-consents/whatsapp` | ولي أمر |
| | | `GET /external-notifications/status` | مدير |
| | | `GET /platform/external-usage` | مشرف المنصة |
| messaging | `messaging` | `GET /messaging/contacts`، `POST /messaging/threads` | ولي أمر |
| | | `GET /messaging/threads`، `GET/POST /messaging/threads/:id/messages`، `POST /messaging/threads/:id/read` | طرفا المحادثة |
| | | `GET /messaging/admin/threads`، `GET /messaging/admin/threads/:id/messages` (مسجَّل في التدقيق) | مدير |
| | | `GET/PUT /messaging/settings` | مدير |
| waiting_list | `waiting_list` | `POST/GET /waiting-list`، `POST /waiting-list/:id/{accept,reject,withdraw}` | مدير |
| transfers | `transfers` | `POST /guardian/children/:id/transfer-code`، `DELETE /guardian/transfer-offers/:id` | ولي أمر |
| | | `GET /transfers`، `POST /transfers/redeem`، `POST /transfers/:id/{approve,complete}`، `GET /transfers/:id/summary` | مدير (كل مدرسة بدورها) |
| org_stats | `org_stats` | `GET /organizations/:id/stats?from&to` | عضو الجهة، مشرف المنصة |

## انحرافات عن `spec.md` (مسجَّلة عمدا)
- **النقل**: يبدأ بكود يولده ولي الأمر (وهو موافقته)، لا بطلب من المدرسة المستقبلة. بهذا لا يوجد طلب أصلا دون موافقة، ولا تعرف المدرسة المستقبلة شيئا عن الطالب قبلها. ويلزم موافقة مدير المدرسة القديمة (الافتراض الأكثر تحفظا).
- **الصوت**: يُبثّ بعد فحص الصلاحية في كل طلب بدل «رابط مؤقت»، فلا مسار عام جديد خارج العزل.
- **خلاصة النقل**: تُحفظ كنطاقات `surah:ayah` وتُحسب صفحاتها بطبعة المدرسة المستقبلة، لكنها لا تدخل بعد في `student_progress` للمدرسة الجديدة (إعادة الحساب تعتمد على الأحداث)؛ قرار منتج مطلوب.
- **تقارير PDF**: يُرسم الـPDF في التطبيق من JSON، كتقرير الطالب (FR-071).
- **إشعارات الرسائل الجديدة**: لم تُبنَ بعد؛ الإعداد (`hours_start/hours_end`) والعلم `teacher_available` جاهزان.
