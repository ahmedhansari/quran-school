# التطبيق · App

تطبيق Flutter للمعلم والمدير وولي الأمر، عربي أولًا ويعمل دون اتصال. خطوات التشغيل في [README الرئيسي](../../README.md#التشغيل-محليًا).

يتصل التطبيق افتراضيًا بـ `http://localhost:3000/api/v1`. لتغيير العنوان، مثلًا عند التجربة من محاكي أندرويد:

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1
```

| الأمر | الغرض |
| --- | --- |
| `dart run build_runner build --delete-conflicting-outputs` | توليد كود قاعدة البيانات المحلية |
| `flutter analyze` / `flutter test` | الفحص والاختبارات |
