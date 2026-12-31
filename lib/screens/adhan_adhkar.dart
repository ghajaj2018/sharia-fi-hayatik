import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../config.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import '../logic/adhan.dart';
import '../logic/native.dart';
import '../logic/downloads.dart';
import 'downloads.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../widgets.dart';
import 'tasbih.dart';
import 'tools.dart' show currentPlace, PlacePicker, fmtHour;

// ========== الأذان ==========

/// صفحة الأذان: اختيار المؤذن والاستماع إليه، وتشغيل الأذان عند دخول وقت كل صلاة.
class AdhanScreen extends StatefulWidget {
  const AdhanScreen({super.key});
  @override
  State<AdhanScreen> createState() => _AdhanScreenState();
}

class _AdhanScreenState extends State<AdhanScreen> {
  final _player = AudioPlayer();
  String? _playing;
  bool _loading = false;
  int? _pending, _prePending, _widgets;
  bool _exact = true, _dnd = false;
  String? _lastPlace;

  @override
  void initState() {
    super.initState();
    _player.playerStateStream.listen((st) {
      if (st.processingState == ProcessingState.completed && mounted) setState(() => _playing = null);
    });
    _refresh();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final n = await Adhan.pendingCount();
    final e = await Adhan.exactAllowed();
    final pre = await Adhan.prePendingCount();
    final dnd = await NativeBridge.hasDnd();
    final w = await NativeBridge.widgetCount();
    if (mounted) setState(() => (_pending = n, _exact = e, _prePending = pre, _dnd = dnd, _widgets = w));
  }

  Future<void> _preview(Muezzin m) async {
    if (_playing == m.id) {
      await _player.stop();
      setState(() => _playing = null);
      return;
    }
    setState(() => (_playing = m.id, _loading = true));
    try {
      await _player.setAudioSource(AudioSource.uri(Uri.parse('android.resource://org.waqf.sharia_fi_hayatik/raw/${m.sound}')));
      if (mounted) setState(() => _loading = false);
      await _player.play();
    } catch (_) {
      if (mounted) {
        setState(() => (_playing = null, _loading = false));
        toast(context, 'تعذّر تشغيل الصوت على هذا الجهاز');
      }
    }
  }

  Future<void> _apply() async {
    final s = AppScope.of(context);
    await Adhan.reschedule(s.prefs, currentPlace(s));
    await _refresh();
  }

  Future<void> _toggle(bool v) async {
    final s = AppScope.of(context);
    if (v) {
      final ok = await Adhan.requestPermissions();
      if (!ok && mounted) toast(context, 'لم يُسمح بالتنبيهات: فعّلها من إعدادات الهاتف ليعمل الأذان');
    }
    await s.prefs.setBool('adhan_on', v);
    await _apply();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = s.prefs;
    final on = Adhan.enabled(p);
    final main = Adhan.muezzin(p), fajr = Adhan.fajrMuezzin(p);
    final place = currentPlace(s);
    if (_lastPlace != null && _lastPlace != place.name) {
      // تغيّر الموقع: يُعاد ترتيب الأذان (في main) ثم نحدّث العدد
      Future<void>.delayed(const Duration(milliseconds: 800), _refresh);
    }
    _lastPlace = place.name;
    Widget group(String title, String g) => LabeledCard(
          icon: g == 'sa' ? Icons.mosque_rounded : Icons.account_balance_rounded,
          accent: g == 'sa' ? SectionColors.tafsir : SectionColors.message,
          label: title,
          child: Column(children: [
            for (final m in muezzins.where((x) => x.group == g))
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: IconButton.filledTonal(
                  tooltip: _playing == m.id ? 'إيقاف' : 'استمع',
                  onPressed: Adhan.supported ? () => _preview(m) : null,
                  icon: _playing == m.id && _loading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : Icon(_playing == m.id ? Icons.stop_rounded : Icons.play_arrow_rounded),
                ),
                title: Text(m.ar, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(m.place),
                trailing: (m.fajr ? fajr.id == m.id : main.id == m.id)
                    ? const Icon(Icons.check_circle_rounded, color: Color(0xFF1B6B3F))
                    : TextButton(
                        onPressed: () async {
                          await p.setString(m.fajr ? 'adhan_fm' : 'adhan_m', m.id);
                          setState(() {});
                          await _apply();
                        },
                        child: Text(m.fajr ? 'للفجر' : 'اختيار'),
                      ),
              ),
          ]),
        );

    return AppPage(title: 'الأذان', icon: Icons.campaign_rounded, subtitle: 'أصوات مؤذني الحرمين والسعودية ومصر', children: [
      if (!Adhan.supported)
        const LabeledCard(label: 'ملاحظة', tone: Tone.gold, child: Text('الأذان عند دخول الوقت والاستماع إلى المؤذنين متاحان في تطبيق الهاتف (أندرويد).')),
      LabeledCard(
        icon: Icons.notifications_active_rounded,
        accent: SectionColors.apply,
        tone: Tone.green,
        label: 'الأذان عند دخول وقت الصلاة',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: on,
            onChanged: Adhan.supported ? _toggle : null,
            title: Text(on ? 'مفعّل' : 'متوقف', style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text('حسب توقيت ${place.name}'),
          ),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final k in Adhan.prayers)
              FilterChip(
                label: Text(Adhan.prayerAr[k]!),
                selected: Adhan.prayerOn(p, k),
                onSelected: on
                    ? (v) async {
                        await p.setBool('adhan_$k', v);
                        setState(() {});
                        await _apply();
                      }
                    : null,
              ),
          ]),
          const SizedBox(height: 8),
          Text('مؤذن الصلوات: ${main.ar}', style: const TextStyle(fontWeight: FontWeight.w700)),
          Text('مؤذن الفجر: ${fajr.ar}', style: const TextStyle(fontWeight: FontWeight.w700)),
          if (on && _pending != null) Text('رُتّب ${digits(_pending!, true)} أذاناً للأيام السبعة القادمة ✓', style: TextStyle(color: Theme.of(context).hintColor)),
          if (on && !_exact)
            TextButton.icon(
              onPressed: () async {
                await Adhan.requestPermissions();
                await _apply();
              },
              icon: const Icon(Icons.alarm_on_rounded),
              label: const Text('اسمح بالمواعيد الدقيقة حتى يُرفع الأذان في وقته تماماً'),
            ),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 6, children: [
            FilledButton.icon(
              onPressed: Adhan.supported
                  ? () async {
                      await Adhan.requestPermissions();
                      await Adhan.test(main);
                    }
                  : null,
              icon: const Icon(Icons.campaign_rounded),
              label: const Text('تجربة الأذان الآن'),
            ),
            OutlinedButton.icon(onPressed: Adhan.supported ? Adhan.stop : null, icon: const Icon(Icons.volume_off_rounded), label: const Text('إيقاف الأذان')),
          ]),
        ]),
      ),
      // أمر المالك (١٥ ديسمبر ٤:٤١ م): خيارات مثل تطبيق «صلاتك»
      // أمر المالك (٢٨ ديسمبر ٨:٠٩ م، والصورة المعتمدة ٨:١١ م): «راجع مرة اخرى تنبيهات الاذان واجعلها مثل هذا في قائمة،
      // يمكن للمستخدم خاصية اغلاقها او فتحها، عند قلب او تحريك الهاتف يتوقف الاذان»
      LabeledCard(
        icon: Icons.tune_rounded,
        accent: SectionColors.apply,
        tone: Tone.green,
        label: 'الأذان والتنبيهات',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: Adhan.ongoingOn(p),
            onChanged: Adhan.supported
                ? (v) async {
                    await Adhan.requestPermissions();
                    await p.setBool('next_on', v);
                    setState(() {});
                    await _apply();
                  }
                : null,
            title: const Text('الإشعار المستمر', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('الصلاة القادمة ووقتها في شريط الإشعارات دائماً'),
          ),
          const Divider(height: 1),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: NativeBridge.silentOn(p),
            onChanged: NativeBridge.supported
                ? (v) async {
                    await p.setBool('silent_on', v);
                    setState(() {});
                    if (v && !await NativeBridge.hasDnd()) await NativeBridge.openDnd();
                    await _apply();
                  }
                : null,
            title: const Text('التحويل إلى الصامت بعد الأذان', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('يصير الهاتف صامتاً بعد الأذان مدةً تختارها في «الصامت بعد الأذان» ثم يعود'),
          ),
          const Divider(height: 1),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: Adhan.inSilent(p),
            onChanged: Adhan.supported
                ? (v) async {
                    await p.setBool('adhan_in_silent', v);
                    setState(() {});
                    await _apply();
                  }
                : null,
            title: const Text('الأذان في الوضع الصامت', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text(Adhan.inSilent(p)
                ? 'يُرفع الأذان وإن كان الهاتف صامتاً (بصوت المنبّه)'
                : 'إذا كان الهاتف صامتاً لم يُسمع الأذان (بصوت الإشعارات)'),
          ),
          const Divider(height: 1),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: Adhan.remInSilent(p),
            onChanged: Adhan.supported
                ? (v) async {
                    await p.setBool('rem_silent', v);
                    setState(() {});
                    await _apply();
                  }
                : null,
            title: const Text('التنبيهات والتذكير في الوضع الصامت', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('تُسمع التنبيهات المنطوقة والأذكار وإن كان الهاتف صامتاً'),
          ),
          const Divider(height: 1),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: Adhan.vibrate(p),
            onChanged: Adhan.supported
                ? (v) async {
                    await p.setBool('adhan_vib', v);
                    setState(() {});
                    await _apply();
                  }
                : null,
            title: const Text('اهتزاز مع الأذان', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('يهتزّ الهاتف عند رفع الأذان'),
          ),
          const Divider(height: 1),
          // أمر المالك (١٧ ديسمبر ٧:٣٩ ص): «مازال الصوت في الاذان منخفض جدا»
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.volume_up_rounded),
            title: Text('مستوى صوت الأذان: ${Adhan.level(p) == 0 ? 'كصوت الهاتف' : '${digits(Adhan.level(p), true)}٪'}', style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('يُرفع صوت الهاتف إلى هذا المستوى أثناء الأذان، ثم يعود كما كان. وزرّا الصوت يرفعانه ويخفضانه أثناء الأذان.'),
          ),
          Slider(
            value: Adhan.level(p).toDouble(),
            min: 0,
            max: 100,
            divisions: 10,
            label: Adhan.level(p) == 0 ? 'كصوت الهاتف' : '${digits(Adhan.level(p), true)}٪',
            onChanged: Adhan.supported ? (v) {
                    p.setInt('adhan_level', v.round());
                    setState(() {});
                  } : null,
            onChangeEnd: Adhan.supported ? (_) => _apply() : null,
          ),
          const Divider(height: 1),
          // طلب الشيخ وحيد (٢٥ ديسمبر ٨:٢٨ ص): التنبيهات تُقال بالصوت
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: Adhan.sayOn(p),
            onChanged: Adhan.supported
                ? (v) async {
                    await p.setBool('say_on', v);
                    setState(() {});
                    await _apply();
                  }
                : null,
            title: const Text('رنّة الشيخ وحيد مع التنبيهات', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('بدل الناطق الآلي: رنّة من رنّات الشيخ وحيد مع تنبيهات الشروق والضحى وآخر ساعة الجمعة والورد والكهف والملك والتحفيظ والأذكار، وقيام الليل برنّته'),
          ),
          // أمر المالك (٣١ ديسمبر ٨:٤٦ ص): «نزل التنبيهات اللي ارسلها الشيخ وحيد بدلا منه»
          if (Adhan.sayOn(p))
            Row(children: [
              const Icon(Icons.music_note_rounded, color: Color(0xFF0E5A32)),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButton<String>(
                  key: const Key('alertRing'),
                  isExpanded: true,
                  value: Adhan.alertRingId(p),
                  items: [for (final m in Adhan.waheedRings) DropdownMenuItem(value: m.id, child: Text(m.ar))],
                  onChanged: (v) async {
                    if (v == null) return;
                    await p.setString('alert_ring', v);
                    setState(() {});
                    await _apply();
                  },
                ),
              ),
              IconButton(
                tooltip: 'استمع للرنّة',
                icon: const Icon(Icons.play_circle_fill_rounded, color: Color(0xFF0E5A32)),
                onPressed: () => Adhan.testWake(p, 'fajr', Adhan.alertRing(p)),
              ),
            ]),
          const Divider(height: 1),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: Adhan.screenWakeOn(p),
            onChanged: Adhan.supported
                ? (v) async {
                    await p.setBool('adhan_wake', v);
                    setState(() {});
                    await _apply();
                  }
                : null,
            title: const Text('تشغيل الشاشة أثناء الأذان', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('تضيء الشاشة عند الأذان، ويتوقف الأذان بالضغط على زر الطاقة'),
          ),
          const Divider(height: 1),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: Adhan.flipStop(p),
            onChanged: Adhan.supported
                ? (v) async {
                    await p.setBool('adhan_flip', v);
                    setState(() {});
                    await _apply();
                  }
                : null,
            title: const Text('إيقاف الأذان عند قلب الهاتف', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('اقلب الهاتف على وجهه فيتوقف الأذان'),
          ),
          const Divider(height: 1),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: Adhan.shakeStop(p),
            onChanged: Adhan.supported
                ? (v) async {
                    await p.setBool('adhan_shake', v);
                    setState(() {});
                    await _apply();
                  }
                : null,
            title: const Text('إيقاف الأذان عند تحريك الهاتف', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('حرّك الهاتف أو هزّه فيتوقف الأذان'),
          ),
        ]),
      ),
      const PlacePicker(),
      _BeforeAfter(dnd: _dnd, prePending: _prePending, widgets: _widgets, apply: _apply, refresh: _refresh),
      group('الحرمان الشريفان والسعودية', 'sa'),
      group('مصر', 'eg'),
      Text('تسجيلات الأذان من مجموعات عامة على الإنترنت، والأسماء كما وردت فيها. ولإيقاف الأذان وقت رفعه: اسحب التنبيه أو اضغط «إيقاف الأذان».',
          style: TextStyle(fontSize: 12.5, color: Theme.of(context).hintColor)),
    ]);
  }
}

// ========== الأذكار والأدعية ==========

class Dhikr {
  final int id, count;
  final String text, audio;
  /// تنبيه قصير تحت الذكر (مثل فتوى الشيخ وحيد بالي في البسملة قبل آية الكرسي).
  final String? note;
  const Dhikr(this.id, this.text, this.count, this.audio, [this.note]);
}

class DhikrCategory {
  final int id;
  final String title, audio;
  final List<Dhikr> items;
  const DhikrCategory(this.id, this.title, this.audio, this.items);
}

/// «حصن المسلم» للشيخ سعيد بن علي بن وهف القحطاني، بصوت الشيخ حمد الدريهم.
/// النص في assets/data/adhkar.json (من مشروع rn0x/Adhkar-json)، والصوت يُشغَّل من المشروع نفسه.
class Adhkar {
  static const audioBase = Flavor.adhkarBase;
  static List<DhikrCategory>? _all;

  static List<DhikrCategory> parse(String body) => [
        for (final c in jsonDecode(body) as List)
          DhikrCategory(c['id'] as int, (c['category'] as String).trim(), '$audioBase${c['audio']}', [
            for (final x in c['array'] as List) Dhikr(x['id'] as int, (x['text'] as String).trim(), (x['count'] as num).toInt(), '$audioBase${x['audio']}', x['note'] as String?),
          ]),
      ];

  static Future<List<DhikrCategory>> load() async => _all ??= parse(await rootBundle.loadString('assets/data/adhkar.json'));

  /// الأذكار اليومية في أعلى الصفحة
  static const daily = <(int, IconData, String)>[
    (1, Icons.wb_twilight_rounded, 'أذكار الصباح والمساء'),
    (27, Icons.mosque_rounded, 'الأذكار بعد السلام من الصلاة'),
    (2, Icons.bedtime_rounded, 'أذكار النوم'),
    (3, Icons.alarm_rounded, 'أذكار الاستيقاظ'),
    (13, Icons.campaign_rounded, 'أذكار الأذان'),
    (34, Icons.healing_rounded, 'دعاء الهم والحزن'),
  ];
}

class AdhkarScreen extends StatefulWidget {
  const AdhkarScreen({super.key});
  @override
  State<AdhkarScreen> createState() => _AdhkarScreenState();
}

class _AdhkarScreenState extends State<AdhkarScreen> {
  String _q = '';
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<DhikrCategory>>(
      future: Adhkar.load(),
      builder: (context, snap) {
        final all = snap.data ?? const <DhikrCategory>[];
        final q = normalizeArabic(_q.trim());
        final list = q.isEmpty ? all : all.where((c) => normalizeArabic(c.title).contains(q) || c.items.any((x) => normalizeArabic(x.text).contains(q))).toList();
        return AppPage(title: 'الأذكار والأدعية', icon: Icons.wb_twilight_rounded, subtitle: 'من «حصن المسلم» – نصاً وصوتاً', children: [
          if (snap.connectionState != ConnectionState.done)
            const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))
          else ...[
            FilledButton.icon(
              onPressed: () => go(context, const TasbihScreen()),
              icon: const Icon(Icons.touch_app_rounded),
              label: const Text('المسبحة الإلكترونية'),
            ),
            const SizedBox(height: 10),
            if (q.isEmpty)
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.05,
                children: [
                  for (final (id, icon, label) in Adhkar.daily)
                    if (all.any((c) => c.id == id))
                      Material(
                        color: const Color(0x140E5A32),
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => go(context, AdhkarCategoryScreen(cat: all.firstWhere((c) => c.id == id))),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                              CircleAvatar(radius: 22, backgroundColor: SectionColors.tafsir, child: Icon(icon, color: Colors.white, size: 24)),
                              const SizedBox(height: 6),
                              Text(label, textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, height: 1.3)),
                            ]),
                          ),
                        ),
                      ),
                ],
              ),
            const SizedBox(height: 10),
            if (Downloads.supported)
              OutlinedButton.icon(
                onPressed: () => go(context, const DownloadsScreen()),
                icon: const Icon(Icons.download_for_offline_rounded),
                label: const Text('تحميل الصوت للاستماع دون إنترنت'),
              ),
            const SizedBox(height: 12),
            TextField(
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'ابحث في الأذكار والأدعية…', border: OutlineInputBorder()),
              onChanged: (v) => setState(() => _q = v),
            ),
            const SizedBox(height: 10),
            for (final c in list)
              ItemRow(
                badge: digits(c.id, true),
                title: c.title,
                subtitle: '${digits(c.items.length, true)} ${c.items.length > 10 || c.items.length < 3 ? 'ذكر' : 'أذكار'}',
                onTap: () => go(context, AdhkarCategoryScreen(cat: c)),
              ),
            const SizedBox(height: 8),
            Text('المصدر: كتاب «حصن المسلم من أذكار الكتاب والسنة» للشيخ سعيد بن علي بن وهف القحطاني رحمه الله، والقراءة الصوتية للشيخ حمد الدريهم.',
                style: TextStyle(fontSize: 12.5, color: Theme.of(context).hintColor)),
          ],
        ]);
      },
    );
  }
}

class AdhkarCategoryScreen extends StatefulWidget {
  final DhikrCategory cat;
  const AdhkarCategoryScreen({super.key, required this.cat});
  @override
  State<AdhkarCategoryScreen> createState() => _AdhkarCategoryScreenState();
}

class _AdhkarCategoryScreenState extends State<AdhkarCategoryScreen> {
  final _player = AudioPlayer();
  late final List<int> _left = [for (final x in widget.cat.items) x.count];
  String? _playing;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _player.playerStateStream.listen((st) {
      if (st.processingState == ProcessingState.completed && mounted) setState(() => _playing = null);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _play(String url) async {
    if (_playing == url) {
      await _player.stop();
      setState(() => _playing = null);
      return;
    }
    setState(() => (_playing = url, _loading = true));
    try {
      // من الجهاز إن حُمّل، وإلا من «ملفات البيانات» ثم الرابط الأصلي
      final local = await adhkarSource(url);
      final tries = local.isScheme('file') ? [local] : [for (final m in Flavor.mirrors(url)) Uri.parse(m)];
      Object? err;
      var ok = false;
      for (final u in tries) {
        try {
          await _player.setAudioSource(AudioSource.uri(u));
          ok = true;
          break;
        } catch (e) {
          err = e;
        }
      }
      if (!ok) throw err ?? StateError('audio');
      if (mounted) setState(() => _loading = false);
      await _player.play();
    } catch (_) {
      if (mounted) {
        setState(() => (_playing = null, _loading = false));
        toast(context, kIsWeb ? 'الصوت متاح في تطبيق الهاتف' : 'تعذّر تشغيل الصوت: تأكد من الاتصال بالإنترنت');
      }
    }
  }

  Widget _playBtn(String url, {String? label}) {
    final on = _playing == url;
    final icon = on && _loading
        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
        : Icon(on ? Icons.stop_rounded : Icons.volume_up_rounded);
    return label == null
        ? IconButton.filledTonal(tooltip: on ? 'إيقاف' : 'استمع', onPressed: () => _play(url), icon: icon)
        : FilledButton.icon(onPressed: () => _play(url), icon: icon, label: Text(on ? 'إيقاف' : label));
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.cat;
    final done = _left.where((x) => x == 0).length;
    return AppPage(title: c.title, icon: Icons.auto_awesome_rounded, subtitle: 'أنجزت ${digits(done, true)} من ${digits(c.items.length, true)} – اضغط على الذكر بعد قوله ليُعدّ', children: [
      Align(alignment: AlignmentDirectional.centerStart, child: _playBtn(c.audio, label: 'استمع للأذكار كلها')),
      const SizedBox(height: 10),
      for (var i = 0; i < c.items.length; i++)
        Card(
          color: _left[i] == 0 ? const Color(0x1A1B6B3F) : null,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() {
              if (_left[i] > 0) {
                _left[i]--;
                if (_left[i] == 0) HapticFeedback.mediumImpact();
              }
            }),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(c.items[i].text, textDirection: TextDirection.rtl, style: TextStyle(fontSize: 18.5, height: 2, color: SectionColors.text(context, const Color(0xFF14301F)))),
                if (c.items[i].note != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(c.items[i].note!, textDirection: TextDirection.rtl, style: TextStyle(fontSize: 13.5, height: 1.6, color: Theme.of(context).hintColor, fontWeight: FontWeight.w600)),
                  ),
                const SizedBox(height: 8),
                Row(children: [
                  _playBtn(c.items[i].audio),
                  const Spacer(),
                  if (_left[i] == 0)
                    const Row(children: [Icon(Icons.check_circle_rounded, color: Color(0xFF1B6B3F)), SizedBox(width: 4), Text('تمّ', style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF1B6B3F)))])
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(color: SectionColors.message, borderRadius: BorderRadius.circular(20)),
                      child: Text(
                        c.items[i].count == 1 ? 'مرة واحدة' : 'باقٍ ${digits(_left[i], true)} من ${digits(c.items[i].count, true)}',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                      ),
                    ),
                  IconButton(
                    tooltip: 'إعادة العدّ',
                    onPressed: () => setState(() => _left[i] = c.items[i].count),
                    icon: const Icon(Icons.replay_rounded, size: 20),
                  ),
                ]),
              ]),
            ),
          ),
        ),
    ]);
  }
}

/// قبل الأذان وبعده (أوامر المالك ٣ ديسمبر): التنبيه قبل الأذان، والصامت بعده، ومصغّرة المواقيت.
class _BeforeAfter extends StatefulWidget {
  final bool dnd;
  final int? prePending, widgets;
  final Future<void> Function() apply, refresh;
  const _BeforeAfter({required this.dnd, required this.prePending, required this.widgets, required this.apply, required this.refresh});
  @override
  State<_BeforeAfter> createState() => _BeforeAfterState();
}

class _BeforeAfterState extends State<_BeforeAfter> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // بعد العودة من إعدادات «عدم الإزعاج» أو من وضع المصغّرة: نحدّث الحالة
  @override
  void didChangeAppLifecycleState(AppLifecycleState st) {
    if (st == AppLifecycleState.resumed) widget.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = s.prefs;
    final hint = Theme.of(context).hintColor;
    final preOn = Adhan.preOn(p), preMin = Adhan.preMinutes(p);
    final silOn = NativeBridge.silentOn(p), silMin = NativeBridge.silentMinutes(p);
    String mins(int m) => m >= 60 && m % 60 == 0 ? (m == 60 ? 'ساعة' : m == 120 ? 'ساعتان' : '${digits(m ~/ 60, true)} ساعات') : (m == 90 ? 'ساعة ونصف' : '${digits(m, true)} دقيقة');
    Widget chips(List<int> opts, int cur, bool enabled, Future<void> Function(int) set) => Wrap(spacing: 6, runSpacing: 6, children: [
          for (final m in opts) ChoiceChip(label: Text(mins(m)), selected: cur == m, onSelected: enabled ? (_) => set(m) : null),
        ]);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LabeledCard(
        icon: Icons.volume_off_rounded,
        accent: SectionColors.message,
        titleColor: SectionColors.heading,
        label: 'الصامت بعد الأذان',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: silOn,
            onChanged: NativeBridge.supported
                ? (v) async {
                    await p.setBool('silent_on', v);
                    setState(() {});
                    if (v && !widget.dnd) await NativeBridge.openDnd();
                    await widget.apply();
                  }
                : null,
            title: Text(silOn ? 'يتحوّل الهاتف إلى الصامت ${mins(silMin)} بعد الأذان' : 'متوقف', style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('يبدأ بعد انتهاء الأذان، ثم يعود الهاتف إلى وضعه السابق تلقائياً'),
          ),
          chips(const [15, 30, 45, 60, 90, 120], silMin, silOn, (m) async {
            await p.setInt('silent_min', m);
            setState(() {});
            await widget.apply();
          }),
          const SizedBox(height: 8),
          if (silOn && !widget.dnd)
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: const Color(0x14B3261E), borderRadius: BorderRadius.circular(12)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Text('يحتاج التطبيق إذناً مرة واحدة ليجعل الهاتف صامتاً: اضغط الزر، ثم اختر «تطبيق الشريعة في حياتك» وفعّل «السماح بالوصول إلى عدم الإزعاج».',
                    style: TextStyle(height: 1.7)),
                const SizedBox(height: 6),
                FilledButton.icon(onPressed: NativeBridge.openDnd, icon: const Icon(Icons.do_not_disturb_on_rounded), label: const Text('اسمح بالتحكم في الصامت')),
              ]),
            ),
          if (silOn && widget.dnd) Text('الإذن ممنوح ✓', style: TextStyle(color: hint)),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            onPressed: NativeBridge.supported
                ? () async {
                    final ok = await NativeBridge.silentNow(1);
                    if (!context.mounted) return;
                    if (!ok) {
                      toast(context, 'اسمح أولاً بالتحكم في الصامت من الزر أعلاه');
                      await NativeBridge.openDnd();
                    } else {
                      toast(context, 'صار الهاتف صامتاً، ويعود صوته بعد دقيقة');
                    }
                  }
                : null,
            icon: const Icon(Icons.timer_rounded),
            label: const Text('جرّب الصامت لمدة دقيقة'),
          ),
        ]),
      ),
      // أمر المالك (١٦ ديسمبر ١٠:٥٣ ص): «تنبيه الأذان يضاف في هذه القائمة» ← التنبيهات معاً: قبل الأذان، الشروق، قيام الليل، الجمعة
      LabeledCard(
        icon: Icons.alarm_rounded,
        accent: SectionColors.tafsir,
        titleColor: SectionColors.heading,
        label: 'التنبيه قبل الأذان',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: preOn,
            onChanged: Adhan.supported
                ? (v) async {
                    if (v) await Adhan.requestPermissions();
                    await p.setBool('pre_on', v);
                    setState(() {});
                    await widget.apply();
                  }
                : null,
            title: Text(preOn ? 'تنبيه قبل الأذان بـ${mins(preMin)}' : 'متوقف', style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('يذكّرك بالاستعداد للصلاة قبل دخول وقتها'),
          ),
          chips(const [5, 10, 15, 20, 30], preMin, preOn, (m) async {
            await p.setInt('pre_min', m);
            setState(() {});
            await widget.apply();
          }),
          if (preOn && (widget.prePending ?? 0) > 0) Padding(padding: const EdgeInsets.only(top: 6), child: Text('رُتّب ${digits(widget.prePending!, true)} تنبيهاً للأيام السبعة القادمة ✓', style: TextStyle(color: hint))),
        ]),
      ),
      // أمر المالك (١٦ ديسمبر ٦:٤٧ ص): «اريد التنبيه عند الشروق»
      LabeledCard(
        icon: Icons.wb_twilight_rounded,
        accent: SectionColors.tafsir,
        titleColor: SectionColors.heading,
        label: 'تنبيه الشروق',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: Adhan.sunriseOn(p),
            onChanged: Adhan.supported
                ? (v) async {
                    if (v) await Adhan.requestPermissions();
                    await p.setBool('sunrise_on', v);
                    setState(() {});
                    await widget.apply();
                  }
                : null,
            title: Text(Adhan.sunriseOn(p) ? 'تنبيه كل يوم عند طلوع الشمس' : 'متوقف', style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('بصوت الإشعار العادي لا بالأذان: انتهاء وقت الفجر، ثم «الآن حان وقت صلاة الضحى» بعده بربع ساعة'),
          ),
          OutlinedButton.icon(onPressed: Adhan.supported ? Adhan.testSunrise : null, icon: const Icon(Icons.play_arrow_rounded), label: const Text('جرّب تنبيه الشروق الآن')),
        ]),
      ),
      // أمر المالك (١٦ ديسمبر ١٠:٤٧ ص): «تنبيه قيام الليل»
      LabeledCard(
        icon: Icons.nightlight_round,
        accent: SectionColors.tafsir,
        titleColor: SectionColors.heading,
        label: 'تنبيه قيام الليل',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: Adhan.qiyamOn(p),
            onChanged: Adhan.supported
                ? (v) async {
                    if (v) await Adhan.requestPermissions();
                    await p.setBool('qiyam_on', v);
                    setState(() {});
                    await widget.apply();
                  }
                : null,
            title: Text(Adhan.qiyamOn(p) ? 'تنبيه كل ليلة لقيام الليل' : 'متوقف', style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('«يَنْزِلُ رَبُّنَا… حِينَ يَبْقَى ثُلُثُ اللَّيْلِ الآخِرُ» متفق عليه'),
          ),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final (m, t) in const [(0, 'أول الثلث الأخير'), (60, 'قبل الفجر بساعة'), (30, 'قبل الفجر بنصف ساعة')])
              ChoiceChip(
                label: Text(t),
                selected: Adhan.qiyamMode(p) == m,
                onSelected: Adhan.qiyamOn(p)
                    ? (_) async {
                        await p.setInt('qiyam_mode', m);
                        setState(() {});
                        await widget.apply();
                      }
                    : null,
              ),
          ]),
          const SizedBox(height: 8),
          OutlinedButton.icon(onPressed: Adhan.supported ? () => Adhan.testQiyam(p) : null, icon: const Icon(Icons.play_arrow_rounded), label: const Text('جرّب تنبيه قيام الليل الآن')),
        ]),
      ),
      LabeledCard(
        icon: Icons.notifications_active_rounded,
        accent: SectionColors.tafsir,
        titleColor: SectionColors.heading,
        label: 'آخر ساعة من يوم الجمعة',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: Adhan.fridayOn(p),
            onChanged: Adhan.supported
                ? (v) async {
                    if (v) await Adhan.requestPermissions();
                    await p.setBool('fri_on', v);
                    setState(() {});
                    await widget.apply();
                  }
                : null,
            title: Text(Adhan.fridayOn(p) ? 'تنبيه كل جمعة قبل المغرب بساعة' : 'متوقف', style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('ساعة يُرجى فيها قبول الدعاء: «فالتمسوها آخر ساعة بعد العصر» رواه أبو داود (١٠٤٨)'),
          ),
          OutlinedButton.icon(onPressed: Adhan.supported ? Adhan.testFriday : null, icon: const Icon(Icons.play_arrow_rounded), label: const Text('جرّب تنبيه الجمعة الآن')),
        ]),
      ),
      // أمر المالك (٩ ديسمبر): «التحكم بالإشعارات»
      LabeledCard(
        icon: Icons.notifications_rounded,
        accent: SectionColors.tafsir,
        titleColor: SectionColors.heading,
        label: 'التحكم بالإشعارات',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final r in Adhan.reminders) ...[
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: Adhan.remOn(p, r.$1),
              onChanged: Adhan.supported
                  ? (v) async {
                      if (v) await Adhan.requestPermissions();
                      await p.setBool('rem_${r.$1}_on', v);
                      setState(() {});
                      await widget.apply();
                    }
                  : null,
              title: Text(r.$2, style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: InkWell(
                onTap: () async {
                  final m = Adhan.remMinute(p, r.$1);
                  final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60));
                  if (t == null) return;
                  await p.setInt('rem_${r.$1}_min', t.hour * 60 + t.minute);
                  setState(() {});
                  await widget.apply();
                },
                child: Text('${r.$4 ? 'يوم الجمعة' : 'يومياً'} | الساعة ${fmtHour(Adhan.remMinute(p, r.$1) / 60, true)} ✎',
                    style: const TextStyle(color: Color(0xFF1565C0), fontWeight: FontWeight.w700)),
              ),
            ),
          ],
          Text('اضغط على الوقت لتغييره.', style: TextStyle(color: hint, fontSize: 13)),
        ]),
      ),
      LabeledCard(
        icon: Icons.widgets_rounded,
        accent: SectionColors.apply,
        titleColor: SectionColors.heading,
        label: 'مواقيت الصلاة على شاشة الهاتف',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('ضع البطاقة الخضراء (مواقيت الصلاة والصلاة القادمة والتاريخ) على شاشة هاتفك الرئيسية لتراها دائماً:', style: TextStyle(height: 1.7)),
          const SizedBox(height: 4),
          for (final (i, t) in const [
            'اضغط ضغطة مطوّلة على مكان فارغ في شاشة الهاتف الرئيسية.',
            'اختر «الأدوات» أو «المصغّرات» (Widgets).',
            'ابحث عن «تطبيق الشريعة في حياتك» واختر «مواقيت الصلاة».',
            'اسحبها إلى المكان الذي تريده أعلى الشاشة، ويمكنك تكبيرها.',
          ].indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text('${digits(i + 1, true)}. $t', style: const TextStyle(height: 1.6)),
            ),
          if ((widget.widgets ?? 0) > 0) Text('البطاقة موضوعة على شاشتك الآن ✓', style: TextStyle(color: hint, fontWeight: FontWeight.w700)),
        ]),
      ),
    ]);
  }
}


/// اختيار صوت التنبيهات المنطوقة من أصوات العربية في الهاتف (أمر المالك ٢٧ ديسمبر ١٢:٠٢ م).
class _VoicePicker extends StatefulWidget {
  const _VoicePicker();
  @override
  State<_VoicePicker> createState() => _VoicePickerState();
}

class _VoicePickerState extends State<_VoicePicker> {
  List<Map> _v = [];
  String _saved = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    NativeBridge.ttsVoices().then((l) {
      if (!mounted) return;
      final all = [for (final x in l ?? const []) Map.from(x as Map)];
      setState(() {
        _saved = (all.where((m) => m.containsKey('saved')).firstOrNull?['saved'] as String?) ?? '';
        // أمر المالك (٢٧ ديسمبر ١٢:٢٣ م): «صوت انثى الغيه نهائيا» — تُعرض أصوات الرجال فقط
        _v = all.where((m) => m.containsKey('name') && m['male'] == true).toList();
        _loading = false;
      });
    });
  }

  String _label(int i) {
    final m = _v[i];
    return 'صوت رجل ${digits(i + 1, true)}${m['net'] == true ? ' (يحتاج الإنترنت)' : ''}';
  }

  Future<void> _pick(String name) async {
    await NativeBridge.ttsSetVoice(name);
    setState(() => _saved = name);
  }

  @override
  Widget build(BuildContext context) {
    const sample = 'الآنَ حانَ وَقْتُ صَلاةِ الظُّهْرِ';
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('صوت التنبيهات', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
          const SizedBox(height: 4),
          const Text('اضغط ▶ لتسمع الصوت، ثم اختره', textAlign: TextAlign.center),
          const SizedBox(height: 8),
          if (_loading) const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator())),
          if (!_loading && _v.isEmpty)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text('لا يوجد في هاتفك صوت رجل عربي مثبّت، فيُخفَض صوت الهاتف ليكون صوتاً رجالياً. ولصوت رجل أوضح ثبّت «خدمات الكلام من Google» (Speech Services by Google) وحمّل أصوات العربية، ثم ارجع هنا.', textAlign: TextAlign.center),
            ),
          Flexible(
            child: ListView(shrinkWrap: true, children: [
              for (var i = 0; i < _v.length; i++)
                RadioListTile<String>(
                  value: _v[i]['name'] as String,
                  groupValue: _saved.isEmpty ? null : _saved,
                  onChanged: (v) => _pick(v!),
                  title: Text(_label(i), style: const TextStyle(fontWeight: FontWeight.w700)),
                  secondary: IconButton(
                    tooltip: 'جرّب الصوت',
                    icon: const Icon(Icons.play_circle_fill_rounded, color: Color(0xFF0E5A32), size: 32),
                    onPressed: () => NativeBridge.ttsTry(_v[i]['name'] as String, sample),
                  ),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}
