import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/logic/turath.dart';

/// الإصدار ٤٤ — «بحث في كتب التراث» عبر مكتبة «قاف» (أمر الشيخ وحيد ١٤ ديسمبر ٢٠٢٦).
void main() {
  const body = '{"results":[{"id":"a1","text":"الصبر عند الصدمة الأولى","title":"باب الصبر",'
      '"book":"كتاب تجريبي","author":"مؤلف تجريبي","pages":[{"vol":2,"page":145},{"vol":2,"page":146}],'
      '"url":"https://qaf.ai/p/a1","turathUrl":"https://example.org/b"},{"id":"a2","text":"  "}],"source":"qaf.ai"}';

  test('قراءة نتائج قاف: النص والكتاب والمؤلف والجزء والصفحة', () {
    final r = TurathSearch.parse(200, body);
    expect(r.error, isNull);
    expect(r.hits.length, 1); // النص الفارغ لا يُعرض
    final h = r.hits.first;
    expect(h.text, 'الصبر عند الصدمة الأولى');
    expect(h.book, 'كتاب تجريبي');
    expect(h.author, 'مؤلف تجريبي');
    expect(h.place, 'ج ٢ ص ١٤٥–١٤٦');
    expect(h.source, 'كتاب تجريبي — مؤلف تجريبي — ج ٢ ص ١٤٥–١٤٦');
    expect(h.link, 'https://qaf.ai/p/a1');
  });

  test('عنوان قاف اللاتيني لا يُعرض، والعربي يُعرض', () {
    expect(TurathHit.fromJson({'text': 'نص', 'title': 'Fatawa wa Istisharat — Various Authors, vol. 13, p. 204'}).title, '');
    expect(TurathHit.fromJson({'text': 'نص', 'title': 'باب الصبر'}).title, 'باب الصبر');
  });

  test('الصفحة الواحدة، وبلا جزء، والرابط غير الآمن لا يُفتح', () {
    final h = TurathHit.fromJson({'id': 'x', 'text': 'نص', 'pages': [{'vol': 0, 'page': 7}], 'url': 'http://x', 'turathUrl': ''});
    expect(h.place, 'ص ٧');
    expect(h.link, isNull);
    expect(TurathHit.fromJson({'text': 'نص'}).place, '');
  });

  test('رسائل الخطأ: رسالة الخادم تظهر، وإلا رسالة واضحة، ولا يتوقف التطبيق', () {
    expect(TurathSearch.parse(503, '{"detail":"مفتاح مكتبة قاف لم يوضع على الخادم بعد"}').error, 'مفتاح مكتبة قاف لم يوضع على الخادم بعد');
    expect(TurathSearch.parse(502, 'ليس JSON').error, TurathSearch.offline);
    expect(TurathSearch.parse(404, '{"detail":"Not Found"}').error, TurathSearch.needsUpdate);
    expect(TurathSearch.parse(500, '{"detail":"Internal Server Error"}').error, TurathSearch.offline);
    expect(TurathSearch.parse(200, 'خطأ').error, TurathSearch.offline);
    expect(TurathSearch.parse(200, '{"results":[]}').hits, isEmpty);
  });

  test('الإدخال القصير يُرفض برسالة دون اتصال', () async {
    final r = await TurathSearch.search(' ');
    expect(r.hits, isEmpty);
    expect(r.error, contains('اكتب'));
  });

  test('الأيقونة والبطاقة في الرئيسية والقائمة العامة، والمفتاح ليس في التطبيق', () {
    expect(File('assets/art/isl_turath.png').existsSync(), isTrue);
    expect(File('lib/screens/home.dart').readAsStringSync(), contains('const TurathCard()'));
    expect(File('lib/screens/general_menu.dart').readAsStringSync(), contains("'بحث في كتب التراث', const [], open:"));
    final screen = File('lib/screens/turath_search.dart').readAsStringSync();
    expect(screen, contains('وليست جواباً ولا فتوى'));
    expect(screen, contains('بحث إسلامي موثَّق'));
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      expect(f.readAsStringSync().contains('qaf_sk_'), isFalse, reason: f.path);
    }
    // الخادم يقرأ المفتاح من ملف .env وحده
    expect(File('rag/api/app/main.py').readAsStringSync(), contains("os.environ.get('QAF_API_KEY'"));
    expect(File('rag/docker-compose.yml').readAsStringSync(), contains(r'QAF_API_KEY: ${QAF_API_KEY:-}'));
  });
}
