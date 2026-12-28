# الخادم · Server

واجهة API مبنية بـ NestJS وPrisma على PostgreSQL (مع Row-Level Security) وRedis. خطوات التشغيل في [README الرئيسي](../../README.md#التشغيل-محليًا).

| الأمر | الغرض |
| --- | --- |
| `pnpm start:dev` | تشغيل مع إعادة التحميل |
| `pnpm lint` / `pnpm build` | فحص الكود وبناؤه |
| `pnpm test` | كل الاختبارات |
| `pnpm test:isolation` | اختبارات عزل المدارس |
| `pnpm db:deploy` / `pnpm db:rls` | تطبيق الترحيلات وسياسات العزل |
| `pnpm db:seed` | بيانات ترقيم المصحف (بعد `pnpm build`) |
| `pnpm openapi` | توليد `openapi.json` (بعد `pnpm build`) |
