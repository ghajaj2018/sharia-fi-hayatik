// البطاقات الدعوية (أمر المالك ٢٠ ديسمبر ٢٠٢٦): «اريد البطاقات الدعوية مثل هذا يذكر رقم الحديث ومن اي كتاب البخاري او مسلم».
// النص يُؤخذ حرفياً من الحديث في التطبيق (قول النبي ﷺ بين علامتي التنصيص)، ولا يُكتب شيء من عندنا.
import 'dart:convert';
import 'package:flutter/services.dart';
import '../data/six_books.dart';
import '../util/arabic.dart';
import 'smart_search.dart' show countWord, smartNorm;

/// أمر المالك (٢١ ديسمبر ٢٠٢٦ ١:٠٣ ص): «الآن توقف لا يتم تنزيل أي بطاقة دعوية بهذا الخط» —
/// البطاقات المصوّرة مغلقة حتى يصل الخط المعتمد (خط «الجزيرة» بإذن صاحبه)، ثم تُفتح بتغيير هذا السطر.
// ثم (٢١ ديسمبر ٦:٤٩ ص): «نزل البطاقات الدعوية كتجربه… اختار خط عربي واضح مقارب لخط الجزيرة» — خط «المراعي» العريض (رخصة OFL).
const cardsEnabled = true;

/// اسم خط البطاقات في pubspec: يُبدَّل ملفه وحده إذا وصل إذن خط «الجزيرة».
const cardFontFamily = 'CardFont';

/// خطوط البطاقة التي يختار منها المستخدم (أمر المالك ٢١ ديسمبر ٢٢:٠٠: «الخط الاساسي كما هو ونوع في الخطوط»).
/// الأول هو الخط الأساسي، وكلها برخصة OFL الحرة.
const cardFonts = <(String, String)>[
  (cardFontFamily, 'المراعي'),
  ('CardPlex', 'بلكس'),
  ('CardAmiri', 'الأميري'),
  ('CardRuqaa', 'الرقعة'),
  ('CardLalezar', 'لاله زار'),
  // خطوط عريضة إضافية (أمر المالك ٢٢ ديسمبر ٩:٣٧). خطوط «وورد» ملك لمايكروسوفت لا يجوز وضعها في التطبيق، فاختيرت بدائل حرة تشبهها
  ('CardCairo', 'كايرو'),
  ('CardKufi', 'الكوفي'),
  ('CardNaskh', 'النسخ'),
  ('CardTajawal', 'تجوال'),
  ('CardMessiri', 'المسيري'),
  ('CardChanga', 'شانغا'),
  ('CardSheherazade', 'شهرزاد'),
  ('CardRakkas', 'ركّاس'),
  ('CardMirza', 'ميرزا'),
];

/// البراويز الإسلامية التي يختار منها المستخدم (أمر المالك ٢١ ديسمبر ٢٢:٠٠: «كما نوعت الخط يجب ان تنوع في البراويز والمستخدم يختار»).
const cardFrames = <String>[
  'بلا برواز', 'الأخضر والذهبي', 'المحراب', 'شريط النجوم', 'العثماني الأزرق', 'الأقواس',
  // براويز صمّمها المالك (٢٢ ديسمبر ٦:٤٠ ص: «هذه البراويز انا صممتها… يمكنك ان تضعها في براويز البطاقات الدعوية»)
  'الورد', 'الأزرق والزهور', 'الزنبق', 'البنفسج', 'دوّار الشمس', 'الأقحوان',
  // براويز إسلامية أرسلها المالك (٢٢ ديسمبر ٣:٠٤ م)
  'الدائرة والقنديل', 'المسجد والقناديل', 'المصحف والمحراب', 'الرَّقّ والقلم',
];

/// صور براويز المالك بالترتيب، تبدأ من رقم [cardImageFrameStart] في [cardFrames].
const cardImageFrames = ['ward', 'azraq', 'zanbaq', 'banafsaj', 'shams', 'uqhuwan', 'hilal_dairi', 'masjid', 'quran', 'raqq'];

/// مسافة النص من حواف كل برواز مصوَّر (يسار، أعلى، يمين، أسفل) لبطاقة عرضها ٣٦٠، حتى لا يغطي النصُّ القناديلَ والمساجد.
const _imageInsets = <String, (double, double, double, double)>{
  'hilal_dairi': (72, 62, 82, 92),
  'masjid': (62, 62, 62, 76),
  'quran': (80, 82, 80, 110),
  'raqq': (92, 66, 70, 78),
};

/// مسافات النص داخل البرواز المصوَّر رقم [frame].
(double, double, double, double) cardImageInsets(int frame) =>
    _imageInsets[cardImageFrames[(frame - cardImageFrameStart).clamp(0, cardImageFrames.length - 1)]] ?? (48, 58, 48, 40);
const cardImageFrameStart = 6;

/// ترتيب عرض البراويز: براويز المالك أولاً، ثم «بلا برواز» والبراويز المرسومة (الأرقام المحفوظة لا تتغير).
/// أمر المالك (٢٢ ديسمبر ٣:٠٤ م): «ضع البراويز الجديدة في وجهة الصفحة… والثانية اجعلها في الاخير».
const cardFrameOrder = [6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 0, 1, 2, 3, 4, 5];

/// صورة البرواز إن كان من براويز المالك المصوّرة، وإلا null.
String? cardFrameAsset(int frame) =>
    frame >= cardImageFrameStart && frame < cardImageFrameStart + cardImageFrames.length ? 'assets/frames/${cardImageFrames[frame - cardImageFrameStart]}.jpg' : null;

/// البرواز الأول عند أول فتح (أمر المالك ٢١ ديسمبر ٢١:٣٥: «تعم برواز اسلامي البطاقات الدعوية»).
const cardDefaultFrame = 1;

/// مفاتيح حفظ اختيار المستخدم.
const cardFontPref = 'dawah_font', cardFramePref = 'dawah_frame';

/// مطلع البطاقة: للحديث «قال رسول الله ﷺ :»، وللآية «قال الله تعالى:».
const cardHadithHeader = 'قال رسول الله ﷺ :', cardAyahHeader = 'قال الله تعالى:';

/// نص الآية في البطاقة بين القوسين القرآنيين، كما هو في المصحف.
String ayahCardWords(String text) => '﴿${text.trim()}﴾';

/// ألوان البطاقة كما في بطاقات المالك.
const cardBlack = 0xFF000000, cardRed = 0xFFC00000, cardGreen = 0xFF11751A;

/// ألوان النص التي يختار منها المستخدم (أمر المالك ٢٢ ديسمبر ٩:٣٧: «وتلون الحديث او الاية»).
/// كل لون: (الاسم، لون الأصل، لون البداية، لون الخاتمة). الأول ألوان بطاقات المالك.
const cardPalettes = <(String, int, int, int)>[
  ('الأحمر والأخضر', cardBlack, cardRed, cardGreen),
  ('الأزرق والذهبي', 0xFF0D2A5C, 0xFFB8860B, 0xFF1565C0),
  ('البني والبرتقالي', 0xFF4E342E, 0xFFD35400, 0xFF2E7D32),
  ('البنفسجي والوردي', 0xFF311B92, 0xFFC2185B, 0xFF6A1B9A),
  ('الأخضر الداكن', 0xFF0B3D1E, 0xFF11751A, 0xFF0E5A32),
  ('الأسود', cardBlack, cardBlack, cardBlack),
];
const cardPalettePref = 'dawah_palette';

/// لون قطعة النص في اللون المختار.
int paletteColor(int c, int palette) {
  final p = cardPalettes[palette.clamp(0, cardPalettes.length - 1)];
  return c == cardRed ? p.$3 : c == cardGreen ? p.$4 : p.$2;
}

/// قطعة من نص البطاقة بلونها.
typedef CardPiece = ({String text, int color});

/// قول النبي ﷺ من نص الحديث: من أول علامة تنصيص إلى آخرها، وتصير العلامات «».
/// وإن لم توجد علامات تنصيص يُرجَع null (فلا يُكتب «قال رسول الله ﷺ» على ما ليس من قوله).
String? prophetWords(String text) {
  final t = text.replaceAll('\u200f', '').replaceAll('\u200e', '');
  final a = t.indexOf('"'), b = t.lastIndexOf('"');
  if (a < 0 || b <= a) return null;
  var s = t.substring(a, b + 1);
  var open = true;
  s = s.replaceAllMapped(RegExp('"'), (_) {
    final r = open ? '«' : '»';
    open = !open;
    return r;
  });
  s = s
      .replaceAll(RegExp(r'«\s+'), '«')
      .replaceAll(RegExp(r'\s+»'), '»')
      .replaceAll(RegExp(r'\s*\.\s*'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return s.length < 4 ? null : s;
}

/// قول النبي ﷺ من نص فيه «» (مثل متون موسوعة الشيخ): من أول « إلى آخر ».
String? matnWords(String text) {
  final a = text.indexOf('«'), b = text.lastIndexOf('»');
  if (a < 0 || b <= a) return null;
  return text.substring(a, b + 1).replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// قاعدة الألوان الثابتة: أول كلمة بالأسود، ثم الكلمات المهمة بعدها بالأحمر، والوسط بالأسود، وآخر الحديث بالأخضر.
List<CardPiece> colorize(String s) {
  final w = s.split(' ').where((x) => x.isNotEmpty).toList();
  if (w.length < 4) return [(text: s, color: cardBlack)];
  final n = w.length;
  final redFrom = 1, redTo = 1 + (n * .25).ceil().clamp(1, 4);
  final greenFrom = n - (n * .3).ceil().clamp(2, 6);
  int colorOf(int i) => i >= greenFrom ? cardGreen : (i >= redFrom && i < redTo ? cardRed : cardBlack);
  final out = <CardPiece>[];
  for (var i = 0; i < n; i++) {
    final c = colorOf(i);
    final word = i == n - 1 ? w[i] : '${w[i]} ';
    if (out.isNotEmpty && out.last.color == c) {
      out[out.length - 1] = (text: out.last.text + word, color: c);
    } else {
      out.add((text: word, color: c));
    }
  }
  return out;
}

/// ترقيم صحيح مسلم المعروف (محمد فؤاد عبد الباقي)، لأن ترقيم الملف متسلسل.
class MuslimNumbers {
  static Map<String, int>? _m;
  static Future<void> load() async {
    if (_m != null) return;
    try {
      final j = jsonDecode(await rootBundle.loadString('assets/data/muslim_abdulbaqi.json')) as Map<String, dynamic>;
      _m = {for (final e in j.entries) e.key: (e.value as num).toInt()};
    } catch (_) {
      _m = {};
    }
  }

  static String of(String internal) => '${_m?[internal] ?? internal}';
}

/// الرقم الذي يُكتب على البطاقة.
String displayNumber(String book, String number) => book == 'muslim' ? MuslimNumbers.of(number) : number;

String _skeleton(String s) => normalizeArabic(s).replaceAll(RegExp(r'[^\u0621-\u064A ]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();

final _sk = <String, List<((String, String, String, List<(String, String)>, String), String)>>{};

/// هل الحديث في الصحيح الآخر أيضاً؟ (أمر الشيخ وحيد: «وإن كان فيهما فاكتب رواه البخاري ومسلم»)
/// يُقارن قول النبي ﷺ بكلماته: ٨٥٪ منها على الأقل في حديث واحد من الكتاب الآخر، وست كلمات فأكثر.
Future<SixHadith?> twinInOtherSahih(SixHadith h) async {
  if (h.book != 'bukhari' && h.book != 'muslim') return null;
  final pw = prophetWords(h.matn);
  if (pw == null) return null;
  final words = _skeleton(pw).split(' ').where((x) => x.length > 1).toSet();
  if (words.length < 6) return null;
  final all = await LocalSixBooks.all();
  if (all == null) return null;
  final other = h.book == 'bukhari' ? 'muslim' : 'bukhari';
  // هياكل نصوص الكتاب الآخر تُحسب مرة واحدة ثم تُحفظ (أسرع في المرات التالية)
  final sks = _sk[other] ??= [for (final x in all) if (x.$1 == other) (x, ' ${_skeleton(x.$3)} ')];
  SixHadith? best;
  var bestScore = 0.0;
  for (final (x, sk) in sks) {
    var hit = 0;
    for (final w in words) {
      if (sk.contains(' $w ')) hit++;
    }
    final sc = hit / words.length;
    if (sc > bestScore) {
      bestScore = sc;
      best = SixHadith(x.$1, other == 'bukhari' ? 'صحيح البخاري' : 'صحيح مسلم', x.$2, x.$3, x.$4);
    }
  }
  return bestScore >= .85 ? best : null;
}

/// سطر المصدر في أسفل البطاقة.
String sourceLine(SixHadith h, SixHadith? twin) {
  String n(SixHadith x) => digits(displayNumber(x.book, x.number), true);
  if (twin != null) {
    final b = h.book == 'bukhari' ? h : twin, m = h.book == 'bukhari' ? twin : h;
    return 'رواه البخاري ${n(b)} ومسلم ${n(m)}';
  }
  final g = h.book == 'bukhari' || h.book == 'muslim' ? null : albaniGradeAr(h.grades);
  return '${h.bookAr} ${n(h)}${g == null ? '' : ' (قال الألباني: $g)'}';
}

/// حكم الألباني بالعربية من درجات الحديث، أو null إن لم يوجد.
String? albaniGradeAr(List<(String, String)> grades) {
  final a = grades.where((g) => g.$1.startsWith('Al-Albani')).map((g) => g.$2.toLowerCase()).join(' ');
  if (a.isEmpty) return null;
  if (a.contains('hasan sahih')) return 'حسن صحيح';
  if (a.contains('sahih')) return 'صحيح';
  if (a.contains('hasan')) return 'حسن';
  return null;
}

/// هل يصلح الحديث لبطاقة دعوية: الصحيحان، أو ما صححه أو حسّنه الألباني من بقية الكتب الستة.
bool cardHadithOk(SixHadith h) {
  if (h.book == 'bukhari' || h.book == 'muslim') return true;
  final a = h.grades.where((g) => g.$1.startsWith('Al-Albani')).map((g) => g.$2.toLowerCase()).join(' ');
  return (a.contains('sahih') || a.contains('hasan')) && !RegExp('daif|da.if|munkar|mawdu|shadh').hasMatch(a);
}

/// رقم السورة إن كان المكتوب اسم سورة («الفاتحة»، «سورة الإخلاص»، «سوره يس»)، وإلا null.
int? surahFromQuery(String q, List<String> names) {
  var t = smartNorm(q).trim();
  t = t.replaceFirst(RegExp(r'^سوره\s+'), '').trim();
  if (t.isEmpty) return null;
  String bare(String s) => s.startsWith('ال') && s.length > 3 ? s.substring(2) : s;
  for (var i = 0; i < names.length; i++) {
    final n = smartNorm(names[i]).trim();
    if (n == t || bare(n) == bare(t)) return i + 1;
  }
  return null;
}

/// السورة القصيرة كاملة في بطاقة واحدة، بأرقام آياتها؛ وإن طالت (أكثر من ٤٢٠ حرفاً) فلا.
String? wholeSurahWords(List<(int, String)> ayat) {
  if (ayat.isEmpty) return null;
  final s = ayat.map((x) => '${x.$2.trim()} (${digits(x.$1, true)})').join(' ');
  return s.length > 420 ? null : '﴿$s﴾';
}


/// بحث البطاقات في آيات المصحف (أمر المالك ٢١ ديسمبر: «البطاقات الدعوية في خانة البحث يجب تكون عامه عن الأحاديث او الآيات القرانية»).
/// [quran]: صفوف المصحف المدمج [سورة، آية، صفحة، جزء، نص]، و[norm]: نصوصها موحَّدة بـ[smartNorm].
/// تُقبل الآية إذا وُجدت فيها كل كلمات البحث كلماتٍ لا حروفاً (فلا تطابق «جار» كلمة «الجارية»).
List<(int, int, String)> searchAyatForCards(List<List<dynamic>> quran, List<String> norm, String query, {int limit = 30}) {
  final ws = [for (final w in smartNorm(query).split(' ')) if (w.length >= 2) w];
  if (ws.isEmpty) return const [];
  final out = <(int, int, String)>[];
  for (var i = 0; i < quran.length && out.length < limit; i++) {
    if (ws.every((w) => countWord(norm[i], w) > 0)) {
      out.add((quran[i][0] as int, quran[i][1] as int, '${quran[i][4]}'));
    }
  }
  return out;
}


/// نص الآية موحَّداً للبحث بصورتين: الألف الصغيرة (ٰ) محذوفة، ومكتوبة ألفاً،
/// حتى تُوجد «العالمين» في «ٱلْعَٰلَمِينَ» و«الرحمن» في «ٱلرَّحْمَٰنِ» (أمر المالك ٢٢ ديسمبر ٨:٤٤ م).
String quranCardNorm(String text) => ' ${smartNorm(text)} ${smartNorm(text.replaceAll('\u0670', 'ا'))} ';

/// هل الآية فيها كلمات البحث متتابعةً كما كُتبت؟ (تُقدَّم حينئذ الآيات على الأحاديث في «الكل»)
bool ayahHasPhrase(String norm, String query) {
  final q = smartNorm(query).trim();
  return q.isNotEmpty && norm.contains(' $q ');
}
