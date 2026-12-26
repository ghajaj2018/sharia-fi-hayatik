// «سمّعني وصحّح لي» و«ابحث بصوتك» (خصائص تطبيق ترتيل، أمر المالك ٢٤ ديسمبر ٢٠٢٦: «نفذ كل الخصائص الموجود كلها في ترتيل»).
// يقارن ما سمعه الهاتف من القارئ بنص الآيات كلمةً كلمة، فيعرف الصحيح والخطأ والناقص والزائد.
// المقارنة بالحروف دون التشكيل، ورسم المصحف يُقرأ بصورتين (الألف الصغيرة محذوفة ومكتوبة ألفاً).
import 'dart:convert';
import 'dart:math';

/// حال الكلمة: لم تُقرأ بعد، صحيحة، خطأ، ناقصة.
enum WordState { pending, correct, wrong, missing }

/// توحيد الحروف للمقارنة: بلا تشكيل ولا تطويل، والهمزات والألفات واحدة، والتاء المربوطة هاء، والألف المقصورة ياء.
String reciteNorm(String s) {
  var t = s
      .replaceAll(RegExp('[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]'), '')
      .replaceAll(RegExp('[ٱأإآ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .replaceAll(RegExp('[ؤئ]'), 'ء');
  t = t.replaceAll(RegExp('[^ء-ي ]'), ' ');
  return t.replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// صورتا كلمة المصحف: الألف الصغيرة (ٰ) محذوفة، ومكتوبة ألفاً («ٱلْعَٰلَمِينَ» = «العلمين» و«العالمين»).
(String, String) mushafForms(String w) => (reciteNorm(w.replaceAll('\u0670', '')), reciteNorm(w.replaceAll('\u0670', 'ا')));

int _lev(String a, String b) {
  if (a == b) return 0;
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;
  var prev = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final cur = List<int>.filled(b.length + 1, 0);
    cur[0] = i;
    for (var j = 1; j <= b.length; j++) {
      cur[j] = min(min(cur[j - 1] + 1, prev[j] + 1), prev[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1));
    }
    prev = cur;
  }
  return prev[b.length];
}

/// هل الكلمة المسموعة هي كلمة المصحف؟ تطابق تام لإحدى الصورتين، أو قرب شديد (فرق حرف في الكلمة الطويلة).
bool wordMatches(String heard, (String, String) forms) {
  final h = reciteNorm(heard);
  if (h.isEmpty) return false;
  for (final f in [forms.$1, forms.$2]) {
    if (h == f) return true;
    // «و» و«ف» الملتصقة قد يفصلها التعرّف على الكلام أو يحذفها
    if (f.length > 2 && (f == 'و$h' || f == 'ف$h' || h == 'و$f' || h == 'ف$f')) return true;
    final n = max(h.length, f.length);
    if (n >= 4 && _lev(h, f) <= (n >= 7 ? 2 : 1)) return true;
  }
  return false;
}

class ReciteWord {
  final int surah, ayah;
  final String shown;
  final (String, String) forms;
  WordState state = WordState.pending;
  String? heard;
  ReciteWord(this.surah, this.ayah, this.shown) : forms = mushafForms(shown);
}

/// كلمات الآيات بالترتيب (تُحذف علامات الوقف المنفردة).
List<ReciteWord> reciteWords(List<(int, int, String)> ayat) => [
      for (final (s, a, t) in ayat)
        for (final w in t.split(RegExp(r'\s+')))
          if (reciteNorm(w).isNotEmpty) ReciteWord(s, a, w),
    ];

const _openers = {'اعوذ', 'بالله', 'من', 'الشيطان', 'الرجيم', 'بسم', 'الله', 'الرحمن', 'الرحمان', 'الرحيم'};

/// المصحِّح: يُعطى الكلام المسموع أولاً بأول، فيعلّم الكلمات.
class ReciteChecker {
  final List<ReciteWord> words;
  int pos = 0;
  final List<String> extras = [];
  int _used = 0; // كلمات الجملة الجارية التي عولجت
  ReciteChecker(this.words);

  bool get done => pos >= words.length;
  int get correct => words.where((w) => w.state == WordState.correct).length;
  List<ReciteWord> get mistakes => [for (final w in words) if (w.state == WordState.wrong || w.state == WordState.missing) w];

  /// بعد توقف الاستماع للتصحيح بالصوت يبدأ الاستماع من جديد بجملة جديدة
  void newSession() => _used = 0;

  /// [text] ما سُمع في الجملة الجارية؛ [fin] انتهت الجملة. في النتيجة الجزئية تُترك آخر كلمة لأنها قد تتغير.
  void hear(String text, bool fin) {
    final hs = reciteNorm(text).split(' ').where((x) => x.isNotEmpty).toList();
    final upto = fin ? hs.length : max(0, hs.length - 1);
    for (var i = _used; i < upto; i++) {
      _word(hs[i]);
    }
    if (upto > _used) _used = upto;
    if (fin) _used = 0;
  }

  void _word(String h) {
    if (done) {
      extras.add(h);
      return;
    }
    if (wordMatches(h, words[pos].forms)) {
      words[pos]
        ..state = WordState.correct
        ..heard = h;
      pos++;
      return;
    }
    // سقطت كلمة أو كلمتان أو ثلاث
    for (var k = 1; k <= 3 && pos + k < words.length; k++) {
      if (wordMatches(h, words[pos + k].forms)) {
        for (var j = pos; j < pos + k; j++) {
          words[j].state = WordState.missing;
        }
        words[pos + k]
          ..state = WordState.correct
          ..heard = h;
        pos += k + 1;
        return;
      }
    }
    // تكرار الكلمة السابقة، أو الاستعاذة والبسملة قبل البدء: لا تُعدّ خطأ
    if (pos > 0 && wordMatches(h, words[pos - 1].forms)) return;
    if (correct == 0 && _openers.contains(h)) return;
    // قرأ كلمة بدل كلمة
    words[pos]
      ..state = WordState.wrong
      ..heard = h;
    pos++;
  }
}

/// «ابحث بصوتك»: أقرب الآيات إلى ما قُرئ. [norm] نصوص الآيات موحَّدة بـ [quranSearchNorm].
List<int> voiceFind(List<String> norm, String heard, {int limit = 5}) {
  final q = reciteNorm(heard);
  final ws = q.split(' ').where((x) => x.length > 1).toList();
  if (ws.length < 2) return const [];
  final scored = <(int, double)>[];
  for (var i = 0; i < norm.length; i++) {
    final t = norm[i];
    if (t.contains(' $q ')) {
      scored.add((i, 100 + ws.length.toDouble()));
      continue;
    }
    var hit = 0;
    for (final w in ws) {
      if (t.contains(' $w ')) hit++;
    }
    if (hit >= max(2, (ws.length * .6).ceil())) scored.add((i, hit / ws.length * 10));
  }
  scored.sort((a, b) => b.$2.compareTo(a.$2));
  return [for (final x in scored.take(limit)) x.$1];
}

/// نص الآية للبحث بالصوت بصورتي الرسم.
String quranSearchNorm(String t) => ' ${reciteNorm(t.replaceAll('\u0670', ''))} ${reciteNorm(t.replaceAll('\u0670', 'ا'))} ';

/// «سجل أخطائي»: تُحفظ الأخطاء في الهاتف (السورة، الآية، الكلمة، النوع، المسموع، الوقت).
const mistakesPref = 'recite_mistakes';

String addMistakes(String? old, List<ReciteWord> ms, DateTime at) {
  final list = old == null ? <dynamic>[] : (jsonDecode(old) as List);
  for (final w in ms) {
    list.add({'s': w.surah, 'a': w.ayah, 'w': w.shown, 't': w.state == WordState.missing ? 'm' : 'w', 'h': w.heard ?? '', 'at': at.millisecondsSinceEpoch});
  }
  // يُكتفى بآخر ٥٠٠ خطأ
  final keep = list.length > 500 ? list.sublist(list.length - 500) : list;
  return jsonEncode(keep);
}
