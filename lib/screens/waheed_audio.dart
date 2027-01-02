import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

import '../logic/adhan.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../widgets.dart';
import 'tools.dart' show currentPlace;

/// صفحة «صوتيات الشيخ وحيد بالي» — أمر المالك (٢٩ ديسمبر ١:٠٥ ص) على الصورة المعتمدة:
/// قائمة بالترتيب: التنبيهات، ثم التفسير الناطق، ثم متن صحيح الأذكار؛ كل بند يُفتح ويُغلق.
/// التسجيلات (رسالتاه الصوتيتان، ٢٩ ديسمبر).
const _green = Color(0xFF0E5A32), _gold = Color(0xFFD4A017);

/// التسجيلات الطويلة على فرع «audio» في المستودع، لا داخل ملف التثبيت.
const waheedAudioBase = 'https://raw.githubusercontent.com/ghajaj2018/sharia-fi-hayatik/audio/data/audio/';

class WaheedTrack {
  final String key, title, sub, file;
  final Duration total;
  const WaheedTrack(this.key, this.title, this.sub, this.file, this.total);
  String get url => '$waheedAudioBase$file';
}

const waheedTafsir = WaheedTrack('tafsir_juz_amma', 'التفسير الناطق', 'جزء عمّ كاملاً بصوت الشيخ وحيد بالي', 'tafsir_juz_amma.mp3',
    Duration(hours: 3, minutes: 8, seconds: 51));
const waheedAdhkar = WaheedTrack('sahih_adhkar', 'متن صحيح الأذكار', 'للشيخ وحيد بالي • بصوت الدكتور خالد الجهني', 'sahih_adhkar.mp3',
    Duration(minutes: 58, seconds: 53));

String fmtDur(Duration d) {
  final h = d.inHours, m = d.inMinutes % 60, s = d.inSeconds % 60;
  String two(int n) => n.toString().padLeft(2, '0');
  return digits(h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}', true);
}

class WaheedAudioScreen extends StatefulWidget {
  const WaheedAudioScreen({super.key});
  @override
  State<WaheedAudioScreen> createState() => _WaheedAudioScreenState();
}

class _WaheedAudioScreenState extends State<WaheedAudioScreen> {
  int _open = -1; // البند المفتوح (−١: كلها مغلقة)

  Widget _section(int i, IconData ic, String title, String sub, Widget body) {
    final open = _open == i;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFE2D6B5))),
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        InkWell(
          onTap: () => setState(() => _open = open ? -1 : i),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              CircleAvatar(radius: 14, backgroundColor: _gold, child: Text(digits(i + 1, true), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800))),
              const SizedBox(width: 10),
              CircleAvatar(radius: 24, backgroundColor: _green, child: Icon(ic, color: Colors.white)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _green)),
                  Text(sub, style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700)),
                ]),
              ),
              Icon(open ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded, color: _green),
            ]),
          ),
        ),
        if (open) ...[
          const Divider(height: 1),
          Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 14), child: body),
        ],
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'صوتيات الشيخ وحيد بالي',
      // أمر المالك (٢ يناير ٢٠٢٧ ٦:٤٧ ص): حُذفت عبارة «بإذن فضيلة الشيخ وطلبه»
      icon: Icons.headphones_rounded,
      children: [
        _section(0, Icons.alarm_rounded, 'التنبيهات', 'منبّه الاستيقاظ بصوت الشيخ', const _WakeBody()),
        _section(1, Icons.radio_rounded, 'التفسير الناطق', '${waheedTafsir.sub} • ${fmtDur(waheedTafsir.total)}', const _TrackPlayer(waheedTafsir)),
        _section(2, Icons.headphones_rounded, 'متن صحيح الأذكار', '${waheedAdhkar.sub} • ${fmtDur(waheedAdhkar.total)}', const _TrackPlayer(waheedAdhkar)),
      ],
    );
  }
}

class _WakeBody extends StatefulWidget {
  const _WakeBody();
  @override
  State<_WakeBody> createState() => _WakeBodyState();
}

class _WakeBodyState extends State<_WakeBody> {
  static String _hm(int m) {
    final h = m ~/ 60, mi = m % 60, h12 = h % 12 == 0 ? 12 : h % 12;
    return '$h12:${mi.toString().padLeft(2, '0')} ${h < 12 ? 'ص' : 'م'}';
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = s.prefs;
    // أمر المالك (٣٠ ديسمبر ٥:١٨ م): وصلت رنّات الشيخ كلها — قيام الليل والفجر والظهر والعصر مفعّلة، ولكلٍّ رنّته
    Widget item(String k) {
      final on = Adhan.wakeOn(p, k);
      final ring = Adhan.wakeRing(p, k);
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SwitchListTile(
          key: Key('wake_$k'),
          contentPadding: EdgeInsets.zero,
          value: on,
          onChanged: Adhan.supported
              ? (v) async {
                  if (v) await Adhan.requestPermissions();
                  await p.setBool('wake_$k', v);
                  setState(() {});
                  await Adhan.reschedule(p, currentPlace(s));
                  if (context.mounted) toast(context, v ? 'سيوقظك الشيخ ل${Adhan.wakeNames[k]} إن شاء الله' : 'أُوقف منبّه ${Adhan.wakeNames[k]}');
                }
              : null,
          title: Text(Adhan.wakeNames[k]!, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(Adhan.wakeTimed.contains(k)
              ? '${k == 'jumuah' ? 'يوم الجمعة ' : 'كل ليلة '}الساعة ${digits(_hm(Adhan.wakeMin(p, k)), true)} — اضغط الساعة لتغييرها'
              : k == 'suhoor' ? 'قبل أذان الفجر بـ${digits(Adhan.suhoorBeforeMin, true)} دقيقة' : k == 'qiyam' ? 'في وقت قيام الليل المختار في «الأذان والتنبيهات»' : 'بعد الأذان بـ${digits(Adhan.wakeAfterMin, true)} دقائق'),
        ),
        if (Adhan.wakeTimed.contains(k))
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              key: Key('wake_${k}_time'),
              icon: const Icon(Icons.access_time_rounded),
              label: Text('اضبط الساعة: ${digits(_hm(Adhan.wakeMin(p, k)), true)}'),
              onPressed: () async {
                final m = Adhan.wakeMin(p, k);
                final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60));
                if (t == null) return;
                await p.setInt('wake_${k}_min', t.hour * 60 + t.minute);
                setState(() {});
                if (Adhan.wakeOn(p, k)) await Adhan.reschedule(p, currentPlace(s));
              },
            ),
          ),
        Row(children: [
          Expanded(
            child: DropdownButton<String>(
              key: Key('wake_${k}_ring'),
              isExpanded: true,
              value: ring.id,
              items: [for (final m in Adhan.ringsFor(k)) DropdownMenuItem(value: m.id, child: Text(m.ar))],
              onChanged: (id) async {
                if (id == null) return;
                await p.setString('wake_${k}_ring', id);
                setState(() {});
                if (on) await Adhan.reschedule(p, currentPlace(s));
              },
            ),
          ),
          IconButton(
            tooltip: 'استمع للرنّة',
            icon: const Icon(Icons.play_circle_fill_rounded, color: Color(0xFF0B6B4B)),
            onPressed: Adhan.supported ? () => Adhan.testWake(p, k) : null,
          ),
        ]),
        const Divider(height: 8),
      ]);
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('يوقظك بصوت الشيخ وحيد بالي، ويرنّ وإن كان الهاتف صامتاً، ويتوقف بقلب الهاتف أو تحريكه. واختر لكل منبّه رنّته من رنّات الشيخ، ويُغلق كل منبّه وحده.',
          style: TextStyle(fontSize: 13, color: Colors.grey.shade800)),
      for (final k in Adhan.wakeKeys) item(k),
    ]);
  }
}

/// مشغّل التسجيل: تشغيل وإيقاف، تقديم وتأخير ١٠ ثوانٍ، السرعة، المدة، الإكمال من حيث توقفت، والتنزيل للاستماع دون إنترنت.
class _TrackPlayer extends StatefulWidget {
  final WaheedTrack t;
  const _TrackPlayer(this.t);
  @override
  State<_TrackPlayer> createState() => _TrackPlayerState();
}

class _TrackPlayerState extends State<_TrackPlayer> {
  final _pl = AudioPlayer();
  final _subs = <StreamSubscription>[];
  Duration _pos = Duration.zero, _dur = Duration.zero;
  bool _ready = false, _loading = false;
  String? _err;
  double? _dl; // تقدّم التنزيل
  bool _have = false;
  DateTime _saved = DateTime(2000);
  static const _speeds = [1.0, 1.25, 1.5, 0.75];

  String get _posKey => 'aud_pos_${widget.t.key}';

  Future<File> _file() async => File('${(await getApplicationDocumentsDirectory()).path}/waheed_audio/${widget.t.file}');

  @override
  void initState() {
    super.initState();
    _dur = widget.t.total;
    _file().then((f) async {
      final ok = await f.exists();
      if (mounted) setState(() => _have = ok);
    });
    _subs.add(_pl.positionStream.listen((d) {
      if (!mounted) return;
      setState(() => _pos = d);
      if (DateTime.now().difference(_saved).inSeconds >= 5) _savePos();
    }));
    _subs.add(_pl.durationStream.listen((d) {
      if (d != null && mounted) setState(() => _dur = d);
    }));
    _subs.add(_pl.playerStateStream.listen((_) {
      if (mounted) setState(() {});
    }));
  }

  void _savePos() {
    _saved = DateTime.now();
    AppScope.of(context).prefs.setInt(_posKey, _pl.position.inSeconds);
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _pl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_ready || _loading) return;
    setState(() {
      _loading = true;
      _err = null;
    });
    try {
      final f = await _file();
      final start = Duration(seconds: AppScope.of(context).prefs.getInt(_posKey) ?? 0);
      if (await f.exists()) {
        await _pl.setFilePath(f.path, initialPosition: start);
      } else {
        await _pl.setUrl(widget.t.url, initialPosition: start);
      }
      _ready = true;
    } catch (_) {
      _err = 'تعذّر التشغيل — تأكد من الاتصال بالإنترنت، أو نزّل التسجيل';
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _toggle() async {
    await _load();
    if (!_ready) return;
    if (_pl.playing) {
      await _pl.pause();
      _savePos();
    } else {
      _pl.play();
    }
  }

  Future<void> _seek(int sec) async {
    await _load();
    if (!_ready) return;
    var to = _pl.position + Duration(seconds: sec);
    if (to < Duration.zero) to = Duration.zero;
    if (to > _dur) to = _dur;
    await _pl.seek(to);
    _savePos();
  }

  Future<void> _download() async {
    if (_dl != null) return;
    setState(() => _dl = 0);
    final f = await _file();
    final tmp = File('${f.path}.part');
    try {
      await f.parent.create(recursive: true);
      final res = await http.Client().send(http.Request('GET', Uri.parse(widget.t.url)));
      if (res.statusCode != 200) throw Exception('${res.statusCode}');
      final total = res.contentLength ?? 0;
      var got = 0;
      final sink = tmp.openWrite();
      await for (final c in res.stream) {
        sink.add(c);
        got += c.length;
        if (total > 0 && mounted) setState(() => _dl = got / total);
      }
      await sink.close();
      await tmp.rename(f.path);
      if (mounted) {
        setState(() {
          _have = true;
          _dl = null;
        });
        toast(context, 'نُزّل التسجيل — تستطيع الاستماع دون إنترنت');
      }
    } catch (_) {
      try {
        await tmp.delete();
      } catch (_) {}
      if (mounted) {
        setState(() => _dl = null);
        toast(context, 'تعذّر التنزيل — تأكد من الاتصال بالإنترنت');
      }
    }
  }

  Future<void> _remove() async {
    final f = await _file();
    if (await f.exists()) await f.delete();
    if (mounted) setState(() => _have = false);
  }

  @override
  Widget build(BuildContext context) {
    final playing = _pl.playing;
    final maxS = _dur.inSeconds <= 0 ? 1.0 : _dur.inSeconds.toDouble();
    final speed = _pl.speed;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Slider(
        value: _pos.inSeconds.clamp(0, maxS).toDouble(),
        max: maxS,
        activeColor: _green,
        onChanged: (v) async {
          await _load();
          if (_ready) await _pl.seek(Duration(seconds: v.round()));
        },
        onChangeEnd: (_) => _savePos(),
      ),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(fmtDur(_pos)), Text(fmtDur(_dur))]),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        IconButton(tooltip: 'تأخير ١٠ ثوانٍ', onPressed: () => _seek(-10), icon: const Icon(Icons.replay_10_rounded, color: _green, size: 32)),
        const SizedBox(width: 12),
        _loading
            ? const SizedBox(width: 56, height: 56, child: Padding(padding: EdgeInsets.all(14), child: CircularProgressIndicator(strokeWidth: 3)))
            : IconButton.filled(
                tooltip: playing ? 'إيقاف' : 'تشغيل',
                style: IconButton.styleFrom(backgroundColor: _green, minimumSize: const Size(56, 56)),
                onPressed: _toggle,
                icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded, color: Colors.white, size: 32),
              ),
        const SizedBox(width: 12),
        IconButton(tooltip: 'تقديم ١٠ ثوانٍ', onPressed: () => _seek(10), icon: const Icon(Icons.forward_10_rounded, color: _green, size: 32)),
      ]),
      if (_err != null) Text(_err!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red, fontSize: 13)),
      Wrap(alignment: WrapAlignment.spaceBetween, spacing: 8, runSpacing: 6, children: [
        OutlinedButton(
          onPressed: () async {
            final i = _speeds.indexOf(speed);
            await _pl.setSpeed(_speeds[(i + 1) % _speeds.length]);
            setState(() {});
          },
          child: Text('السرعة ${digits(speed.toString().replaceAll(RegExp(r'\.0$'), ''), true)}×'),
        ),
        if (_dl != null)
          OutlinedButton.icon(onPressed: null, icon: const Icon(Icons.downloading_rounded), label: Text('يُنزَّل ${digits((_dl! * 100).round(), true)}٪'))
        else if (_have)
          OutlinedButton.icon(onPressed: _remove, icon: const Icon(Icons.delete_outline_rounded), label: const Text('حذف التنزيل'))
        else
          OutlinedButton.icon(onPressed: _download, icon: const Icon(Icons.download_rounded), label: const Text('تنزيل للاستماع دون إنترنت')),
      ]),
      const SizedBox(height: 6),
      Text(_have ? 'مُنزَّل على هاتفك • يُكمل من حيث توقفت آخر مرة' : 'يُكمل من حيث توقفت آخر مرة',
          style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700)),
    ]);
  }
}
