import 'dart:async';
import 'package:flutter/foundation.dart' show ValueNotifier;
import 'downloads.dart';
import 'native.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// التلاوة: ملف صوتي لكل آية من EveryAyah (رواية حفص عن عاصم).
enum RecStyle { murattal, mujawwad, hadr, muallim }

/// اسم نوع التلاوة للعرض.
String styleName(RecStyle st, bool ar) => switch (st) {
      RecStyle.murattal => ar ? 'ترتيل' : 'Murattal',
      RecStyle.mujawwad => ar ? 'تجويد' : 'Mujawwad',
      RecStyle.hadr => ar ? 'حدر' : 'Hadr',
      RecStyle.muallim => ar ? 'تعليم' : 'Teaching',
    };

class Reciter {
  final String id, ar, en, folder;
  final RecStyle style;
  /// قرّاء mp3quran (أمر المالك ١٧ ديسمبر ٤:٢٦ م): ملف لكل سورة + أوقات الآيات من واجهة mp3quran.
  /// [read] رقم القارئ في ayat_timing، و[server] مجلد سوره (ينتهي بـ /).
  final int? read;
  final String? server;
  /// السور المتاحة إن لم يكمل القارئ المصحف (null = كامل)
  final List<int>? only;
  const Reciter(this.id, this.ar, this.en, this.folder, [this.style = RecStyle.murattal]) : read = null, server = null, only = null;
  const Reciter.timed(this.id, this.ar, this.en, this.read, String this.server, [this.style = RecStyle.murattal, this.only]) : folder = 'mp3quran_$read';
  bool get timed => read != null;
  bool hasSurah(int s) => only == null || only!.contains(s);
}

/// كل قارئ هنا تأكدنا (tools/reciter_candidates.txt وفحص check-reciters) أن له تسجيلاً كاملاً آيةً آيةً.
const reciters = <Reciter>[
  // الترتيل
  Reciter('alafasy', 'مشاري العفاسي', 'Mishary Alafasy', 'Alafasy_128kbps'),
  Reciter('husary', 'محمود خليل الحصري', 'Mahmoud Khalil al-Husary', 'Husary_64kbps'),
  Reciter('minshawy', 'محمد صديق المنشاوي', 'Muhammad Siddiq al-Minshawi', 'Minshawy_Murattal_128kbps'),
  Reciter('abdulbasit', 'عبد الباسط عبد الصمد', 'Abdul Basit Abdul Samad', 'Abdul_Basit_Murattal_64kbps'),
  Reciter('shuraym', 'سعود الشريم', 'Saud al-Shuraim', 'Saood_ash-Shuraym_128kbps'),
  Reciter('sudais', 'عبد الرحمن السديس', 'Abdurrahman as-Sudais', 'Abdurrahmaan_As-Sudais_192kbps'),
  Reciter('maher', 'ماهر المعيقلي', 'Maher al-Muaiqly', 'Maher_AlMuaiqly_64kbps'),
  Reciter('alijaber', 'علي عبدالله جابر', 'Ali Jaber', 'Ali_Jaber_64kbps'),
  Reciter('hudhaify', 'علي الحذيفي', 'Ali al-Hudhaify', 'Hudhaify_128kbps'),
  Reciter('ghamdi', 'سعد الغامدي', 'Saad al-Ghamdi', 'Ghamadi_40kbps'),
  Reciter('shatri', 'أبو بكر الشاطري', 'Abu Bakr ash-Shatri', 'Abu_Bakr_Ash-Shaatree_128kbps'),
  Reciter('dossary', 'ياسر الدوسري', 'Yasser ad-Dossary', 'Yasser_Ad-Dussary_128kbps'),
  Reciter('basfar', 'عبدالله بصفر', 'Abdullah Basfar', 'Abdullah_Basfar_192kbps'),
  Reciter('ayyoub', 'محمد أيوب', 'Muhammad Ayyoub', 'Muhammad_Ayyoub_128kbps'),
  Reciter('juhany', 'عبدالله عواد الجهني', 'Abdullah Awad al-Juhany', 'Abdullaah_3awwaad_Al-Juhaynee_128kbps'),
  Reciter('qasim', 'عبد المحسن القاسم', 'Abdul Muhsin al-Qasim', 'Muhsin_Al_Qasim_192kbps'),
  Reciter('rifai', 'هاني الرفاعي', 'Hani ar-Rifai', 'Hani_Rifai_192kbps'),
  Reciter('qatami', 'ناصر القطامي', 'Nasser al-Qatami', 'Nasser_Alqatami_128kbps'),
  Reciter('abbad', 'فارس عباد', 'Fares Abbad', 'Fares_Abbad_64kbps'),
  Reciter('ajamy', 'أحمد العجمي', 'Ahmed al-Ajamy', 'Ahmed_ibn_Ali_al-Ajamy_128kbps_ketaballah.net'),
  Reciter('tunaiji', 'خليفة الطنيجي', 'Khalifa at-Tunaiji', 'khalefa_al_tunaiji_64kbps'),
  // أمر المالك (١٧ ديسمبر ٤:٢٦–٤:٣٧ م): «اريد اضافة قراء… الشيخ عبدالله خياط والشيخ عبدالله البعيجان والشيخ عبدالولي الاركاني وقراء آخرين» ثم «كلهم»
  // من EveryAyah (ملف لكل آية):
  Reciter('matroud', 'عبدالله المطرود', 'Abdullah al-Matroud', 'Abdullah_Matroud_128kbps'),
  Reciter('budair', 'صلاح البدير', 'Salah al-Budair', 'Salah_Al_Budair_128kbps'),
  Reciter('qahtani', 'خالد القحطاني', 'Khalid al-Qahtani', 'Khaalid_Abdullaah_al-Qahtaanee_192kbps'),
  Reciter('jibreel', 'محمد جبريل', 'Muhammad Jibreel', 'Muhammad_Jibreel_128kbps'),
  Reciter('bukhatir', 'صلاح بوخاطر', 'Salah Bukhatir', 'Salaah_AbdulRahman_Bukhatir_128kbps'),
  Reciter('akhdar', 'إبراهيم الأخضر', 'Ibrahim al-Akhdar', 'Ibrahim_Akhdar_64kbps'),
  Reciter('alaqimy', 'أكرم العلاقمي', 'Akram al-Alaqimy', 'Akram_AlAlaqimy_128kbps'),
  Reciter('salamah', 'ياسر سلامة', 'Yaser Salamah', 'Yaser_Salamah_128kbps'),
  Reciter('sahl', 'سهل ياسين', 'Sahl Yassin', 'Sahl_Yassin_128kbps'),
  Reciter('abdulkareem', 'محمد عبدالكريم', 'Muhammad AbdulKareem', 'Muhammad_AbdulKareem_128kbps'),
  Reciter('suesy', 'علي حجاج السويسي', 'Ali Hajjaj al-Suesy', 'Ali_Hajjaj_AlSuesy_128kbps'),
  // من mp3quran (ملف لكل سورة مع أوقات الآيات):
  Reciter.timed('khayyat', 'عبدالله خياط', 'Abdullah Khayyat', 61, 'https://cdn.mp3quran.net/audio/abdullah-khayyat/r1/'),
  Reciter.timed('buaijan', 'عبدالله البعيجان', 'Abdullah al-Buaijan', 58, 'https://cdn.mp3quran.net/audio/abdullah-buaijan/r1/'),
  Reciter.timed('arkani', 'عبدالولي الأركاني', 'Abdulwali al-Arkani', 72, 'https://cdn.mp3quran.net/audio/abdulwali-arkani/r1/'),
  Reciter.timed('jalil', 'خالد الجليل', 'Khalid al-Jalil', 20, 'https://cdn.mp3quran.net/audio/khalid-jalil/r1/'),
  Reciter.timed('baleela', 'بندر بليلة', 'Bandar Baleela', 217, 'https://cdn.mp3quran.net/audio/bandar-baleela/r1/'),
  // أمر المالك (٢٦ ديسمبر ٩:٣٤ م): «اضافة القراء … محمد زكي الداغستاني وبدر التركي وعبدالودود حنيف …» — لهم أوقات آيات كاملة (١١٤ سورة) في mp3quran
  Reciter.timed('daghistani', 'محمد زكي داغستاني', 'Zaki Daghistani', 33, 'https://cdn.mp3quran.net/audio/zaki-daghistani/r1/'),
  Reciter.timed('badr_turki', 'بدر التركي', 'Badr al-Turki', 254, 'https://cdn.mp3quran.net/audio/badr-turki/r1/'),
  Reciter.timed('haneef', 'عبدالودود حنيف', 'Abdulwadood Haneef', 71, 'https://cdn.mp3quran.net/audio/abdulwadood-haneef/r1/'),
  // أمر المالك (٢٦ ديسمبر ١٠:٢٦ م): «نزل وليد شمسان حتى لو ما اكمل القران كله» — له أوقات آيات لـ٧١ سورة، وبقية السور بصوت الحصري
  Reciter.timed('shamsan', 'الوليد الشمسان (٧١ سورة)', 'Al-Waleed ash-Shamsan (71 surahs)', 10910, 'https://cdn.mp3quran.net/audio/waleed-shamsan/r1/', RecStyle.murattal, shamsanSurahs),
  Reciter.timed('abkar', 'إدريس أبكر', 'Idrees Abkar', 12, 'https://cdn.mp3quran.net/audio/idrees-abkar/r1/'),
  Reciter.timed('kalbani', 'عادل الكلباني', 'Adel al-Kalbani', 160, 'https://cdn.mp3quran.net/audio/adel-kalbani/r1/'),
  Reciter.timed('luhaidan', 'محمد اللحيدان', 'Muhammad al-Luhaidan', 107, 'https://cdn.mp3quran.net/audio/muhammad-luhaidan/r1/'),
  Reciter.timed('sayegh', 'توفيق الصايغ', 'Tawfeeq as-Sayegh', 17, 'https://cdn.mp3quran.net/audio/tawfeeq-sayegh/r1/'),
  Reciter.timed('abdulaziz_ahmad', 'عبدالعزيز الأحمد', 'Abdulaziz al-Ahmad', 55, 'https://cdn.mp3quran.net/audio/abdulaziz-ahmad/r1/'),
  Reciter.timed('ahmad_hudhaifi', 'أحمد بن علي الحذيفي', 'Ahmad al-Hudhaifi', 205, 'https://cdn.mp3quran.net/audio/ahmad-hudhaifi/r1/'),

  // التجويد
  Reciter('abdulbasit_mj', 'عبد الباسط عبد الصمد (مجوّد)', 'Abdul Basit (Mujawwad)', 'Abdul_Basit_Mujawwad_128kbps', RecStyle.mujawwad),
  Reciter('husary_mj', 'محمود خليل الحصري (مجوّد)', 'al-Husary (Mujawwad)', 'Husary_128kbps_Mujawwad', RecStyle.mujawwad),
  Reciter('minshawy_mj', 'محمد صديق المنشاوي (مجوّد)', 'al-Minshawi (Mujawwad)', 'Minshawy_Mujawwad_192kbps', RecStyle.mujawwad),
  Reciter('banna_mj', 'محمود علي البنا (مجوّد)', 'Mahmoud Ali al-Banna (Mujawwad)', 'mahmoud_ali_al_banna_32kbps', RecStyle.mujawwad),
  Reciter('tablawi', 'محمد محمود الطبلاوي', 'Muhammad at-Tablawi', 'Mohammad_al_Tablaway_128kbps', RecStyle.mujawwad),
  Reciter('mustafa_mj', 'مصطفى إسماعيل (مجوّد)', 'Mustafa Ismail (Mujawwad)', 'Mustafa_Ismail_48kbps', RecStyle.mujawwad),
  Reciter('neana_mj', 'أحمد نعينع (مجوّد)', 'Ahmed Neana (Mujawwad)', 'Ahmed_Neana_128kbps', RecStyle.mujawwad),
  // التعليم
  Reciter('husary_t', 'محمود خليل الحصري (المعلّم)', 'al-Husary (Teacher)', 'Husary_Muallim_128kbps', RecStyle.muallim),
  Reciter('minshawy_t', 'محمد صديق المنشاوي (المعلّم)', 'al-Minshawi (Teacher)', 'Minshawy_Teacher_128kbps', RecStyle.muallim),
  Reciter('sowaid_t', 'أيمن سويد', 'Ayman Suwaid', 'Ayman_Sowaid_64kbps', RecStyle.muallim),
  // الحدر: الشيخ د. أحمد ديبان (أمر المالك ٢٢ ديسمبر ٩:٢٢ م)، رواية حفص عن عاصم، وأوقات آياته في mp3quran (رقم ٢٦٥، ١١٤ سورة)
  Reciter.timed('deban', 'أحمد ديبان', 'Ahmad Deban', 265, 'https://cdn.mp3quran.net/audio/ahmad-deeban/r1/', RecStyle.hadr),
];

/// سور الوليد الشمسان التي لها أوقات آيات في mp3quran (ayat_timing/soar?read=10910)
const shamsanSurahs = [1, 8, 17, 19, 20, 24, 25, 26, 29, 30, 31, 32, 33, 35, 36, 37, 41, 42, 43, 44, 45, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 62, 63, 64, 65, 66, 67, 68, 70, 75, 76, 81, 82, 85, 86, 93, 94, 95, 96, 97, 98, 99, 100, 101, 102, 103, 104, 105, 106, 107, 108, 109, 110, 111, 112, 113, 114];

/// السورة التي ليست عند القارئ تُتلى بصوت الحصري
Reciter reciterFor(Reciter r, int surah) => r.hasSurah(surah) ? r : reciterById('husary');

/// عناصر قائمة اختيار القارئ مجمّعة حسب نوع التلاوة (عنوان النوع غير قابل للاختيار).
List<(String?, String, bool)> reciterMenu(bool ar) => [
      for (final st in RecStyle.values)
        if (reciters.any((r) => r.style == st)) ...[
          (null, '— ${styleName(st, ar)} —', true),
          for (final r in reciters.where((r) => r.style == st)) (r.id, ar ? r.ar : r.en, false),
        ],
    ];

Reciter reciterById(String? id) => reciters.firstWhere((r) => r.id == id, orElse: () => reciters.first);

String _s3(int n) => n.toString().padLeft(3, '0');

/// ملف السورة لقرّاء mp3quran.
Uri surahAudio(Reciter r, int surah) => Uri.parse('${r.server}${_s3(surah)}.mp3');

/// رابط أوقات آيات السورة لقرّاء mp3quran.
Uri timingUrl(Reciter r, int surah) => Uri.parse('https://mp3quran.net/api/v3/ayat_timing?surah=$surah&read=${r.read}');

Uri ayahAudio(Reciter r, int surah, int ayah) =>
    Uri.parse('https://everyayah.com/data/${r.folder}/${surah.toString().padLeft(3, '0')}${ayah.toString().padLeft(3, '0')}.mp3');

/// مشغّل واحد للتطبيق كله. يتلو قائمة آيات (قد تمتد عبر سور في صفحة المصحف)،
/// ويُعلن الآية الحالية ليتحرك عليها المؤشر.
class Recitation {
  Recitation._() {
    player.processingStateStream.listen((st) {
      if (st == ProcessingState.completed) {
        final done = _onDone;
        _onDone = null;
        if (done != null) done();
      }
    });
    // أمر المالك (١٨ ديسمبر ٤:٤٢ ص): «اذا شاشة التليفون طفت تتوقف القراءة».
    // أثناء التلاوة تعمل خدمة أمامية تمنع أندرويد من تجميد التطبيق، وتُترك بعد ٣ دقائق من التوقف
    // (لا فوراً، حتى تستمر بين الصفحات وفي سكتات التحفيظ).
    player.playingStream.listen((on) {
      if (on) {
        _release?.cancel();
        _release = null;
        if (!_kept) {
          _kept = true;
          NativeBridge.recitationKeep(true, _title);
        }
      } else if (_kept) {
        _release?.cancel();
        _release = Timer(const Duration(minutes: 3), _letGo);
      }
    });
    NativeBridge.onRecitationStop(() => stop());
    SharedPreferences.getInstance().then((p) => setSpeed(p.getDouble(speedPref) ?? 1.0, save: false));
  }

  /// سرعة التلاوة لكل القرّاء (أمر المالك ٢٣ ديسمبر ١٠:٤٨–١٠:٥١ ص: «تحكم في سرعة وبطأ قراءة القراء… لجميع القراء»).
  static const speeds = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];
  static const speedPref = 'recitation_speed';
  final speedNotifier = ValueNotifier<double>(1.0);
  double get speed => speedNotifier.value;

  /// يغيّر السرعة فوراً (ولو أثناء التلاوة) ويحفظها.
  Future<void> setSpeed(double v, {bool save = true}) async {
    final x = speeds.contains(v) ? v : 1.0;
    speedNotifier.value = x;
    await player.setSpeed(x);
    // أمر المالك (٢٥ ديسمبر ٦:٥٢ ص): «اريد يكون صوت القارئ ثابت عندما يتم سرعة القراءة» — تتغير السرعة وتبقى طبقة الصوت كما هي
    try {
      await player.setPitch(1.0);
    } catch (_) {}
    if (save) await (await SharedPreferences.getInstance()).setDouble(speedPref, x);
  }
  static final instance = Recitation._();
  final player = AudioPlayer();
  bool _kept = false;
  Timer? _release;
  String _title = '';

  void _letGo() {
    _release?.cancel();
    _release = null;
    if (!_kept) return;
    _kept = false;
    NativeBridge.recitationKeep(false);
  }
  List<(int, int)> _queue = const [];
  void Function()? _onDone;

  /// سورة أول آية في القائمة (للتوافق مع شاشة السورة).
  int? get surah => _queue.isEmpty ? null : _queue.first.$1;

  Future<void> playRefs(Reciter r, List<(int, int)> refs, {void Function()? onDone}) async {
    _queue = refs;
    _onDone = onDone;
    _title = r.ar;
    await player.stop();
    // الآيات المحمّلة تُشغَّل من الجهاز دون إنترنت
    final srcs = [for (final x in refs) await ayahAudioSource(reciterFor(r, x.$1), x.$1, x.$2)];
    await player.setAudioSource(ConcatenatingAudioSource(children: srcs));
    await player.play();
  }

  /// يتلو من الآية [from] إلى [to] في سورة واحدة.
  Future<void> play(Reciter r, int s, int from, int to) => playRefs(r, [for (var a = from; a <= to; a++) (s, a)]);

  Future<void> stop() async {
    _onDone = null;
    await player.stop();
    _letGo();
  }

  /// للتحفيظ: يتلو آية واحدة وينتظر انتهاءها، ويعيد مدتها (لحساب السكتة بقدر الآية).
  /// يعيد null إن أُوقف أو تعذّر التشغيل.
  Future<Duration?> playOnce(Reciter r, int s, int a) async {
    _queue = [(s, a)];
    _onDone = null;
    _title = r.ar;
    await player.stop();
    final d = await player.setAudioSource(await ayahAudioSource(reciterFor(r, s), s, a));
    final started = DateTime.now();
    unawaited(player.play());
    final st = await player.processingStateStream.firstWhere((x) => x == ProcessingState.completed || x == ProcessingState.idle);
    if (st != ProcessingState.completed) return null;
    // مدة الآية بالسرعة المختارة (لتكون سكتة التحفيظ بقدر ما سُمع)
    return d == null ? DateTime.now().difference(started) : Duration(milliseconds: (d.inMilliseconds / speed).round());
  }

  /// الآية التي تُتلى الآن (سورة، آية)، أو null.
  Stream<(int, int)?> get current =>
      player.currentIndexStream.map((i) => i == null || i >= _queue.length || !player.playing && player.processingState == ProcessingState.idle ? null : _queue[i]);

  /// رقم الآية الحالية في السورة (لشاشة السورة).
  Stream<int?> get currentAyah => current.map((x) => x?.$2);
}


/// اسم السرعة للعرض: «١×»، «٠٫٥×».
String speedLabel(double v, bool ar) {
  final t = v == v.roundToDouble() ? v.toInt().toString() : v.toString().replaceAll(RegExp(r'0+$'), '');
  if (!ar) return '$t×';
  const d = '٠١٢٣٤٥٦٧٨٩';
  return '${t.split('').map((c) => c == '.' ? '٫' : (int.tryParse(c) != null ? d[int.parse(c)] : c)).join()}×';
}
