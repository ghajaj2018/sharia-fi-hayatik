import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:just_audio/just_audio.dart';
import '../config.dart';
import '../data/models.dart';
import '../logic/recitation.dart';
import '../state.dart';
import '../widgets.dart';

/// نص الحديث مع «استمع للحديث».
/// إن كان للحديث تسجيل معتمد (قارئ قناة السنة النبوية بعد الإذن) يُشغَّل هو،
/// وإلا يُقرأ بالصوت العربي الآلي في الجهاز، ويتحرك المؤشر على الكلمة المقروءة.
class HadithReader extends StatefulWidget {
  final Hadith hadith;
  const HadithReader(this.hadith, {super.key});
  @override
  State<HadithReader> createState() => _HadithReaderState();
}

class _HadithReaderState extends State<HadithReader> {
  final _tts = FlutterTts();
  bool _speaking = false;
  int _from = -1, _to = -1; // موضع الكلمة المقروءة الآن
  StreamSubscription<PlayerState>? _sub;

  String get _spoken => widget.hadith.text;

  @override
  void initState() {
    super.initState();
    _tts.setLanguage('ar-SA');
    _tts.setSpeechRate(.42);
    _tts.setProgressHandler((text, start, end, word) {
      if (mounted) setState(() => (_from, _to) = (start, end));
    });
    _tts.setCompletionHandler(_reset);
    _tts.setCancelHandler(_reset);
    _tts.setErrorHandler((_) => _reset());
    _sub = Recitation.instance.player.playerStateStream.listen((st) {
      if (widget.hadith.audio != null && st.processingState == ProcessingState.completed) _reset();
    });
  }

  void _reset() {
    if (mounted) setState(() => (_speaking, _from, _to) = (false, -1, -1));
  }

  @override
  void dispose() {
    _tts.stop();
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _toggle() async {
    final s = AppScope.of(context);
    if (_speaking) {
      await _tts.stop();
      await Recitation.instance.stop();
      _reset();
      return;
    }
    setState(() => _speaking = true);
    final url = widget.hadith.audio;
    try {
      if (url != null) {
        await Recitation.instance.player.setUrl(url);
        await Recitation.instance.player.play();
      } else {
        final r = await _tts.speak(_spoken);
        if (r != 1 && mounted) {
          _reset();
          toast(context, s.t('ttsFail'));
        }
      }
    } catch (_) {
      _reset();
      if (mounted) toast(context, s.t(url != null ? 'audioFail' : 'ttsFail'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final h = widget.hadith;
    final style = GoogleFonts.amiri(fontSize: s.quranFont - 2, height: 2, color: Theme.of(context).colorScheme.onSurface);
    final t = h.text;
    final hl = _from >= 0 && _to <= t.length && _from < _to;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text.rich(
        TextSpan(style: style, children: [
          const TextSpan(text: '«'),
          if (hl) ...[
            TextSpan(text: t.substring(0, _from)),
            TextSpan(text: t.substring(_from, _to), style: const TextStyle(backgroundColor: Color(0x55C9A04A), fontWeight: FontWeight.w700)),
            TextSpan(text: t.substring(_to)),
          ] else
            TextSpan(text: t),
          TextSpan(text: '${h.partial ? ' …' : ''}»'),
        ]),
        textDirection: TextDirection.rtl,
      ),
      const SizedBox(height: 8),
      Row(children: [
        IconButton.filled(
          tooltip: s.t(_speaking ? 'stop' : 'listenHadith'),
          style: IconButton.styleFrom(backgroundColor: const Color(Brand.brown)),
          onPressed: _toggle,
          icon: Icon(_speaking ? Icons.stop : Icons.volume_up, color: Colors.white),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            h.audio != null ? s.t('hadithVoiceRec') : s.t('hadithVoiceTts'),
            style: TextStyle(fontSize: 12.5, color: Theme.of(context).hintColor),
          ),
        ),
      ]),
    ]);
  }
}
