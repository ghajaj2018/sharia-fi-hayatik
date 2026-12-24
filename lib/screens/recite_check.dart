// «سمّعني وصحّح لي» و«سجل أخطائي» و«ابحث بصوتك» (خصائص تطبيق ترتيل — المرحلة الأولى).
// أمر المالك (٢٤ ديسمبر ٢٠٢٦ ٨:٣٤ م): «نفذ كل الخصائص الموجود كلها في ترتيل»، واعتمد الصورة المقترحة.
import 'dart:convert';
import 'package:flutter/material.dart';
import '../data/quran_remote.dart';
import '../logic/native.dart';
import '../logic/recite_check.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../widgets.dart';
import 'mushaf.dart';

const _green = Color(0xFF0E5A32), _red = Color(0xFFC62828), _hide = Color(0xFFE7E2D3);

/// رسالة حال الاستماع للقارئ.
String speechStateText(String st) => switch (st) {
      'ready' || 'speaking' => 'أستمع إليك… اقرأ من حفظك',
      'nonet' => 'التصحيح يحتاج اتصالاً بالإنترنت. اتصل ثم اضغط الميكروفون.',
      'noperm' => 'اسمح للتطبيق باستعمال الميكروفون ثم أعد المحاولة.',
      'nosvc' => 'هاتفك ليس فيه خدمة التعرّف على الكلام من جوجل.',
      _ => 'اضغط الميكروفون وابدأ القراءة',
    };

class ReciteCheckScreen extends StatefulWidget {
  final int surah;
  const ReciteCheckScreen({super.key, this.surah = 1});
  @override
  State<ReciteCheckScreen> createState() => _ReciteCheckScreenState();
}

class _ReciteCheckScreenState extends State<ReciteCheckScreen> {
  late int _surah = widget.surah;
  int _from = 1, _to = 7;
  bool _hidden = true, _listening = false, _finished = false;
  String _state = '';
  ReciteChecker? _ck;
  int? _peek; // الآية المكشوفة مؤقتاً

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _pickSurah(_surah));
  }

  @override
  void dispose() {
    if (_listening) NativeBridge.speechStop();
    super.dispose();
  }

  Future<void> _pickSurah(int n) async {
    final s = AppScope.of(context);
    final cnt = s.repo.surah(n).ayahCount;
    setState(() {
      _surah = n;
      _from = 1;
      _to = cnt > 20 ? 10 : cnt;
    });
    await _load();
  }

  Future<void> _load() async {
    final q = await QuranRemote.bundled();
    if (q == null || !mounted) return;
    final ayat = [
      for (final r in q)
        if (r[0] == _surah && (r[1] as int) >= _from && (r[1] as int) <= _to) (r[0] as int, r[1] as int, QuranRemote.stripBasmala(r[0] as int, r[1] as int, '${r[4]}')),
    ];
    setState(() {
      _ck = ReciteChecker(reciteWords(ayat));
      _finished = false;
      _peek = null;
    });
  }

  Future<void> _toggle() async {
    if (_listening) return _stop();
    if (_ck == null) return;
    if (!await NativeBridge.micPermission()) {
      setState(() => _state = 'noperm');
      return;
    }
    if (_finished || _ck!.done) await _load();
    final ok = await NativeBridge.speechStart((t, fin) {
      if (!mounted || _ck == null) return;
      setState(() => _ck!.hear(t, fin));
      if (_ck!.done) _stop();
    }, (st) {
      if (!mounted) return;
      setState(() {
        _state = st;
        if (st == 'nonet' || st == 'noperm') _listening = false;
      });
    });
    setState(() {
      _listening = ok;
      _state = ok ? 'ready' : 'nosvc';
    });
  }

  Future<void> _stop() async {
    await NativeBridge.speechStop();
    if (!mounted) return;
    final ck = _ck;
    // ما بقي دون قراءة بعد آخر كلمة قُرئت لا يُعدّ خطأ؛ تُحفظ الأخطاء في السجل
    if (ck != null && ck.mistakes.isNotEmpty) {
      final s = AppScope.of(context);
      await s.prefs.setString(mistakesPref, addMistakes(s.prefs.getString(mistakesPref), ck.mistakes, DateTime.now()));
    }
    setState(() {
      _listening = false;
      _finished = true;
      _state = '';
    });
  }

  void _peekNext() {
    final ck = _ck;
    if (ck == null || ck.done) return;
    final a = ck.words[ck.pos].ayah;
    setState(() => _peek = a);
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted && _peek == a) setState(() => _peek = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final ck = _ck;
    final sur = s.repo.surah(_surah);
    final cnt = sur.ayahCount;
    final spans = <InlineSpan>[];
    if (ck != null) {
      int? lastAyah;
      for (var i = 0; i < ck.words.length; i++) {
        final w = ck.words[i];
        if (lastAyah != null && w.ayah != lastAyah) spans.add(TextSpan(text: ' ﴿${digits(lastAyah, true)}﴾ ', style: const TextStyle(color: _green)));
        lastAyah = w.ayah;
        final hide = _hidden && w.state == WordState.pending && _peek != w.ayah && !_finished;
        spans.add(TextSpan(
          text: '${w.shown} ',
          style: switch (w.state) {
            WordState.correct => const TextStyle(color: _green),
            WordState.wrong => const TextStyle(color: _red, decoration: TextDecoration.underline, decorationColor: _red),
            WordState.missing => const TextStyle(color: _red, backgroundColor: Color(0xFFFFE3E3)),
            WordState.pending => hide ? const TextStyle(color: Colors.transparent, backgroundColor: _hide) : TextStyle(color: _finished ? Colors.black54 : Colors.black87),
          },
        ));
      }
      if (lastAyah != null) spans.add(TextSpan(text: ' ﴿${digits(lastAyah, true)}﴾', style: const TextStyle(color: _green)));
    }
    return AppPage(title: 'سمّعني وصحّح لي', subtitle: 'اقرأ من حفظك ويصحح التطبيق كلمة كلمة', icon: Icons.record_voice_over_rounded, children: [
      Row(children: [
        Expanded(
          child: DropdownButtonFormField<int>(
            initialValue: _surah,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'السورة', border: OutlineInputBorder()),
            items: [for (final x in s.repo.surahs) DropdownMenuItem(value: x.number, child: Text('${digits(x.number, true)}. ${x.name(true)}'))],
            onChanged: _listening ? null : (v) => v == null ? null : _pickSurah(v),
          ),
        ),
      ]),
      const SizedBox(height: 8),
      Row(children: [
        const Text('من الآية'),
        const SizedBox(width: 6),
        DropdownButton<int>(
          value: _from,
          items: [for (var i = 1; i <= cnt; i++) DropdownMenuItem(value: i, child: Text(digits(i, true)))],
          onChanged: _listening
              ? null
              : (v) {
                  if (v == null) return;
                  setState(() {
                    _from = v;
                    if (_to < v) _to = v;
                  });
                  _load();
                },
        ),
        const SizedBox(width: 12),
        const Text('إلى'),
        const SizedBox(width: 6),
        DropdownButton<int>(
          value: _to,
          items: [for (var i = _from; i <= cnt; i++) DropdownMenuItem(value: i, child: Text(digits(i, true)))],
          onChanged: _listening
              ? null
              : (v) {
                  if (v == null) return;
                  setState(() => _to = v);
                  _load();
                },
        ),
        const Spacer(),
        FilterChip(label: const Text('إخفاء الآيات'), selected: _hidden, onSelected: (v) => setState(() => _hidden = v)),
      ]),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: const Color(0xFFFFFDF3), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFD9C48A))),
        child: ck == null
            ? const Center(child: CircularProgressIndicator())
            : Text.rich(TextSpan(children: spans), textAlign: TextAlign.justify, textDirection: TextDirection.rtl, style: const TextStyle(fontFamily: 'CardAmiri', fontSize: 24, height: 2.1)),
      ),
      const SizedBox(height: 12),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        if (_hidden && !_finished)
          OutlinedButton.icon(onPressed: _peekNext, icon: const Icon(Icons.visibility_rounded), label: const Text('اكشف الآية')),
        const SizedBox(width: 16),
        Semantics(
          button: true,
          label: _listening ? 'إيقاف التسميع' : 'ابدأ التسميع',
          excludeSemantics: true,
          child: FloatingActionButton.large(
            heroTag: 'recite-mic',
            backgroundColor: _listening ? _red : _green,
            onPressed: _toggle,
            child: Icon(_listening ? Icons.stop_rounded : Icons.mic_rounded, color: Colors.white, size: 40),
          ),
        ),
      ]),
      const SizedBox(height: 8),
      Text(speechStateText(_state), textAlign: TextAlign.center),
      if (_finished && ck != null) ...[
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(ck.mistakes.isEmpty ? 'أحسنت! لا أخطاء فيما قرأت.' : 'الأخطاء: ${digits(ck.mistakes.length, true)}',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: ck.mistakes.isEmpty ? _green : _red)),
              Text('قرأت ${digits(ck.correct, true)} كلمة صحيحة من ${digits(ck.words.length, true)}.'),
              for (final w in ck.mistakes)
                Text(w.state == WordState.missing ? '• الآية ${digits(w.ayah, true)}: سقطت «${w.shown}»' : '• الآية ${digits(w.ayah, true)}: «${w.shown}» قرأتها «${w.heard}»'),
            ]),
          ),
        ),
      ],
      const SizedBox(height: 14),
      Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
        FilledButton.tonalIcon(onPressed: () => go(context, const ReciteMistakesScreen()), icon: const Icon(Icons.history_rounded), label: const Text('سجل أخطائي')),
        FilledButton.tonalIcon(onPressed: () => go(context, const VoiceSearchScreen()), icon: const Icon(Icons.keyboard_voice_rounded), label: const Text('ابحث بصوتك')),
      ]),
      const SizedBox(height: 8),
      const Text('التصحيح بالكلمات لا بالتشكيل وأحكام التجويد، ويحتاج اتصالاً بالإنترنت.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5)),
    ]);
  }
}

/// «سجل أخطائي»: الأخطاء المحفوظة مجمّعة بالسورة، الأحدث أولاً.
class ReciteMistakesScreen extends StatefulWidget {
  const ReciteMistakesScreen({super.key});
  @override
  State<ReciteMistakesScreen> createState() => _ReciteMistakesScreenState();
}

class _ReciteMistakesScreenState extends State<ReciteMistakesScreen> {
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final raw = s.prefs.getString(mistakesPref);
    final list = raw == null ? <dynamic>[] : (jsonDecode(raw) as List).reversed.toList();
    final bySurah = <int, List<dynamic>>{};
    for (final m in list) {
      bySurah.putIfAbsent(m['s'] as int, () => []).add(m);
    }
    return AppPage(title: 'سجل أخطائي', subtitle: 'أخطاء التسميع لتراجعها', icon: Icons.history_rounded, children: [
      if (list.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('لا أخطاء محفوظة بعد. سمّع من حفظك في «سمّعني وصحّح لي».', textAlign: TextAlign.center)),
      for (final e in bySurah.entries)
        Card(
          child: ExpansionTile(
            title: Text('سورة ${s.repo.surah(e.key).name(true)}', style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text('${digits(e.value.length, true)} خطأ'),
            children: [
              for (final m in e.value)
                ListTile(
                  dense: true,
                  title: Text(m['t'] == 'm' ? 'الآية ${digits(m['a'] as int, true)}: سقطت «${m['w']}»' : 'الآية ${digits(m['a'] as int, true)}: «${m['w']}» قرأتها «${m['h']}»'),
                ),
              TextButton.icon(
                onPressed: () => go(context, ReciteCheckScreen(surah: e.key)),
                icon: const Icon(Icons.replay_rounded),
                label: const Text('سمّع هذه السورة مرة أخرى'),
              ),
            ],
          ),
        ),
      if (list.isNotEmpty)
        TextButton(
          onPressed: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (c) => AlertDialog(
                content: const Text('مسح سجل الأخطاء كله؟'),
                actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('لا')), TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('نعم'))],
              ),
            );
            if (ok == true) {
              await s.prefs.remove(mistakesPref);
              setState(() {});
            }
          },
          child: const Text('مسح السجل'),
        ),
    ]);
  }
}

/// «ابحث بصوتك»: اقرأ آية فيجدها التطبيق.
class VoiceSearchScreen extends StatefulWidget {
  const VoiceSearchScreen({super.key});
  @override
  State<VoiceSearchScreen> createState() => _VoiceSearchScreenState();
}

class _VoiceSearchScreenState extends State<VoiceSearchScreen> {
  static List<String>? _norm;
  static List<List<dynamic>>? _q;
  String _heard = '', _done = '', _state = '';
  bool _on = false;
  List<int> _found = const [];

  @override
  void dispose() {
    if (_on) NativeBridge.speechStop();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_on) {
      await NativeBridge.speechStop();
      setState(() => _on = false);
      return;
    }
    if (!await NativeBridge.micPermission()) {
      setState(() => _state = 'noperm');
      return;
    }
    _q ??= await QuranRemote.bundled();
    if (_q == null) return;
    _norm ??= [for (final r in _q!) quranSearchNorm('${r[4]}')];
    _heard = '';
    _done = '';
    final ok = await NativeBridge.speechStart((t, fin) {
      if (!mounted) return;
      final all = '$_done $t'.trim();
      if (fin) _done = all;
      setState(() {
        _heard = all;
        _found = voiceFind(_norm!, all);
      });
      if (fin && _found.isNotEmpty) {
        NativeBridge.speechStop();
        setState(() => _on = false);
      }
    }, (st) {
      if (mounted) setState(() => _state = st);
    });
    setState(() {
      _on = ok;
      _state = ok ? 'ready' : 'nosvc';
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return AppPage(title: 'ابحث بصوتك', subtitle: 'اقرأ آية فيجدها التطبيق في المصحف', icon: Icons.keyboard_voice_rounded, children: [
      const SizedBox(height: 8),
      Center(
        child: Semantics(
          button: true,
          label: _on ? 'إيقاف الاستماع' : 'ابدأ القراءة',
          excludeSemantics: true,
          child: FloatingActionButton.large(
            heroTag: 'voice-search',
            backgroundColor: _on ? _red : _green,
            onPressed: _toggle,
            child: Icon(_on ? Icons.stop_rounded : Icons.mic_rounded, color: Colors.white, size: 40),
          ),
        ),
      ),
      const SizedBox(height: 8),
      Text(_state.isEmpty ? 'اضغط الميكروفون واقرأ آية أو جزءاً منها' : speechStateText(_state).replaceAll('من حفظك', ''), textAlign: TextAlign.center),
      if (_heard.isNotEmpty) Padding(padding: const EdgeInsets.all(12), child: Text('سمعت: $_heard', textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54))),
      for (final i in _found)
        Card(
          child: ListTile(
            title: Text('${_q![i][4]}', style: const TextStyle(fontFamily: 'CardAmiri', fontSize: 20, height: 1.8)),
            subtitle: Text('سورة ${s.repo.surah(_q![i][0] as int).name(true)}: ${digits(_q![i][1] as int, true)} · صفحة ${digits(_q![i][2] as int, true)}'),
            trailing: const Icon(Icons.auto_stories_rounded),
            onTap: () => Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(builder: (_) => MushafScreen(page: _q![i][2] as int))),
          ),
        ),
      if (_heard.isNotEmpty && _found.isEmpty && !_on) const Padding(padding: EdgeInsets.all(12), child: Text('لم أجد الآية. اقرأ كلمات أكثر منها.', textAlign: TextAlign.center)),
    ]);
  }
}
