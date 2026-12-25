# المدرسة القرآنية · Quran School

[![CI](https://github.com/ahmedhansari/quran-school/actions/workflows/ci.yml/badge.svg)](https://github.com/ahmedhansari/quran-school/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

[English](README.en.md)

منصة مفتوحة المصدر لإدارة مدارس تحفيظ القرآن. يسجّل المعلم تسميع الطالب وحضوره بلمسات قليلة، حتى دون إنترنت، ومن هذا السجل تأتي متابعة ولي الأمر ولوحة المدير.

> **الحالة:** قيد التطوير ولم يصدر إصدار مستقر بعد. لا تستعملها لبيانات طلاب حقيقية قبل أن تراجعها بنفسك.

## ما الذي تقدمه؟

- **للمعلم:** تسجيل التسميع في 3 لمسات على الأكثر، مع اقتراح النطاق التالي، والحضور، وخطة الحفظ. يعمل دون اتصال ثم يزامن.
- **لولي الأمر:** متابعة حضور أبنائه وتقدمهم وإشعاراتهم.
- **للمدير:** الطلاب والحلقات والاستيراد من Excel ولوحة مؤشرات وتصدير بيانات المدرسة.
- **لعدة مدارس:** بيانات كل مدرسة معزولة عن غيرها داخل قاعدة البيانات (Row-Level Security)، ولذلك اختبارات خاصة.
- **وحدات اختيارية، مطفأة افتراضيًا:** الاختبارات، والتقارير، وحضور الموظفين، والملاحظات، والمراسلة، وقائمة الانتظار، والنقل بين المدارس، وإحصائيات الجهة المشرفة.

ترقيم المصحف المدعوم حاليًا هو رواية قالون (602 صفحة). دعم حفص لم يُضف بعد.

## المكونات

| المسار | المحتوى |
| --- | --- |
| `apps/app` | تطبيق Flutter (أندرويد وiOS وويندوز وويب)، عربي أولًا |
| `apps/server` | الخادم: NestJS وPrisma وPostgreSQL وRedis |
| `packages/quran-data` | بيانات ترقيم المصحف، دون نص الآيات |
| `specs` | المواصفات والخطط والمهام |
| `docs` | المتطلبات وأدلة الاستعمال |

## التشغيل محليًا

تحتاج إلى Docker وNode.js 22 وpnpm 10، وإلى Flutter (قناة stable) لتشغيل التطبيق.

```bash
git clone https://github.com/ahmedhansari/quran-school.git
cd quran-school
docker compose -f infra/docker-compose.yml up -d

cd apps/server
cp .env.example .env
pnpm install
pnpm db:generate && pnpm db:deploy && pnpm db:rls
pnpm build && pnpm db:seed         # بيانات ترقيم المصحف
node scripts/contract-seed.mjs     # مدرسة وحساب للتجربة المحلية فقط، شغّله مرة واحدة
pnpm start:dev
```

يطبع الأمر `contract-seed` رقم الهاتف وكلمة المرور لحساب التجربة. **لا تشغّله على خادم حقيقي، فكلمة المرور منشورة هنا في الكود.** وتأكد أن الخادم يعمل من `http://localhost:3000/api/v1/health`.

وفي نافذة أخرى:

```bash
cd apps/app
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run -d windows             # أو جهاز أندرويد أو محاكي
```

من محاكي أندرويد أو هاتف، [حدّد عنوان الخادم](apps/app/README.md). ونسخة الويب لا تتصل بالخادم المحلي حاليًا لأن CORS غير مفعّل فيه.

اترك توقيت قاعدة البيانات على UTC كما هو في إعداد Docker، لأن بعض حسابات الوقت لا تعمل صحيحًا مع غيره حاليًا.

## الأدلة

- [دليل المعلم](docs/guide-teacher.md) و[دليل المدير](docs/guide-admin.md)
- [وثيقة المتطلبات](docs/requirements.md)
- [طريقة العمل بالمواصفات](docs/spec-kit.md)
- [النسخ الاحتياطي](docs/backup.md)

## المساهمة

نرحب بالمطورين والمصممين ومعلمي القرآن. ابدأ من [دليل المساهمة](CONTRIBUTING.md). وللثغرات الأمنية اتبع [سياسة الأمان](SECURITY.md) ولا تنشرها في Issue.

## الرخصة

الكود برخصة [MIT](LICENSE). بيانات ترقيم المصحف والخطوط لها وضع مختلف، موضح في [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
