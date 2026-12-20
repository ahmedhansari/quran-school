# Quickstart: تشغيل المشروع محلياً

## المتطلبات

- Docker و Docker Compose
- Node.js 22 LTS و pnpm
- Flutter stable (مع دعم Windows desktop إن كنت على ويندوز)

## الخطوات

```bash
# 1. الخدمات: postgres + redis + minio
docker compose -f infra/docker-compose.yml up -d

# 2. الخادم
cd apps/server
cp .env.example .env
pnpm install
pnpm prisma migrate dev
pnpm db:rls          # يطبّق سياسات RLS من prisma/rls/
pnpm build && pnpm db:seed   # بيانات المصحف (قالون)  [المدارس التجريبية لاحقاً]
pnpm start:dev       # http://localhost:3000/api/v1  (الصحة: /api/v1/health)  (/docs للـ OpenAPI غير موجود بعد)

# 3. التطبيق
cd ../app
flutter pub get
dart run build_runner build
flutter run -d windows   # أو android / chrome
```

## حسابات التجربة (من seed)

| الدور | الهاتف | المدرسة |
| --- | --- | --- |
| مشرف المنصة | +218900000001 | — |
| مدير | +218900000010 | مدرسة النور |
| معلم | +218900000011 | مدرسة النور |
| مدير | +218900000020 | مدرسة الهدى |

كلمة المرور لكل حسابات التجربة تُقرأ من `SEED_PASSWORD` في `.env`.

## التحقق

```bash
cd apps/server && pnpm test && pnpm test:isolation
cd apps/app && flutter test
```

كل اختبارات العزل يجب أن تنجح قبل أي دمج.
