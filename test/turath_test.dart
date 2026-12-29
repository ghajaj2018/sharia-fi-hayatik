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
    expect(TurathSearch.parse(423, '{"detail":"x"}').error, TurathSearch.closed);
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
    expect(screen, contains('TurathSearch.notice'));
    expect(screen, contains('بحث إسلامي موثَّق'));
    // الضابط السادس: البطاقة لا تظهر إلا بعد فتح الخدمة
    expect(screen, contains('TurathSearch.isOpen()'));
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      expect(f.readAsStringSync().contains('qaf_sk_'), isFalse, reason: f.path);
    }
    // الخادم يقرأ المفتاح من ملف .env وحده
    expect(File('rag/api/app/turath.py').readAsStringSync(), contains("os.environ.get('QAF_API_KEY'"));
    expect(File('rag/docker-compose.yml').readAsStringSync(), contains(r'QAF_API_KEY: ${QAF_API_KEY:-}'));
  });

  test('ضوابط الشيخ وحيد لقاف: التنبيه بنصّه، والقسم المستقل تحت جواب البحث الذكي، والقائمة البيضاء والمرحلة المغلقة في الخادم', () {
    expect(TurathSearch.notice,
        'هذه نصوصٌ تراثيةٌ إضافيةٌ للاستئناس والمراجعة العلمية من مكتبة قاف، وليست فتوى صادرة عن التطبيق، ولا تُغني عن مراجعة درجة الأحاديث والقول الراجح عند أهل العلم');
    expect(TurathSearch.sectionTitle, 'من كتب التراث – مكتبة قاف');
    final smart = File('lib/screens/smart_search.dart').readAsStringSync();
    expect(smart, contains('TurathSection(q: _asked'));
    expect(smart, contains('limit: _limit'));
    expect(smart, contains('المزيد من النتائج'));
    final srv = File('rag/api/app/turath.py').readAsStringSync();
    // القائمة المنقحة من الشيخ وحيد (١٥ ديسمبر ١:٤٥ م): كتب بأعيانها من تسعة فنون
    for (final b in ['جامع البيان', 'أضواء البيان', 'أيسر التفاسير', 'مقدمة في أصول التفسير', 'العقيدة الواسطية', 'شرح العقيدة الطحاوية', 'كتاب التوحيد وإثبات صفات الرب', 'معارج القبول', 'صحيح البخاري', 'عمدة الأحكام', 'المنتقى', 'المغني', 'الشرح الممتع', 'الأصول من علم الأصول', 'زاد المعاد', 'الرحيق المختوم', 'سير أعلام النبلاء', 'الإصابة في تمييز الصحابة', 'البداية والنهاية', 'حقبة من التاريخ', 'موسوعة فقه القلوب', 'مدارج السالكين', 'حلية طالب العلم']) {
      expect(srv, contains(b), reason: b);
    }
    // ما ليس في القائمة المنقحة لا يدخل
    for (final b in ['مسند الإمام أحمد', 'مسند أحمد', 'فتح الباري', 'عون المعبود', 'تحفة الأحوذي بشرح', 'نيل الأوطار', 'بدائع الصنائع', 'المجموع شرح المهذب']) {
      expect(srv.contains("'$b"), isFalse, reason: b);
    }
    expect(srv, contains("TURATH_OPEN"));
    expect(srv, contains('def allowed('));
  });
}
