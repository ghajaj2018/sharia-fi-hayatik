import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import '../logic/mushaf.dart';

/// مقاطع تفسير الشيخ وحيد بالي لكل سورة، في ملف data/tafsir_videos.json على GitHub:
/// تُضاف السورة هناك فيظهر زرها في التطبيق دون تحديثه. المفتاح رقم السورة.
class TafsirVideos {
  static const url = 'https://raw.githubusercontent.com/ghajaj2018/sharia-fi-hayatik/main/data/tafsir_videos.json';
  static Map<int, String> _m = {};
  static bool _loaded = false;

  static Future<Map<int, String>> load() async {
    if (_loaded) return _m;
    try {
      final r = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 10));
      if (r.statusCode == 200) {
        final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
        _m = {
          for (final e in j.entries)
            if (int.tryParse(e.key) != null && e.value is Map && (e.value['video'] ?? '') != '') int.parse(e.key): e.value['video'] as String
        };
        _loaded = true;
      }
    } catch (_) {}
    return _m;
  }

  /// السور التي تظهر في صفحة المصحف [page] (قد تكون أكثر من سورة في جزء عمّ).
  static List<int> surahsOnPage(int page) => [
        for (var s = 1; s <= 114; s++)
          if (startPageOf(s) <= page && page <= (s < 114 ? startPageOf(s + 1) : 604)) s
      ];

  static Future<void> open(String video) => launchUrl(Uri.parse(video), mode: LaunchMode.externalApplication);
}

/// زر «تفسير الشيخ وحيد بالي» لسورة واحدة، يظهر فقط إن وُجد لها مقطع.
class TafsirVideoButton extends StatelessWidget {
  final String video;
  final bool ar;
  const TafsirVideoButton({super.key, required this.video, required this.ar});
  @override
  Widget build(BuildContext context) => FilledButton.icon(
        onPressed: () => TafsirVideos.open(video),
        icon: const Icon(Icons.ondemand_video),
        label: Text(ar ? 'تفسير الشيخ وحيد بالي (فيديو)' : 'Tafsir by Sheikh Waheed Bali (video)'),
      );
}
