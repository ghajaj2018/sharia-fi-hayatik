import 'dart:async';
import 'downloads.dart';
import 'package:just_audio/just_audio.dart';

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
  const Reciter(this.id, this.ar, this.en, this.folder, [this.style = RecStyle.murattal]);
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
  // التجويد
  Reciter('abdulbasit_mj', 'عبد الباسط عبد الصمد (مجوّد)', 'Abdul Basit (Mujawwad)', 'Abdul_Basit_Mujawwad_128kbps', RecStyle.mujawwad),
  Reciter('husary_mj', 'محمود خليل الحصري (مجوّد)', 'al-Husary (Mujawwad)', 'Husary_128kbps_Mujawwad', RecStyle.mujawwad),
  Reciter('minshawy_mj', 'محمد صديق المنشاوي (مجوّد)', 'al-Minshawi (Mujawwad)', 'Minshawy_Mujawwad_192kbps', RecStyle.mujawwad),
  Reciter('banna_mj', 'محمود علي البنا (مجوّد)', 'Mahmoud Ali al-Banna (Mujawwad)', 'mahmoud_ali_al_banna_32kbps', RecStyle.mujawwad),
  Reciter('tablawi', 'محمد محمود الطبلاوي', 'Muhammad at-Tablawi', 'Mohammad_al_Tablaway_128kbps', RecStyle.mujawwad),
  // التعليم
  Reciter('husary_t', 'محمود خليل الحصري (المعلّم)', 'al-Husary (Teacher)', 'Husary_Muallim_128kbps', RecStyle.muallim),
  Reciter('minshawy_t', 'محمد صديق المنشاوي (المعلّم)', 'al-Minshawi (Teacher)', 'Minshawy_Teacher_128kbps', RecStyle.muallim),
  Reciter('sowaid_t', 'أيمن سويد', 'Ayman Suwaid', 'Ayman_Sowaid_64kbps', RecStyle.muallim),
  // الحدر: يُضاف الشيخ د. أحمد ديبان بعد إذنه وتوفر أوقات الآيات
];

/// عناصر قائمة اختيار القارئ مجمّعة حسب نوع التلاوة (عنوان النوع غير قابل للاختيار).
List<(String?, String, bool)> reciterMenu(bool ar) => [
      for (final st in RecStyle.values)
        if (reciters.any((r) => r.style == st)) ...[
          (null, '— ${styleName(st, ar)} —', true),
          for (final r in reciters.where((r) => r.style == st)) (r.id, ar ? r.ar : r.en, false),
        ],
    ];

Reciter reciterById(String? id) => reciters.firstWhere((r) => r.id == id, orElse: () => reciters.first);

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
  }
  static final instance = Recitation._();
  final player = AudioPlayer();
  List<(int, int)> _queue = const [];
  void Function()? _onDone;

  /// سورة أول آية في القائمة (للتوافق مع شاشة السورة).
  int? get surah => _queue.isEmpty ? null : _queue.first.$1;

  Future<void> playRefs(Reciter r, List<(int, int)> refs, {void Function()? onDone}) async {
    _queue = refs;
    _onDone = onDone;
    await player.stop();
    // الآيات المحمّلة تُشغَّل من الجهاز دون إنترنت
    final uris = [for (final x in refs) await ayahSource(r, x.$1, x.$2)];
    await player.setAudioSource(ConcatenatingAudioSource(children: [for (final u in uris) AudioSource.uri(u)]));
    await player.play();
  }

  /// يتلو من الآية [from] إلى [to] في سورة واحدة.
  Future<void> play(Reciter r, int s, int from, int to) => playRefs(r, [for (var a = from; a <= to; a++) (s, a)]);

  Future<void> stop() async {
    _onDone = null;
    await player.stop();
  }

  /// للتحفيظ: يتلو آية واحدة وينتظر انتهاءها، ويعيد مدتها (لحساب السكتة بقدر الآية).
  /// يعيد null إن أُوقف أو تعذّر التشغيل.
  Future<Duration?> playOnce(Reciter r, int s, int a) async {
    _queue = [(s, a)];
    _onDone = null;
    await player.stop();
    final d = await player.setAudioSource(AudioSource.uri(await ayahSource(r, s, a)));
    final started = DateTime.now();
    unawaited(player.play());
    final st = await player.processingStateStream.firstWhere((x) => x == ProcessingState.completed || x == ProcessingState.idle);
    if (st != ProcessingState.completed) return null;
    return d ?? DateTime.now().difference(started);
  }

  /// الآية التي تُتلى الآن (سورة، آية)، أو null.
  Stream<(int, int)?> get current =>
      player.currentIndexStream.map((i) => i == null || i >= _queue.length || !player.playing && player.processingState == ProcessingState.idle ? null : _queue[i]);

  /// رقم الآية الحالية في السورة (لشاشة السورة).
  Stream<int?> get currentAyah => current.map((x) => x?.$2);
}
