# تطبيق الشريعة في حياتي — شيفرة Flutter

تطبيق واحد لأندرويد وiOS وويندوز والويب. التصميم والبيانات مطابقة لنسخة الويب التجريبية.

## التشغيل لأول مرة

1. ثبّت Flutter (الإصدار 3.27 أو أحدث): https://docs.flutter.dev/get-started/install
2. من داخل هذا المجلد، أنشئ ملفات المنصات (لن تُستبدل ملفات `lib` و`assets`):

   ```
   flutter create . --org org.waqf --project-name sharia_fi_hayatik --platforms=android,ios,windows,web
   flutter pub get
   ```

3. التشغيل والاختبار:

   ```
   flutter test
   flutter run -d windows      # أو chrome أو جهاز أندرويد
   ```

4. البناء للنشر:

   ```
   flutter build appbundle      # Google Play
   flutter build ipa            # App Store (على جهاز Mac)
   flutter build windows        # ويندوز
   flutter build web            # الموقع
   ```

## تغيير الاسم

الاسم في `lib/config.dart` فقط (`nameAr` و`nameEn`). معرّف الحزمة `org.waqf.shariafihayatik`
يُثبَّت قبل أول نشر ولا يتغير بعده.

## بنية المشروع

| المسار | المحتوى |
| --- | --- |
| `lib/config.dart` | الاسم والألوان |
| `lib/l10n.dart` | نصوص الواجهة بالعربية والإنجليزية |
| `lib/data/` | النماذج ومصدر البيانات (`Repository`) |
| `lib/logic/zakat.dart` | حساب الزكاة (طريقة الحساب قابلة للتغيير من المشرف العلمي) |
| `lib/util/arabic.dart` | توحيد النص العربي للبحث، مطابق لدالة `ar_normalize` في القاعدة |
| `lib/screens/` | الشاشات: الرئيسية، القرآن، السنة، التجارة والزكاة، البحث والمفضلة |
| `assets/data/` | بيانات تجريبية بصيغة JSON |
| `test/` | اختبارات الزكاة والتوحيد |

## ما بعد النموذج

- **نص المصحف:** يُستورد كاملاً من Tanzil (رخصة CC BY 3.0، بلا أي تعديل، مع ذكر المصدر ورابطه).
- **البيانات:** تُستبدل ملفات JSON بالخادم (`/api/v1`) مع نسخة SQLite محلية للعمل دون اتصال. الشاشات لا تتغير لأنها تقرأ من `Repository` فقط.
- **قاعدة البيانات:** `schema.sql` و`schema_vector.sql` في وثائق المشروع.

كل المحتوى العلمي في `assets/data` تجريبي، ولا يُنشر قبل مراجعة اللجنة العلمية.

فكرة الشيخ وحيد بالي · تصميم وبرمجة المبرمج جمال حجاج · وقفٌ لله تعالى وصدقة جارية · © جميع الحقوق محفوظة
