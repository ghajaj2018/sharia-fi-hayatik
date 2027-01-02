// أمر المالك (٢ يناير ٢٠٢٧ ١١:١٣ ص، من مراجعة النواقص): «الأذان والتنبيهات على الكمبيوتر»
// على ويندوز والماك لا منبّه نظام كما في أندرويد؛ فالتطبيق نفسه يرفع الأذان والتنبيهات ما دام مفتوحاً أو مصغّراً:
// يحسب «Adhan.reschedule» المواعيد نفسها التي تُعطى لمنبّه أندرويد، فتُسلَّم هنا، ومؤقّت كل عشر ثوانٍ يشغّل ما حان وقته
// بالأصوات نفسها (الأذان، ورنّات الشيخ وتسجيلاته)، ويظهر شريط أعلى النافذة فيه العنوان وزر الإيقاف.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

class DesktopAdhan {
  static bool get on => !kIsWeb && (defaultTargetPlatform == TargetPlatform.windows || defaultTargetPlatform == TargetPlatform.macOS);

  /// مفتاح رسائل التطبيق: يُعطى لـ MaterialApp لإظهار شريط التنبيه في أي صفحة
  static final messenger = GlobalKey<ScaffoldMessengerState>();

  static final _jobs = <Map<String, Object?>>[];
  static final _texts = <Map<String, Object?>>[];
  static final _fired = <String>{};
  static Timer? _timer;
  static AudioPlayer? _player;
  static Future<void> Function()? _refresh;

  /// يبدأ المؤقّت، و[refresh] يعيد حساب المواعيد (يُستدعى كل ساعة ليبقى الترتيب سبعة أيام قادمة)
  static void start(Future<void> Function() refresh) {
    if (!on || _timer != null) return;
    _refresh = refresh;
    var ticks = 0;
    _timer = Timer.periodic(const Duration(seconds: 10), (_) {
      _tick();
      if (++ticks % 360 == 0) unawaited(_refresh?.call());
    });
  }

  /// المواعيد كما تُعطى لمنبّه أندرويد (at بالمللي ثانية، sound، clip، title، body)
  static int setJobs(List<Map<String, Object?>> jobs) {
    _jobs
      ..clear()
      ..addAll(jobs.where((j) => j['at'] is int));
    return _jobs.length;
  }

  /// تنبيه نصّي بلا صوت (التذكيرات التي هي في أندرويد إشعار فقط)
  static void addText(DateTime at, String title, String body) =>
      _texts.add({'at': at.millisecondsSinceEpoch, 'sound': '', 'title': title, 'body': body});

  static void clearText() => _texts.clear();

  /// عدد ما رُتّب (للاختبار)
  static int get count => _jobs.length + _texts.length;

  static void _tick() {
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final j in [..._jobs, ..._texts]) {
      final at = j['at'] as int;
      // ما حان وقته في آخر دقيقتين (إن كان الجهاز نائماً أكثر من ذلك فلا يُرفع أذان فات وقته)
      if (at > now || now - at > 120000) continue;
      final key = '$at|${j['title']}';
      if (!_fired.add(key)) continue;
      unawaited(play(j));
    }
  }

  static String _asset(String name) => 'assets/adhan/$name.mp3';

  /// يشغّل تسجيل الشيخ (إن وُجد) ثم الصوت، ويُظهر الشريط
  static Future<bool> play(Map<String, Object?> j) async {
    _show('${j['title'] ?? ''}', '${j['body'] ?? ''}');
    final names = [
      if ((j['clip'] ?? '') != '') j['clip'] as String,
      if ((j['sound'] ?? '') != '') j['sound'] as String,
    ];
    if (names.isEmpty) return true;
    try {
      await _player?.dispose();
      final p = _player = AudioPlayer();
      await p.setAudioSource(ConcatenatingAudioSource(children: [for (final n in names) AudioSource.asset(_asset(n))]));
      unawaited(p.play());
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> stop() async {
    await _player?.stop();
    messenger.currentState?.hideCurrentMaterialBanner();
  }

  static void _show(String title, String body) {
    final m = messenger.currentState;
    if (m == null) return;
    m.hideCurrentMaterialBanner();
    m.showMaterialBanner(MaterialBanner(
      backgroundColor: const Color(0xFF0E5A32),
      leading: const Icon(Icons.campaign_rounded, color: Colors.white),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17)),
        if (body.isNotEmpty) Text(body, style: const TextStyle(color: Color(0xDDFFFFFF))),
      ]),
      actions: [
        TextButton(
          key: const Key('desktopAdhanStop'),
          onPressed: stop,
          child: const Text('إيقاف', style: TextStyle(color: Color(0xFFF3D98A), fontWeight: FontWeight.w900)),
        ),
      ],
    ));
  }
}
