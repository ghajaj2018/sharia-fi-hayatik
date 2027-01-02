// أمر المالك (٢ يناير ٢٠٢٧ ١١:١٣ ص، من مراجعة النواقص): «حفظ بياناتي ونقلها لجهاز جديد»
// كل ما يحفظه المستخدم في التطبيق (المفضلة، والعلامات، والختمة، والتحفيظ، والمنبّهات، والإعدادات) في رمز واحد:
// يُنسخ ويُرسل إلى النفس (واتساب أو البريد)، أو يُحفظ ملفاً؛ ثم يُلصق في الجهاز الجديد فتعود البيانات كما هي.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../logic/adhan.dart';
import '../logic/native.dart';
import '../state.dart';
import '../widgets.dart';
import 'tools.dart' show currentPlace;

class Backup {
  static const prefix = 'SFH-BACKUP-1:';

  /// مفاتيح لا تُنقل: حالة الجدولة في هذا الجهاز وحده
  static bool _skip(String k) => k == 'sched_sig' || k == 'sched_pending' || k.startsWith('cache_') || k.startsWith('flutter.');

  static String export(SharedPreferences p) {
    final m = <String, Object?>{};
    for (final k in p.getKeys()) {
      if (_skip(k)) continue;
      final v = p.get(k);
      m[k] = v is List ? {'l': v.map((e) => '$e').toList()} : v;
    }
    final z = gzip.encode(utf8.encode(jsonEncode({'v': 1, 'at': DateTime.now().toIso8601String(), 'prefs': m})));
    return '$prefix${base64Encode(z)}';
  }

  /// يعيد عدد ما استُرجع، أو يرمي خطأ إن لم يكن الرمز رمز نسخة صحيحاً
  static Future<int> restore(SharedPreferences p, String code) async {
    final t = code.trim();
    final i = t.indexOf(prefix);
    if (i < 0) throw const FormatException('ليس رمز نسخة من التطبيق');
    final raw = t.substring(i + prefix.length).replaceAll(RegExp(r'\s'), '');
    final j = jsonDecode(utf8.decode(gzip.decode(base64Decode(raw)))) as Map<String, dynamic>;
    final m = (j['prefs'] as Map).cast<String, Object?>();
    var n = 0;
    for (final e in m.entries) {
      if (_skip(e.key)) continue;
      final v = e.value;
      if (v is bool) {
        await p.setBool(e.key, v);
      } else if (v is int) {
        await p.setInt(e.key, v);
      } else if (v is double) {
        await p.setDouble(e.key, v);
      } else if (v is String) {
        await p.setString(e.key, v);
      } else if (v is Map && v['l'] is List) {
        await p.setStringList(e.key, [for (final x in v['l'] as List) '$x']);
      } else {
        continue;
      }
      n++;
    }
    await p.remove('sched_sig'); // تُرتَّب المنبّهات من جديد بإعدادات المستخدم
    return n;
  }
}

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});
  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  final _in = TextEditingController();
  String? _msg;

  @override
  void dispose() {
    _in.dispose();
    super.dispose();
  }

  void _say(String m) => setState(() => _msg = m);

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = s.prefs;
    return AppPage(title: 'نقل بياناتي إلى جهاز جديد', icon: Icons.sync_alt_rounded, children: [
      LabeledCard(
        label: '١. في الجهاز القديم',
        tone: Tone.green,
        icon: Icons.upload_rounded,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('المفضلة، والعلامات، والختمة، والتحفيظ، والمنبّهات، والإعدادات في رمز واحد. أرسله إلى نفسك (واتساب أو البريد) أو احفظه ملفاً.', style: TextStyle(height: 1.6)),
          const SizedBox(height: 8),
          FilledButton.icon(
            key: const Key('backupCopy'),
            icon: Icon(Platform.isAndroid ? Icons.share_rounded : Icons.copy_rounded),
            label: Text(Platform.isAndroid ? 'أرسل رمز بياناتي' : 'انسخ رمز بياناتي'),
            onPressed: () async {
              final code = Backup.export(p);
              if (Platform.isAndroid && await NativeBridge.shareText(code)) return;
              await Clipboard.setData(ClipboardData(text: code));
              _say('نُسخ رمز بياناتك. الصقه في رسالة إلى نفسك، ثم في الجهاز الجديد.');
            },
          ),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            key: const Key('backupFile'),
            icon: const Icon(Icons.save_alt_rounded),
            label: const Text('احفظ رمز بياناتي ملفاً'),
            onPressed: () async {
              try {
                final dir = Platform.isAndroid ? await getExternalStorageDirectory() ?? await getApplicationDocumentsDirectory() : (await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory());
                final d = DateTime.now();
                final f = File('${dir.path}/بيانات-الشريعة-في-حياتك-${d.year}-${d.month}-${d.day}.txt');
                await f.writeAsString(Backup.export(p));
                _say('حُفظ الملف: ${f.path}');
              } catch (e) {
                _say('تعذّر حفظ الملف، استعمل «انسخ رمز بياناتي».');
              }
            },
          ),
        ]),
      ),
      LabeledCard(
        label: '٢. في الجهاز الجديد',
        tone: Tone.gold,
        icon: Icons.download_rounded,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('انسخ الرمز من رسالتك، والصقه هنا، ثم اضغط «استرجع بياناتي».', style: TextStyle(height: 1.6)),
          const SizedBox(height: 8),
          TextField(
            key: const Key('backupInput'),
            controller: _in,
            maxLines: 3,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              hintText: 'الصق الرمز هنا',
              suffixIcon: IconButton(
                tooltip: 'لصق',
                icon: const Icon(Icons.content_paste_rounded),
                onPressed: () async {
                  final c = await Clipboard.getData(Clipboard.kTextPlain);
                  if (c?.text != null) _in.text = c!.text!;
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            key: const Key('backupRestore'),
            icon: const Icon(Icons.restore_rounded),
            label: const Text('استرجع بياناتي'),
            onPressed: () async {
              if (_in.text.trim().isEmpty) return _say('الصق الرمز أولاً.');
              try {
                final n = await Backup.restore(p, _in.text);
                await Adhan.reschedule(p, currentPlace(s));
                if (!context.mounted) return;
                // يُغلق التطبيق ليُفتح ببياناته المسترجعة (فلا تكتب الذاكرة القديمة فوقها)
                await showDialog<void>(
                  context: context,
                  barrierDismissible: false,
                  builder: (c) => AlertDialog(
                    title: const Text('عادت بياناتك'),
                    content: Text('استُرجع ${'$n'} عنصراً. سيُغلق التطبيق الآن، فافتحه من جديد ليظهر كل شيء.'),
                    actions: [FilledButton(key: const Key('backupClose'), onPressed: () => exit(0), child: const Text('أغلق التطبيق'))],
                  ),
                );
              } catch (_) {
                _say('هذا ليس رمز بيانات من التطبيق، أو نُسخ ناقصاً.');
              }
            },
          ),
        ]),
      ),
      if (_msg != null)
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(_msg!, key: const Key('backupMsg'), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF0E5A32))),
        ),
    ]);
  }
}
