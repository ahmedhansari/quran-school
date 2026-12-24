# إصدار beta (T274)

الإصدار يُبنى من `.github/workflows/app-beta.yml` (تشغيل يدوي من تبويب Actions). ما يلزم قبل أول تشغيل، وكله بيد صاحب المشروع لأنه حسابات ومفاتيح:

## أندرويد (Google Play، مسار الاختبار الداخلي)
1. حساب Google Play Console مدفوع الرسوم، وإنشاء التطبيق بمعرّف `ly.quranschool.quran_school_app`.
2. مفتاح توقيع الرفع: `keytool -genkey -v -keystore release.jks -alias upload -keyalg RSA -keysize 2048 -validity 10000`. احتفظ بنسخة خارج المستودع، فضياعه يمنع التحديث.
3. أسرار المستودع: `ANDROID_KEYSTORE_BASE64` (`base64 -w0 release.jks`)، `ANDROID_KEYSTORE_PASSWORD`، `ANDROID_KEY_ALIAS`، `ANDROID_KEY_PASSWORD`.
4. حساب خدمة من Play Console ← API access، وسرّ `PLAY_SERVICE_ACCOUNT_JSON` بمحتوى ملف JSON.
5. أول رفع يكون يدوياً من لوحة Play Console (شرط من Google)، وبعدها يعمل الرفع الآلي. أضف مختبري الاختبار الداخلي بعناوينهم.
6. اختياري للإشعارات: سرّ `GOOGLE_SERVICES_JSON` (ملف Firebase).
7. متغيّر المستودع `API_BASE_URL` بعنوان خادم beta.

رقم الإصدار من `version:` في `apps/app/pubspec.yaml`؛ ارفع رقم البناء (بعد `+`) قبل كل رفع.

## ويندوز
يبني الـworkflow مجلد Release مضغوطاً (تجريبي بلا توقيع). حزمة MSIX الموقّعة والتحديث التلقائي هما T102 وتحتاجان شهادة توقيع ومعرّف ناشر.

## قبل فتح الاختبار للمعلمين
- شغّل `integration_test` على جهاز أندرويد فعلي وعلى ويندوز (T230).
- تحقق أن مهمة المزامنة في الخلفية تعمل على جهاز فعلي (T215، الجزء المتبقي).
