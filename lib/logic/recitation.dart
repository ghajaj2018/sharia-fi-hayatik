import 'dart:async';
import 'package:just_audio/just_audio.dart';

/// التلاوة: ملف صوتي لكل آية من EveryAyah (رواية حفص عن عاصم).
class Reciter {
  final String id, ar, en, folder;
  const Reciter(this.id, this.ar, this.en, this.folder);
}

const reciters = <Reciter>[
  Reciter('alafasy', 'مشاري العفاسي', 'Mishary Alafasy', 'Alafasy_128kbps'),
  Reciter('husary', 'محمود خليل الحصري', 'Mahmoud Khalil al-Husary', 'Husary_64kbps'),
  Reciter('minshawy', 'محمد صديق المنشاوي', 'Muhammad Siddiq al-Minshawi', 'Minshawy_Murattal_128kbps'),
  Reciter('abdulbasit', 'عبد الباسط عبد الصمد', 'Abdul Basit Abdul Samad', 'Abdul_Basit_Murattal_64kbps'),
  Reciter('shuraym', 'سعود الشريم', 'Saud al-Shuraim', 'Saood_ash-Shuraym_128kbps'),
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
    await player.setAudioSource(ConcatenatingAudioSource(children: [for (final x in refs) AudioSource.uri(ayahAudio(r, x.$1, x.$2))]));
    await player.play();
  }

  /// يتلو من الآية [from] إلى [to] في سورة واحدة.
  Future<void> play(Reciter r, int s, int from, int to) => playRefs(r, [for (var a = from; a <= to; a++) (s, a)]);

  Future<void> stop() async {
    _onDone = null;
    await player.stop();
  }

  /// الآية التي تُتلى الآن (سورة، آية)، أو null.
  Stream<(int, int)?> get current =>
      player.currentIndexStream.map((i) => i == null || i >= _queue.length || !player.playing && player.processingState == ProcessingState.idle ? null : _queue[i]);

  /// رقم الآية الحالية في السورة (لشاشة السورة).
  Stream<int?> get currentAyah => current.map((x) => x?.$2);
}
