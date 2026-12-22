import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../util/arabic.dart';
import '../data/six_books.dart';

/// «البحث الذكي» (أمر الشيخ وحيد، المرحلة الثانية): يكتب المستخدم مشكلته بلغته،
/// فيُفهم موضوعها من خريطة مواضيع (assets/smart/topics.json)، ثم يُبحث بمصطلحاتها
/// في نص الآيات و«التفسير الإيماني العملي» كله (assets/smart/ayat.json) على الجهاز دون إنترنت.
/// لا يُعرض إلا نص موجود في مكتبة التطبيق بمصدره: آية برقمها، وحديث بتخريجه ودرجته.

class SmartHadith {
  final String book, bookAr, n, text, grade;
  const SmartHadith(this.book, this.bookAr, this.n, this.text, this.grade);
  factory SmartHadith.fromJson(Map<String, dynamic> j) => SmartHadith('${j['book']}', '${j['bookAr']}', '${j['n']}', '${j['text']}', '${j['grade']}');
}

class SmartTopic {
  final String id, title;
  final List<String> triggers, terms, lessons;
  final List<(int, int)> ayat;
  final List<SmartHadith> hadith;
  final List<int> adab;
  const SmartTopic(this.id, this.title, this.triggers, this.terms, this.ayat, this.hadith, this.adab, this.lessons);
  factory SmartTopic.fromJson(Map<String, dynamic> j) => SmartTopic(
        '${j['id']}',
        '${j['title']}',
        [for (final x in j['triggers'] as List) '$x'],
        [for (final x in j['terms'] as List) '$x'],
        [for (final x in j['ayat'] as List) ((x as List)[0] as int, x[1] as int)],
        [for (final x in j['hadith'] as List) SmartHadith.fromJson(x as Map<String, dynamic>)],
        [for (final x in j['adab'] as List) x as int],
        [for (final x in j['lessons'] as List) '$x'],
      );
}

/// نتيجة البحث: المواضيع المفهومة، والمقاطع (سورة، من آية، إلى آية) مرتّبة، والمصطلحات المستعملة.
class SmartResult {
  final List<SmartTopic> topics;
  final List<(int, int, int)> units;
  final List<String> words;
  /// أحاديث أخرى من الكتب الستة الأقرب إلى السؤال (الصحيحان، وما صحّحه أو حسّنه الألباني فقط).
  final List<SmartHadith> hadith;
  const SmartResult(this.topics, this.units, this.words, [this.hadith = const []]);
  bool get isEmpty => topics.isEmpty && units.isEmpty && hadith.isEmpty;
}

/// يُقبل الحديث إن كان في الصحيحين، أو صحّحه الألباني أو حسّنه (كقاعدة خريطة المواضيع نفسها).
bool smartGradeOk(String book, List<(String, String)> grades) {
  if (book == 'bukhari' || book == 'muslim') return true;
  final a = grades.where((g) => g.$1.startsWith('Al-Albani')).map((g) => g.$2.toLowerCase()).join(' ');
  return (a.contains('sahih') || a.contains('hasan')) && !RegExp('daif|da.if|munkar|mawdu|shadh').hasMatch(a);
}

/// الدرجة بالعربية كما في خريطة المواضيع.
String smartGradeAr(String book, List<(String, String)> grades) {
  if (book == 'bukhari' || book == 'muslim') return 'صحيح (متفق على صحة ما في الصحيحين)';
  final al = grades.where((g) => g.$1.startsWith('Al-Albani')).map((g) => g.$2).toList();
  final a = al.isEmpty ? '' : al.first;
  final ar = a
      .replaceAll('Hasan Sahih', 'حسن صحيح')
      .replaceAll('Sahih', 'صحيح')
      .replaceAll('Hasan', 'حسن')
      .replaceAll('Lighairihi', 'لغيره')
      .replaceAll('Isnaad', 'الإسناد');
  return ar.contains('صحيح') ? '$ar (صحّحه الألباني)' : '$ar (حسّنه الألباني)';
}

/// كلمات تصف نوع السؤال لا موضوعه («حكم»، «فضل»، «شروط»…)، فلا يُبحث بها في متون الأحاديث.
/// مجالات البحث الذكي (اقتراح الشيخ وحيد ٢٢ ديسمبر ٢٠٢٦): «تظهر له ثلاثة حقول… القرآن وتفسيره، الحديث وشرحه، الأخلاق والآداب».
const smartScopes = ['الكل', 'القرآن وتفسيره', 'الحديث وشرحه', 'الأخلاق والآداب'];

const _meta = {
  'حكم', 'احكام', 'فضل', 'اداب', 'ادب', 'شروط', 'شرط', 'كيفيه', 'صفه', 'سبب', 'اسباب', 'علامات', 'علامه', 'الفرق', 'فرق', 'كم', 'متي', 'اين',
  'معني', 'جاءز', 'يجوز', 'حلال', 'حرام', 'قبل', 'بعد', 'عمل', 'افضل', 'وقت', 'اوقات', 'دخول',
};

/// كلمات السؤال للبحث في التفسير: كلمات السؤال نفسها دون كلمات نوع السؤال («حكم»، «فضل»…)،
/// حتى لا يأتي سؤال «ما حكم الوشم؟» بآية فيها «أحكم الحاكمين».
List<String> ayahWords(String query) => [for (final w in queryWords(query)) if (!_meta.contains(w)) w];

/// كلمات السؤال للبحث في الأحاديث: تُحذف السوابق («ال» وحروف العطف والجر) فقط دون اللواحق،
/// حتى لا تقصر الكلمة فتطابق غيرها (مثل «السواك» ← «سواك» لا «سوا»).
List<String> hadithWords(String query) {
  final out = <String>[];
  for (final w in smartNorm(query).split(' ')) {
    if (w.isEmpty || _stop.contains(w) || _meta.contains(w)) continue;
    var c = w;
    var done = false;
    for (final p in const ['وبال', 'فبال', 'وال', 'فال', 'بال', 'كال', 'لل', 'ال']) {
      if (c.startsWith(p) && c.length - p.length >= 3) {
        c = c.substring(p.length);
        done = true;
        break;
      }
    }
    if (!done && c.length > 4 && 'وفب'.contains(c[0])) c = c.substring(1);
    if (c.length >= 3 && !_stop.contains(c) && !_meta.contains(c) && !out.contains(c)) out.add(c);
  }
  return out;
}

const _okPrefix = {'', 'ال', 'و', 'ف', 'ب', 'ل', 'ك', 'وال', 'فال', 'بال', 'لل', 'كال', 'وب', 'ول', 'فب', 'فل', 'وك'};

/// ما يُقبل بعد الكلمة: الضمائر وعلامات الجمع والتثنية.
const _wordTail = {'', 'ه', 'ها', 'هم', 'هما', 'هن', 'ك', 'كم', 'كما', 'ي', 'ني', 'نا', 'ان', 'ين', 'ون', 'ات', 'وا', 'ا', 'ت'};

/// عدد مرات وقوع الكلمة في أول كلمة من النص (بعد سابقة مقبولة) وبعدها حرفان على الأكثر
/// (للضمائر والجمع)، فلا تطابق «وشم» كلمة «وشمال». والعبارة ذات الكلمات تُعدّ كما هي.
int countWord(String s, String t) {
  if (t.contains(' ')) return _count(s, t);
  var n = 0, i = s.indexOf(t);
  while (i >= 0) {
    final j = s.lastIndexOf(' ', i) + 1;
    var e = s.indexOf(' ', i + t.length);
    if (e < 0) e = s.length;
    // أمر الشيخ وحيد (فلترة الصلة): العبرة بالكلمة لا بالحروف — بعدها ضمير أو علامة جمع فقط،
    // فلا تطابق «جار» كلمة «الجارية» ولا اسم «الجارود»
    if (_okPrefix.contains(s.substring(j, i)) && _wordTail.contains(s.substring(i + t.length, e))) n++;
    i = s.indexOf(t, i + t.length);
  }
  return n;
}

/// ترتيب الأحاديث (طريقة BM25): الكلمة النادرة أثقل وزناً، والمتن القصير الواضح مقدَّم على الطويل،
/// ويُرجَّح ما في الصحيحين قليلاً. [texts] متون موحَّدة، و[sahih] هل الحديث في الصحيحين. يُستدعى في خيط منفصل.
List<int> rankHadithTexts(List<String> texts, List<bool> sahih, Map<String, double> terms, {int limit = 6}) {
  if (terms.isEmpty || texts.isEmpty) return const [];
  final n = texts.length;
  var total = 0;
  for (final s in texts) {
    total += s.length;
  }
  final avg = total / n;
  final df = <String, int>{};
  final hits = <int, Map<String, int>>{};
  for (var i = 0; i < n; i++) {
    final s = texts[i];
    for (final t in terms.keys) {
      final c = countWord(s, t);
      if (c > 0) {
        (hits[i] ??= {})[t] = c;
        df[t] = (df[t] ?? 0) + 1;
      }
    }
  }
  final scored = <(double, int)>[];
  hits.forEach((i, m) {
    final len = texts[i].length;
    var s = 0.0;
    m.forEach((t, c) => s += terms[t]! * log((n + 1) / (df[t]! + 0.5)) * (c * 2.2 / (c + 1.2 * (0.25 + 0.75 * len / avg))));
    if (sahih[i]) s *= 1.15;
    scored.add((s, i));
  });
  scored.sort((a, b) => b.$1.compareTo(a.$1));
  return [for (final x in scored.take(limit)) x.$2];
}

List<int> _rankHadithIsolate((List<String>, List<bool>, Map<String, double>, int) a) => rankHadithTexts(a.$1, a.$2, a.$3, limit: a.$4);

/// توحيد للبحث الذكي: [normalizeArabic] ثم حذف ما ليس حرفاً عربياً.
String smartNorm(String s) => normalizeArabic(s).replaceAll(RegExp('[^ء-ي ]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();

const _stop = {
  'في', 'من', 'علي', 'الي', 'عن', 'ان', 'او', 'ما', 'لا', 'هو', 'هي', 'هذا', 'هذه', 'ذلك', 'التي', 'الذي', 'الذين', 'كان', 'يكون', 'قد', 'ثم', 'كل',
  'بعض', 'عند', 'مع', 'اذا', 'لم', 'لن', 'لقد', 'اني', 'انا', 'انت', 'نحن', 'هل', 'كيف', 'ماذا', 'لماذا', 'اريد', 'اشعر', 'شيء', 'جدا', 'اكثر',
  'ايضا', 'بل', 'حتي', 'لكن', 'لان', 'كي', 'وانا', 'ولا', 'فما', 'عندي', 'عندنا', 'لي', 'لدي', 'كثيرا', 'دايما', 'داءما', 'احيانا', 'ابغي', 'اعرف',
  // كلمات عامة تصف نوع السؤال لا موضوعه (فضل الشيء، حكمه، آدابه…)
  'فضل', 'حكم', 'معني', 'اداب', 'احكام', 'ثواب', 'حقوق', 'حق', 'فواءد', 'اهميه', 'كيفيه', 'شروط', 'عقوبه',
  'طريقه', 'صحيحه', 'علاج', 'حل', 'مشكله', 'استطيع', 'يا', 'رب', 'الله', 'افعل', 'اعمل', 'يجب', 'ينبغي', 'نفسي', 'شديد', 'كثير', 'كثيره',
};

/// جذع تقريبي للكلمة: حذف «ال» وحروف العطف والجر في أولها، والضمائر في آخرها.
/// لا تُحذف الهاء في آخرها لأنها قد تكون تاء مربوطة بعد التوحيد.
String smartCore(String w) {
  var done = false;
  for (final p in const ['وبال', 'فبال', 'وال', 'فال', 'بال', 'كال', 'لل', 'ال']) {
    if (w.startsWith(p) && w.length - p.length >= 3) {
      w = w.substring(p.length);
      done = true;
      break;
    }
  }
  if (!done && w.length > 4 && 'وفب'.contains(w[0])) w = w.substring(1);
  for (final s in const ['كما', 'هما', 'هم', 'ها', 'كم', 'نا', 'ني', 'ي', 'ك']) {
    if (w.endsWith(s) && w.length - s.length >= 3) {
      w = w.substring(0, w.length - s.length);
      break;
    }
  }
  return w;
}

/// المواضيع التي يدل عليها السؤال.
List<SmartTopic> detectTopics(String query, List<SmartTopic> all) {
  final q = smartNorm(query);
  final ws = q.split(' ').where((w) => w.isNotEmpty).toList();
  final cores = [for (final w in ws) smartCore(w)];
  final out = <SmartTopic>[];
  for (final t in all) {
    var hit = false;
    for (final tr in t.triggers) {
      if (tr.contains(' ')) {
        if (' $q '.contains(' $tr ')) hit = true;
      } else {
        final ct = smartCore(tr);
        for (var i = 0; i < ws.length && !hit; i++) {
          if (ws[i] == tr || cores[i] == tr || cores[i] == ct || (tr.length >= 4 && cores[i].startsWith(tr))) hit = true;
        }
      }
      if (hit) break;
    }
    if (hit) out.add(t);
  }
  return out;
}

/// كلمات السؤال المفيدة للبحث (بعد حذف الكلمات العامة).
List<String> queryWords(String query) {
  final out = <String>[];
  for (final w in smartNorm(query).split(' ')) {
    if (w.isEmpty || _stop.contains(w)) continue;
    final c = smartCore(w);
    if (c.length >= 3 && !_stop.contains(c) && !out.contains(c)) out.add(c);
  }
  return out;
}

/// لواحق الكلمة العربية المقبولة بعد المصطلح في التفسير (ضمائر وجمع وتأنيث).
const _okSuffix = {'', 'ه', 'ها', 'هم', 'هما', 'هن', 'ك', 'كم', 'كما', 'ي', 'ني', 'نا', 'ة', 'ت', 'تم', 'تن', 'ا', 'ان', 'ين', 'ون', 'وا', 'ات', 'اء', 'وه', 'وها', 'وهم', 'ته', 'تها', 'تهم', 'نه', 'نها', 'نهم', 'ن', 'و', 'ى'};
// (حُذفت «ية/يه/يها»: تغيّر المعنى غالباً، مثل «الجار» و«الجارية» — أمر الشيخ وحيد ٢٠ ديسمبر)

/// عدّ المصطلح في نص التفسير كلمةً لا جزءاً من كلمة أخرى: يُقبل قبله حرف زائد أو أكثر
/// (أل، والواو والفاء والباء، وحروف المضارعة)، ولا يُقبل بعده إلا لاحقة معروفة.
/// فلا تطابق «وشم» كلمة «وشمال»، وتطابق «حزن» كلمة «يحزنون».
int looseWord(String s, String t) {
  if (t.contains(' ')) return _count(s, t);
  var n = 0, i = s.indexOf(t);
  while (i >= 0) {
    final j = s.lastIndexOf(' ', i) + 1;
    var e = s.indexOf(' ', i + t.length);
    if (e < 0) e = s.length;
    final pre = s.substring(j, i);
    final ok = pre.length <= 4 && pre.split('').every('وفبلكيتنأاس'.contains);
    if (ok && _okSuffix.contains(s.substring(i + t.length, e))) n++;
    i = s.indexOf(t, i + t.length);
  }
  return n;
}

int _count(String text, String term) {
  var n = 0, i = 0;
  while (true) {
    i = text.indexOf(term, i);
    if (i < 0) return n;
    n++;
    i += term.length;
  }
}

/// ترتيب المقاطع: لكل مصطلح وزنٌ بقدر ندرته في التفسير كله، ويزيد بتكراره في المقطع.
/// [docs]: (سورة، من، إلى، النص الموحّد). يُستدعى في خيط منفصل حتى لا تتجمّد الواجهة.
List<(int, int, int)> rankUnits(List<(int, int, int, String)> docs, Map<String, double> terms, {int limit = 12}) {
  if (terms.isEmpty) return const [];
  final n = docs.length;
  final df = <String, int>{};
  final counts = List.generate(docs.length, (_) => <String, int>{});
  for (var i = 0; i < docs.length; i++) {
    for (final t in terms.keys) {
      final c = looseWord(docs[i].$4, t);
      if (c > 0) {
        counts[i][t] = c;
        df[t] = (df[t] ?? 0) + 1;
      }
    }
  }
  final scored = <(double, int)>[];
  for (var i = 0; i < docs.length; i++) {
    var s = 0.0;
    counts[i].forEach((t, c) => s += terms[t]! * log((n + 1) / (df[t]! + 0.5)) * (1 + log(c)));
    if (s > 0) scored.add((s, i));
  }
  scored.sort((a, b) => b.$1.compareTo(a.$1));
  return [for (final x in scored.take(limit)) (docs[x.$2].$1, docs[x.$2].$2, docs[x.$2].$3)];
}

List<(int, int, int)> _rankIsolate((List<(int, int, int, String)>, Map<String, double>) a) => rankUnits(a.$1, a.$2);

/// كلمات الموضوع المفهوم التي لا بد أن يُذكر أحدها في النص المعروض (فلترة الصلة، أمر الشيخ وحيد ٢١ ديسمبر).
Set<String> topicGate(List<SmartTopic> tops) =>
    {for (final t in tops) for (final x in t.terms) if (!x.contains(' ')) smartCore(smartNorm(x))}..removeWhere((x) => x.length < 3);

/// هل النص عن الموضوع؟ يُشترط ذكر كلمة الموضوع نفسها كلمةً، فلا تُقبل «الجارية» ولا «الجارود» لموضوع الجار.
bool aboutTopicText(String text, Set<String> gate, {bool ayah = false}) =>
    gate.isEmpty || gate.any((g) => (ayah ? looseWord(text, g) : countWord(text, g)) > 0);

class SmartSearch {
  static List<SmartTopic>? _topics;
  static List<(int, int, int, String)>? _docs;

  static Future<List<SmartTopic>> topics() async => _topics ??= [
        for (final t in (jsonDecode(await rootBundle.loadString('assets/smart/topics.json')) as Map<String, dynamic>)['topics'] as List)
          SmartTopic.fromJson(t as Map<String, dynamic>)
      ];

  static Future<List<(int, int, int, String)>> _load() async {
    if (_docs != null) return _docs!;
    try {
      final raw = await rootBundle.loadString('assets/smart/ayat.json');
      _docs = await compute(_parse, raw);
    } catch (_) {
      _docs = const [];
    }
    return _docs!;
  }

  static List<(int, int, int, String)> _parse(String raw) => [
        for (final r in jsonDecode(raw) as List) ((r as List)[0] as int, r[1] as int, r[2] as int, ' ${r[3]} ')
      ];

  /// يبحث: الآيات الأصلية للموضوع أولاً، ثم أقرب المقاطع بالمصطلحات.
  static Future<SmartResult> search(String query, {int maxUnits = 6, int maxHadith = 5}) async {
    final all = await topics();
    final tops = detectTopics(query, all);
    final words = ayahWords(query);
    final terms = <String, double>{for (final w in words) w: 1.0};
    for (final t in tops) {
      for (final x in t.terms) {
        terms.putIfAbsent(x, () => 0.8);
      }
    }
    final docs = await _load();
    final ranked = docs.isEmpty ? const <(int, int, int)>[] : await compute(_rankIsolate, (docs, terms));
    // الآيات الأصلية للموضوع (من خريطة المواضيع) ثم الأعلى ترتيباً، بلا تكرار للمقطع نفسه
    (int, int, int)? unitOf(int s, int a) {
      for (final d in docs) {
        if (d.$1 == s && a >= d.$2 && a <= d.$3) return (d.$1, d.$2, d.$3);
      }
      return docs.isEmpty ? (s, a, a) : null;
    }

    final units = <(int, int, int)>[];
    for (final t in tops) {
      for (final (s, a) in t.ayat.take(4)) {
        final u = unitOf(s, a);
        if (u != null && !units.contains(u)) units.add(u);
      }
    }
    // إذا فُهم الموضوع: لا يُعرض مقطع إلا إن ذُكر فيه الموضوع نفسه كلمةً (فلترة الصلة، أمر الشيخ وحيد)
    final gate = topicGate(tops);
    bool aboutTopic(String text, bool ayah) => aboutTopicText(text, gate, ayah: ayah);
    String? docText(int s, int a) {
      for (final d in docs) {
        if (d.$1 == s && d.$2 == a) return d.$4;
      }
      return null;
    }

    for (final u in ranked) {
      if (units.length >= maxUnits + (tops.isEmpty ? 0 : 2)) break;
      if (units.contains(u)) continue;
      if (!aboutTopic(docText(u.$1, u.$2) ?? '', true)) continue;
      units.add(u);
    }
    // أحاديث الكتب الستة الأقرب إلى السؤال (طلب المالك ١٤ ديسمبر): تعمل مع كل سؤال، ولو لم يُفهم له موضوع
    final had = <SmartHadith>[];
    try {
      final docs = await _hadithDocs();
      if (docs != null) {
        final skip = {for (final t in tops) for (final h in t.hadith) '${h.book}:${h.n}'};
        final hterms = <String, double>{for (final w in hadithWords(query)) w: 1.0};
        for (final tp in tops) {
          for (final x in tp.terms) {
            hterms.putIfAbsent(x, () => 0.8);
          }
        }
        final idx = await compute(_rankHadithIsolate, (docs.$1, docs.$2, hterms, maxHadith * 4 + skip.length));
        for (final i in idx) {
          final x = docs.$3[i];
          if (skip.contains('${x.$1}:${x.$2}')) continue;
          if (!aboutTopic(docs.$1[i], false)) continue;
          had.add(SmartHadith(x.$1, bookArOf(x.$1), x.$2, x.$3, smartGradeAr(x.$1, x.$4)));
          if (had.length >= maxHadith) break;
        }
      }
    } catch (_) {}
    return SmartResult(tops, units, words, had);
  }

  static (List<String>, List<bool>, List<(String, String, String, List<(String, String)>)>)? _had;

  /// متون الكتب الستة المقبولة (الصحيحان وما صحّحه أو حسّنه الألباني)، موحَّدة للبحث. تُحمَّل مرة واحدة.
  static Future<(List<String>, List<bool>, List<(String, String, String, List<(String, String)>)>)?> _hadithDocs() async {
    if (_had != null) return _had;
    final all = await LocalSixBooks.all();
    if (all == null) return null;
    final texts = <String>[], sahih = <bool>[], meta = <(String, String, String, List<(String, String)>)>[];
    for (final x in all) {
      if (!smartGradeOk(x.$1, x.$4)) continue;
      texts.add(' ${smartNorm(x.$5)} ');
      sahih.add(x.$1 == 'bukhari' || x.$1 == 'muslim');
      meta.add((x.$1, x.$2, x.$3, x.$4));
    }
    return _had = (texts, sahih, meta);
  }
}

/// اسم الكتاب بالعربية.
String bookArOf(String b) => const {
      'bukhari': 'صحيح البخاري',
      'muslim': 'صحيح مسلم',
      'abudawud': 'سنن أبي داود',
      'tirmidhi': 'جامع الترمذي',
      'nasai': 'سنن النسائي',
      'ibnmajah': 'سنن ابن ماجه',
    }[b] ??
    b;
