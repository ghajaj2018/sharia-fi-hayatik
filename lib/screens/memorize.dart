import 'package:flutter/material.dart';
import '../data/quran_remote.dart';
import '../logic/recitation.dart';
import 'speed_button.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../widgets.dart';
import 'mushaf.dart';

/// التحفيظ (أمر المالك ٩ ديسمبر، كالصورة المرسلة): القارئ، ونطاق الآيات من سورة وآية إلى سورة وآية،
/// وتكرار النطاق، وتكرار الآية الواحدة، وسكتة بعد الآية بقدرها ليردّدها الحافظ، واختبار بعد الجلسة.
class MemorizeScreen extends StatefulWidget {
  final int? surah, ayah; // بداية مقترحة (من قائمة الآية في المصحف)
  const MemorizeScreen({super.key, this.surah, this.ayah});
  @override
  State<MemorizeScreen> createState() => _MemorizeScreenState();
}

/// السكتة بعد الآية: مضاعف لمدة الآية نفسها.
const pauseSteps = <double>[0, .5, 1, 1.5, 2];

/// آيات النطاق بالترتيب (عبر السور).
List<(int, int)> memorizeRange(int fs, int fa, int ts, int ta, int Function(int surah) count) {
  if (ts < fs || ts == fs && ta < fa) (fs, fa, ts, ta) = (ts, ta, fs, fa);
  return [
    for (var su = fs; su <= ts; su++)
      for (var a = su == fs ? fa : 1; a <= (su == ts ? ta : count(su)); a++) (su, a),
  ];
}

class _MemorizeScreenState extends State<MemorizeScreen> {
  late int fs = widget.surah ?? 1, fa = widget.ayah ?? 1;
  late int ts = widget.surah ?? 1, ta = widget.surah == null ? 7 : _count(widget.surah!).clamp(1, (widget.ayah ?? 1) + 4);
  int rangeRep = 3, ayahRep = 1, pauseIx = 2;
  bool quiz = true;

  int _count(int su) => AppScope.of(context).repo.surah(su).ayahCount;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final ar = s.ar;
    Widget surahPick(int v, void Function(int) on) => DropdownButtonFormField<int>(
          initialValue: v,
          isExpanded: true,
          decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
          items: [for (var i = 1; i <= 114; i++) DropdownMenuItem(value: i, child: Text('${digits(i, ar)}. ${s.repo.surah(i).name(ar)}', overflow: TextOverflow.ellipsis))],
          onChanged: (x) => x == null ? null : setState(() => on(x)),
        );
    Widget ayahPick(int su, int v, void Function(int) on) => DropdownButtonFormField<int>(
          key: ValueKey('a$su-$v'),
          initialValue: v.clamp(1, _count(su)),
          isExpanded: true,
          decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
          items: [for (var i = 1; i <= _count(su); i++) DropdownMenuItem(value: i, child: Text(ar ? 'الآية ${digits(i, true)}' : 'Ayah $i'))],
          onChanged: (x) => x == null ? null : setState(() => on(x)),
        );
    Widget stepper(String title, String value, VoidCallback? minus, VoidCallback? plus) => Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(children: [
              Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5))),
              IconButton.filled(onPressed: minus, icon: const Icon(Icons.remove)),
              SizedBox(width: 92, child: Text(value, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5))),
              IconButton.filled(onPressed: plus, icon: const Icon(Icons.add)),
            ]),
          ),
        );
    String times(int n) => ar ? (n == 1 ? 'مرة' : n == 2 ? 'مرتان' : '${digits(n, true)} مرات') : '$n×';
    final pause = pauseSteps[pauseIx];
    final pauseTxt = pause == 0
        ? (ar ? 'بدون' : 'None')
        : ar
            ? (pause == .5 ? 'نصف الآية' : pause == 1 ? 'بقدر الآية' : pause == 1.5 ? 'مرة ونصف' : 'ضعف الآية')
            : '${pause}x ayah';
    return Scaffold(
      body: Directionality(
        textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
        child: Column(children: [
          PageHeader(
            title: ar ? 'التحفيظ' : 'Memorize',
            subtitle: ar ? 'اختر الآيات والتكرار، ثم ابدأ الجلسة' : 'Choose ayahs and repetition, then start',
            icon: Icons.repeat_rounded,
            topInset: MediaQuery.paddingOf(context).top,
          ),
          Expanded(
            child: ListView(padding: const EdgeInsets.all(14), children: [
              Text(ar ? 'القارئ' : 'Reciter', style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: reciterById(s.reciter).id,
                isExpanded: true,
                decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
                items: [for (final (id, name, header) in reciterMenu(ar)) DropdownMenuItem(value: id ?? 'h:$name', enabled: !header, child: Text(name, overflow: TextOverflow.ellipsis))],
                onChanged: (v) {
                  if (v != null && !v.startsWith('h:')) s.setReciter(v);
                },
              ),
              const SizedBox(height: 8),
              Row(children: [
                Text(ar ? 'سرعة التلاوة' : 'Speed', style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(width: 10),
                SpeedButton(ar: ar, bg: const Color(0xFFE8F2EA), fg: const Color(0xFF0E5A32)),
              ]),
              const SizedBox(height: 14),
              Text(ar ? 'نطاق الآيات' : 'Ayah range', style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(ar ? 'من' : 'From'),
                    surahPick(fs, (x) => (fs = x, fa = 1)),
                    const SizedBox(height: 6),
                    ayahPick(fs, fa, (x) => fa = x),
                  ]),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(ar ? 'إلى' : 'To'),
                    surahPick(ts, (x) => (ts = x, ta = _count(x))),
                    const SizedBox(height: 6),
                    ayahPick(ts, ta, (x) => ta = x),
                  ]),
                ),
              ]),
              const SizedBox(height: 14),
              Text(ar ? 'التكرار' : 'Repetition', style: const TextStyle(fontWeight: FontWeight.w800)),
              stepper(ar ? 'تكرار نطاق الآيات' : 'Repeat the range', times(rangeRep), rangeRep > 1 ? () => setState(() => rangeRep--) : null, rangeRep < 20 ? () => setState(() => rangeRep++) : null),
              stepper(ar ? 'تكرار الآية الواحدة' : 'Repeat each ayah', ayahRep == 1 ? (ar ? 'بدون' : 'None') : times(ayahRep), ayahRep > 1 ? () => setState(() => ayahRep--) : null,
                  ayahRep < 20 ? () => setState(() => ayahRep++) : null),
              stepper(ar ? 'سكتة بعد الآية لتردّدها' : 'Pause after ayah', pauseTxt, pauseIx > 0 ? () => setState(() => pauseIx--) : null,
                  pauseIx < pauseSteps.length - 1 ? () => setState(() => pauseIx++) : null),
              Card(
                child: SwitchListTile(
                  value: quiz,
                  onChanged: (v) => setState(() => quiz = v),
                  title: Text(ar ? 'اختبار بعد الجلسة' : 'Quiz after the session', style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(ar ? 'تظهر بداية الآية وتكملها أنت' : 'See the start of an ayah and complete it'),
                ),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                onPressed: () {
                  final refs = memorizeRange(fs, fa, ts, ta, _count);
                  go(context, MemorizeSession(refs: refs, rangeRep: rangeRep, ayahRep: ayahRep, pause: pause, quiz: quiz));
                },
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(ar ? 'ابدأ جلسة التحفيظ' : 'Start memorizing', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              ),
              // أمر المالك (١٥ ديسمبر ٦:٢٩ م): «حول البرنامج» أسفل كل صفحة
            ]),
          ),
        ]),
      ),
    );
  }
}

/// الجلسة: تتلو الآية (بعدد تكرارها) ثم تسكت بقدرها، والنص ظاهر بخط كبير، ثم يُكرَّر النطاق.
class MemorizeSession extends StatefulWidget {
  final List<(int, int)> refs;
  final int rangeRep, ayahRep;
  final double pause;
  final bool quiz;
  const MemorizeSession({super.key, required this.refs, required this.rangeRep, required this.ayahRep, required this.pause, required this.quiz});
  @override
  State<MemorizeSession> createState() => _MemorizeSessionState();
}

class _MemorizeSessionState extends State<MemorizeSession> {
  Map<(int, int), String> _text = const {};
  int _round = 1, _i = 0, _rep = 1;
  bool _paused = false, _running = true, _done = false, _silence = false;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    QuranRemote.bundled().then((b) {
      if (!mounted) return;
      if (b != null) setState(() => _text = {for (final x in b) (x[0] as int, x[1] as int): '${x[4]}'});
      _run();
    });
  }

  @override
  void dispose() {
    _gen++;
    Recitation.instance.stop();
    super.dispose();
  }

  Future<void> _run() async {
    final g = ++_gen;
    final r = reciterById(AppScope.of(context).reciter);
    for (; _round <= widget.rangeRep; _round++) {
      for (; _i < widget.refs.length; _i++) {
        for (; _rep <= widget.ayahRep; _rep++) {
          if (!mounted || g != _gen) return;
          setState(() => _silence = false);
          final x = widget.refs[_i];
          Duration? d;
          try {
            d = await Recitation.instance.playOnce(r, x.$1, x.$2);
          } catch (_) {
            if (mounted) toast(context, AppScope.of(context).t('audioFail'));
            if (mounted) setState(() => _running = false);
            return;
          }
          if (!mounted || g != _gen) return;
          if (d != null && widget.pause > 0) {
            setState(() => _silence = true);
            await Future.delayed(d * widget.pause);
          }
        }
        _rep = 1;
      }
      _i = 0;
    }
    if (mounted && g == _gen) setState(() => (_done = true, _running = false, _round = widget.rangeRep));
  }

  void _toggle() {
    if (_paused) {
      setState(() => _paused = false);
      _run();
    } else {
      _gen++;
      Recitation.instance.stop();
      setState(() => _paused = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final ar = s.ar;
    final x = widget.refs[_i.clamp(0, widget.refs.length - 1)];
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: Directionality(
        textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
        child: Column(children: [
          PageHeader(
            title: ar ? 'جلسة التحفيظ' : 'Memorizing',
            subtitle: ar
                ? '${s.repo.surah(x.$1).name(true)} – الآية ${digits(x.$2, true)} · التكرار ${digits(_round, true)} من ${digits(widget.rangeRep, true)}'
                : '${s.repo.surah(x.$1).name(false)} ${x.$2} · round $_round of ${widget.rangeRep}',
            icon: Icons.repeat_rounded,
            topInset: MediaQuery.paddingOf(context).top,
          ),
          Expanded(
            child: ListView(padding: const EdgeInsets.all(16), children: [
              LinearProgressIndicator(value: ((_round - 1) * widget.refs.length + _i + 1) / (widget.rangeRep * widget.refs.length)),
              const SizedBox(height: 14),
              if (_text[x] != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(_text[x]!, textDirection: TextDirection.rtl, textAlign: TextAlign.center, style: mushafText(26, dark)),
                  ),
                ),
              const SizedBox(height: 10),
              Text(
                _done
                    ? (ar ? 'انتهت الجلسة، بارك الله فيك' : 'Session finished')
                    : _paused
                        ? (ar ? 'متوقفة' : 'Paused')
                        : _silence
                            ? (ar ? 'ردّد الآية الآن…' : 'Repeat the ayah now…')
                            : widget.ayahRep > 1
                                ? (ar ? 'استمع… (${digits(_rep, true)} من ${digits(widget.ayahRep, true)})' : 'Listen… ($_rep of ${widget.ayahRep})')
                                : (ar ? 'استمع…' : 'Listen…'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
              ),
              const SizedBox(height: 16),
              if (!_done && _running)
                FilledButton.icon(onPressed: _toggle, icon: Icon(_paused ? Icons.play_arrow_rounded : Icons.pause_rounded), label: Text(_paused ? (ar ? 'متابعة' : 'Resume') : (ar ? 'إيقاف مؤقت' : 'Pause'))),
              if (_done && widget.quiz)
                FilledButton.icon(
                  onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => MemorizeQuiz(refs: widget.refs, text: _text))),
                  icon: const Icon(Icons.quiz_rounded),
                  label: Text(ar ? 'ابدأ الاختبار' : 'Start the quiz'),
                ),
              if (_done && !widget.quiz) FilledButton(onPressed: () => Navigator.pop(context), child: Text(ar ? 'رجوع' : 'Back')),
              // أمر المالك (١٥ ديسمبر ٦:٢٩ م): «حول البرنامج» أسفل كل صفحة
            ]),
          ),
        ]),
      ),
    );
  }
}

/// الاختبار بعد الجلسة: تظهر أول كلمات الآية، ويحاول الحافظ إكمالها ثم يكشفها ويقيّم نفسه.
class MemorizeQuiz extends StatefulWidget {
  final List<(int, int)> refs;
  final Map<(int, int), String> text;
  const MemorizeQuiz({super.key, required this.refs, required this.text});
  @override
  State<MemorizeQuiz> createState() => _MemorizeQuizState();
}

class _MemorizeQuizState extends State<MemorizeQuiz> {
  int _i = 0, _right = 0;
  bool _shown = false;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final ar = s.ar;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final finished = _i >= widget.refs.length;
    Widget body;
    if (finished) {
      body = Column(children: [
        const Icon(Icons.emoji_events_rounded, size: 64, color: Color(0xFFC9A227)),
        Text(ar ? 'النتيجة: ${digits(_right, true)} من ${digits(widget.refs.length, true)}' : 'Score: $_right of ${widget.refs.length}',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),
        FilledButton(onPressed: () => Navigator.pop(context), child: Text(ar ? 'رجوع' : 'Back')),
      ]);
    } else {
      final x = widget.refs[_i];
      final full = widget.text[x] ?? '';
      final words = full.split(' ');
      final start = words.take(words.length <= 3 ? 1 : 3).join(' ');
      body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(ar ? '${s.repo.surah(x.$1).name(true)} – الآية ${digits(x.$2, true)} (${digits(_i + 1, true)} من ${digits(widget.refs.length, true)})' : '${s.repo.surah(x.$1).name(false)} ${x.$2}',
            textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).hintColor)),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(_shown ? full : '$start …', textDirection: TextDirection.rtl, textAlign: TextAlign.center, style: mushafText(26, dark)),
          ),
        ),
        const SizedBox(height: 12),
        if (!_shown)
          FilledButton.icon(onPressed: () => setState(() => _shown = true), icon: const Icon(Icons.visibility_rounded), label: Text(ar ? 'أكمل الآية في نفسك ثم اضغط لتراها' : 'Recite it, then reveal'))
        else
          Row(children: [
            Expanded(child: FilledButton.icon(onPressed: () => setState(() => (_right++, _i++, _shown = false)), icon: const Icon(Icons.check_rounded), label: Text(ar ? 'أصبت' : 'I knew it'))),
            const SizedBox(width: 10),
            Expanded(child: OutlinedButton.icon(onPressed: () => setState(() => (_i++, _shown = false)), icon: const Icon(Icons.replay_rounded), label: Text(ar ? 'أحتاج مراجعة' : 'Needs review'))),
          ]),
      ]);
    }
    return Scaffold(
      body: Directionality(
        textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
        child: Column(children: [
          PageHeader(title: ar ? 'اختبار بعد الجلسة' : 'Quiz', icon: Icons.quiz_rounded, topInset: MediaQuery.paddingOf(context).top),
          Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [body])),
        ]),
      ),
    );
  }
}
