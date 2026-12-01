// الإعداد العام للتطبيق.
// تغيير الاسم من هنا فقط ينعكس على كل الشاشات.

class AppConfig {
  static const nameAr = 'تطبيق الشريعة في حياتك';
  static const nameEn = 'Sharia in Your Life';

  /// معرّف الحزمة في المتاجر. فريد ولا يتغير بعد أول نشر.
  static const packageId = 'org.waqf.shariafihayatik';

  static String name(bool ar) => ar ? nameAr : nameEn;

  /// رقم الإصدار الظاهر في صفحة «عن التطبيق» (يطابق version في pubspec.yaml).
  static const version = '0.4.0';
}

/// إعداد الخادم (Supabase). يُملأ عند إنشاء المشروع على supabase.com.
/// إن بقي فارغاً يعمل التطبيق بالبيانات المدمجة فقط، دون أي اتصال.
/// يمكن تمريرهما وقت البناء بدل كتابتهما هنا:
///   flutter build apk --dart-define=SUPABASE_URL=https://xxxx.supabase.co --dart-define=SUPABASE_ANON=eyJ...
class Server {
  static const url = String.fromEnvironment('SUPABASE_URL', defaultValue: 'https://ieklboewdmjdaimrjzrt.supabase.co');
  static const anonKey = String.fromEnvironment('SUPABASE_ANON', defaultValue: 'sb_publishable_QxXNujSVrX1GZYJHaHmMag_rag_yu85');
  static const schema = 'rushd';
  static bool get enabled => url != '' && anonKey != '';

  /// مكان صور صفحات مصحف المدينة الرسمية (page001.webp … page604.webp)
  /// بعد معالجتها بـ tools/mushaf_pages.py ورفعها (مثلاً على GitHub أو Supabase Storage).
  /// فارغاً: يعرض التطبيق صفحات المصحف نصاً كما هو الآن.
  static const mushafBase = String.fromEnvironment('MUSHAF_BASE', defaultValue: '');
}

/// نسختا التطبيق: الكاملة للهواتف الحديثة (كل شيء داخلها)، والخفيفة للهواتف القديمة
/// (صفحات المصحف والكتب الستة تُحمَّل مرة واحدة بعد التثبيت). تُبنى الخفيفة بـ --dart-define=LITE=true.
class Flavor {
  static const lite = bool.fromEnvironment('LITE');
  static const raw = 'https://raw.githubusercontent.com/ghajaj2018/sharia-fi-hayatik/main/';
  static String get nameAr => lite ? 'نسخة الهواتف القديمة (الخفيفة)' : 'نسخة الهواتف الحديثة (الكاملة)';
}

/// ألوان «تطبيق الشريعة في حياتك»: عاجي، أخضر القرآن، بني السنة، عنابي التجارة، ذهبي.
class Brand {
  static const green = 0xFF0E5A32;
  static const green2 = 0xFF1B6B3F;
  static const greenDeep = 0xFF08391F;
  static const brown = 0xFF7A4A1E;
  static const brownDeep = 0xFF4E2C0E;
  static const maroon = 0xFF6E1F2A;
  static const maroonDeep = 0xFF45111A;
  static const gold = 0xFFC9A04A;
  static const goldLight = 0xFFE2C072;
  static const goldText = 0xFF8A6420;
  static const paper = 0xFFF7F2E7;
  static const card = 0xFFFFFDF8;
  static const soft = 0xFFEEF5EF;
  static const softGold = 0xFFFFF6DC;
}
