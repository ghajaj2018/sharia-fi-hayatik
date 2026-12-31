import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../logic/native.dart';
import '../logic/system_bars.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../widgets.dart';
import 'tasbih_settings.dart';

/// حجم خط الذكر حسب طوله، ثم يُضرب في حجم المستخدم (تكبير/تصغير)
double tasbihTextSize(int len) => len <= 40 ? 30 : len <= 120 ? 24 : len <= 260 ? 19 : 16;

/// متى ينبّه العدّاد (بلاغ المالك ٣١ ديسمبر ٧:٠٣ م: «تنبيهات المسبحة غير دقيقة في التنبيه ٣٣ و١٠٠ و١٠٠٠ حسب ما يريد المستخدم»):
/// - الإتمام: عند بلوغ العدد الذي اختاره المستخدم بالضبط، ثم عند كل مضاعف له إن استمر (٣٣، ٦٦، ٩٩… لمن اختار ٣٣).
/// - العدّ المفتوح: تنبيه عند كل ٣٣ وعند كل ١٠٠.
/// - عدد مختار أكبر: تنبيه ١٠٠ عند كل مئة قبل الإتمام (مثل ١٠٠٠)، وتنبيه ٣٣ عند كل ٣٣ إن كان العدد من مضاعفات ٣٣ (مثل ٩٩)؛
///   ولا يُخلط تنبيه ٣٣ بعدد ١٠٠ أو ١٠٠٠.
({bool end, bool m33, bool m100}) tasbihMarks(int target, int c) {
  if (c <= 0) return (end: false, m33: false, m100: false);
  if (target <= 0) return (end: false, m33: c % 33 == 0, m100: c % 100 == 0);
  final end = c % target == 0;
  if (end) return (end: true, m33: false, m100: false);
  return (end: false, m33: target % 33 == 0 && target > 33 && c % 33 == 0, m100: target > 100 && c % 100 == 0);
}

/// ذكر في المسبحة. [target] = 0 يعني عدّاً مفتوحاً بلا نهاية.
class TasbihItem {
  final String id, text;
  final int target;
  final bool custom;
  const TasbihItem(this.id, this.text, this.target, {this.custom = false});
  Map<String, dynamic> toJson() => {'id': id, 'text': text, 'target': target, 'custom': custom};
  static TasbihItem fromJson(Map<String, dynamic> j) => TasbihItem(j['id'] as String, j['text'] as String, (j['target'] as num).toInt(), custom: j['custom'] == true);
}

/// أذكار جاهزة (الأعداد من السنة)، ويضيف المستخدم ما شاء.
const tasbihDefaults = <TasbihItem>[
  TasbihItem('subhan', 'سُبْحَانَ اللَّهِ', 33),
  TasbihItem('hamd', 'الْحَمْدُ لِلَّهِ', 33),
  TasbihItem('akbar', 'اللَّهُ أَكْبَرُ', 34),
  TasbihItem('tahlil', 'لَا إِلَهَ إِلَّا اللَّهُ', 100),
  TasbihItem('istighfar', 'أَسْتَغْفِرُ اللَّهَ', 100),
  TasbihItem('salat', 'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ', 0),
  TasbihItem('subhanbihamdih', 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ', 100),
  TasbihItem('subhanazim', 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ', 0),
  TasbihItem('hawqala', 'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ', 0),
  TasbihItem('tahlil10', 'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ', 100),
];

/// تخزين المسبحة على الجهاز: الأذكار، والعدّ الحالي، والمجموع لكل ذكر، ومجموع اليوم.
class TasbihStore {
  final SharedPreferences p;
  TasbihStore(this.p);

  List<TasbihItem> items() {
    final raw = p.getString('tasbih_items');
    if (raw == null) return List.of(tasbihDefaults);
    try {
      return [for (final j in jsonDecode(raw) as List) TasbihItem.fromJson(j as Map<String, dynamic>)];
    } catch (_) {
      return List.of(tasbihDefaults);
    }
  }

  Future<void> saveItems(List<TasbihItem> l) => p.setString('tasbih_items', jsonEncode([for (final x in l) x.toJson()]));
  int count(String id) => p.getInt('tasbih_c_$id') ?? 0;
  int total(String id) => p.getInt('tasbih_t_$id') ?? 0;
  String get _today => DateTime.now().toIso8601String().substring(0, 10);
  int today() => p.getString('tasbih_day') == _today ? (p.getInt('tasbih_today') ?? 0) : 0;
  String? get current => p.getString('tasbih_cur');
  set current(String? id) => id == null ? p.remove('tasbih_cur') : p.setString('tasbih_cur', id);

  void add(String id, int by) {
    p.setInt('tasbih_c_$id', (count(id) + by).clamp(0, 1 << 30));
    p.setInt('tasbih_t_$id', (total(id) + by).clamp(0, 1 << 30));
    final t = today();
    p.setString('tasbih_day', _today);
    p.setInt('tasbih_today', (t + by).clamp(0, 1 << 30));
  }

  void reset(String id) => p.setInt('tasbih_c_$id', 0);
}

/// ألوان صفحة المسبحة. أمر المالك (٢٨ ديسمبر ٦:٣٩ ص): «اريد الوان الاخضر الاساس وفاتحه وغامقه».
class TasbihTheme {
  final String name;
  final Color bg, bar, pattern, text, sub, hint, c1, c2, number, track;
  const TasbihTheme(this.name, this.bg, this.bar, this.pattern, this.text, this.sub, this.hint, this.c1, this.c2, this.number, this.track);
}

const tasbihThemes = <TasbihTheme>[
  TasbihTheme('أخضر فاتح', Color(0xFFE8F3EA), Color(0xFF2E8B57), Color(0x140E5A32), Color(0xFF0B4A26), Color(0xFF9A7420), Color(0xFF2E6B48),
      Colors.white, Color(0xFFCFE8D6), Color(0xFF0B4A26), Color(0x220E5A32)),
  TasbihTheme('أخضر', Color(0xFF0D3B26), Color(0xFF0F4A30), Color(0x10FFFFFF), Colors.white, Color(0xFFE9C46A), Color(0xFFCFE3D6),
      Color(0xFF1C6B45), Color(0xFF0F4A30), Colors.white, Color(0x22FFFFFF)),
  TasbihTheme('أخضر غامق', Color(0xFF04180F), Color(0xFF0A2E1E), Color(0x0CFFFFFF), Colors.white, Color(0xFFE9C46A), Color(0xFFB9D3C3),
      Color(0xFF0F3D28), Color(0xFF0A2E1E), Colors.white, Color(0x1FFFFFFF)),
];

/// أمر المالك (٢٨ ديسمبر ٦:٤٤ ص): «اجعل اللون الدائري متغير الالوان».
const tasbihRingColors = <Color>[
  Color(0xFFE9C46A), Colors.white, Color(0xFF7FD3A0), Color(0xFF5FB3E8), Color(0xFFE88A5F), Color(0xFFC9A0E8),
];

/// المسبحة صفحة كاملة (أوامر المالك ٢٧–٢٨ ديسمبر):
/// شريط أعلى فيه الأذكار وتصفير وتراجع والعدد وإضافة وزر «الأدوات» الذي يُظهر صف المختصرات ويخفيه،
/// والدائرة بلا حبّات وخطّها يمتد مع العدّ، والضغط في أي مكان من الصفحة يَعُدّ.
class TasbihScreen extends StatefulWidget {
  const TasbihScreen({super.key});
  @override
  State<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends State<TasbihScreen> {
  late TasbihStore _st;
  late List<TasbihItem> _items;
  late String _cur;
  bool _init = false;
  bool _tools = false, _colors = false, _full = false;

  SharedPreferences get _p => _st.p;
  int get _theme => (_p.getInt('tasbih_bg') ?? 1).clamp(0, tasbihThemes.length - 1);
  int get _ring => (_p.getInt('tasbih_ring') ?? 0).clamp(0, tasbihRingColors.length - 1);
  double get _fs => _p.getDouble('tasbih_fs') ?? 1.0;
  bool get _vib => _p.getBool('tasbih_vib') ?? true;
  bool get _snd => _p.getBool('tasbih_snd') ?? false;
  bool get _keep => _p.getBool('tasbih_keep') ?? true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _init = true;
    _st = TasbihStore(AppScope.of(context).prefs);
    _items = _st.items();
    _cur = _items.any((x) => x.id == _st.current) ? _st.current! : _items.first.id;
    NativeBridge.keepScreenOn(_keep);
    // تُحمَّل الأصوات مسبقاً ليخرج التنبيه في لحظة الضغطة نفسها دون تأخير (بلاغ المالك ٣١ ديسمبر ٧:٠٣ م)
    for (final n in const ['bead', 'c33', 'c100', 'done']) {
      final pl = _snds.putIfAbsent(n, AudioPlayer.new);
      pl.setAsset('assets/tasbih/$n.wav').catchError((_) => null);
    }
  }

  // أمر المالك (٣٠ ديسمبر ٦:٥٩ ص): «اريد التوقيت تحت العد» — مدة التسبيح من أول ضغطة، ويرجع إلى الصفر مع «تصفير» أو تغيير الذكر
  DateTime? _since;
  Timer? _clock;
  void _startClock() {
    _since ??= DateTime.now();
    _clock ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  void _resetClock() {
    _clock?.cancel();
    _clock = null;
    _since = null;
  }

  String get _elapsed {
    final e = _since == null ? Duration.zero : DateTime.now().difference(_since!);
    String two(int n) => n.toString().padLeft(2, '0');
    const ar = '٠١٢٣٤٥٦٧٨٩';
    final t = '${two(e.inHours)}:${two(e.inMinutes % 60)}:${two(e.inSeconds % 60)}';
    return t.split('').map((ch) => RegExp(r'\d').hasMatch(ch) ? ar[int.parse(ch)] : ch).join();
  }

  @override
  void dispose() {
    _clock?.cancel();
    for (final pl in _snds.values) {
      pl.dispose();
    }
    NativeBridge.keepScreenOn(false);
    if (_full) SystemBars.normal();
    super.dispose();
  }

  TasbihItem get _item => _items.firstWhere((x) => x.id == _cur, orElse: () => _items.first);

  void _select(String id) => setState(() {
        if (id != _cur) _resetClock();
        _cur = id;
        _st.current = id;
      });

  // أصوات المسبحة (أمر المالك ٢٨ ديسمبر ١:١٤ م): حبّة، وتنبيه عند ٣٣ وعند ١٠٠، وتنبيه إتمام العدد
  final Map<String, AudioPlayer> _snds = {};
  Future<void> _play(String n) async {
    try {
      final pl = _snds.putIfAbsent(n, AudioPlayer.new);
      if (pl.audioSource == null) await pl.setAsset('assets/tasbih/$n.wav');
      await pl.seek(Duration.zero);
      await pl.play();
    } catch (_) {}
  }

  void _tap() {
    _startClock();
    final it = _item;
    _st.add(it.id, 1);
    final c = _st.count(it.id);
    final t = TasbihPrefs(_p);
    final m = tasbihMarks(it.target, c);
    final end = m.end;
    final mark = m.m33 || m.m100;
    if (end && t.sDone) {
      _play('done');
    } else if (m.m100 && t.s100) {
      _play('c100');
    } else if (m.m33 && t.s33) {
      _play('c33');
    } else if (t.bead) {
      _play('bead');
    }
    if (end && (t.vibAll || t.vib33)) {
      HapticFeedback.heavyImpact();
    } else if (mark && t.vib33) {
      HapticFeedback.mediumImpact();
    } else if (t.vibAll) {
      HapticFeedback.selectionClick();
    }
    if (end) toast(context, c == it.target ? 'أتممت ${digits(it.target, true)} ✓ بارك الله فيك' : 'أتممت ${digits(c ~/ it.target, true)} مرات من ${digits(it.target, true)} ✓');
    setState(() {});
  }

  Future<void> _edit({TasbihItem? item}) async {
    final text = TextEditingController(text: item?.text ?? '');
    var target = item?.target ?? 0;
    final other = TextEditingController();
    final res = await showDialog<TasbihItem>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: Text(item == null ? 'إضافة ذكر جديد' : 'تعديل الذكر'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              TextField(
                controller: text,
                autofocus: true,
                minLines: 1,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'نص الذكر', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              const Text('العدد', style: TextStyle(fontWeight: FontWeight.w700)),
              Wrap(spacing: 6, children: [
                for (final n in [0, 3, 7, 10, 33, 100, 1000])
                  ChoiceChip(label: Text(n == 0 ? 'مفتوح' : digits(n, true)), selected: target == n, onSelected: (_) => set(() => target = n)),
              ]),
              TextField(
                controller: other,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'أو اكتب عدداً آخر'),
                onChanged: (v) => set(() => target = int.tryParse(toLatinDigits(v)) ?? target),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
            FilledButton(
              onPressed: () {
                final t = text.text.trim();
                if (t.isEmpty) return;
                Navigator.pop(c, TasbihItem(item?.id ?? 'u${DateTime.now().millisecondsSinceEpoch}', t, target.clamp(0, 1000000), custom: item?.custom ?? true));
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
    if (res == null || !mounted) return;
    setState(() {
      final i = _items.indexWhere((x) => x.id == res.id);
      if (i >= 0) {
        _items[i] = res;
      } else {
        _items.add(res);
      }
      _cur = res.id;
      _st.current = res.id;
    });
    await _st.saveItems(_items);
  }

  Future<void> _delete(TasbihItem it) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('حذف الذكر'),
        content: Text('هل تريد حذف «${it.text}» من المسبحة؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('حذف')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() {
      _items.removeWhere((x) => x.id == it.id);
      if (_items.isEmpty) _items = List.of(tasbihDefaults);
      if (_cur == it.id) _cur = _items.first.id;
    });
    await _st.saveItems(_items);
  }

  void _openList() => Navigator.of(context).push(MaterialPageRoute(builder: (_) => _AdhkarList(host: this)));

  void _toggleFull() {
    setState(() => _full = !_full);
    _full ? SystemBars.full() : SystemBars.normal();
  }

  Widget _barBtn(IconData ic, String label, VoidCallback? on, Color fg) => Expanded(
        child: InkWell(
          onTap: on,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(ic, color: on == null ? fg.withValues(alpha: .4) : fg, size: 24),
              const SizedBox(height: 2),
              Text(label, maxLines: 1, style: TextStyle(color: fg, fontSize: 11.5, fontWeight: FontWeight.w700)),
            ]),
          ),
        ),
      );

  Widget _toolBtn(IconData ic, String label, VoidCallback on, Color fg, {bool active = false}) => Expanded(
        child: InkWell(
          onTap: on,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(ic, color: active ? const Color(0xFFE9C46A) : fg, size: 22),
              Text(label, maxLines: 1, overflow: TextOverflow.fade, softWrap: false, style: TextStyle(color: active ? const Color(0xFFE9C46A) : fg, fontSize: 10.5, fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
      );

  Widget _dot(Color c, bool sel, VoidCallback on, String label) => Semantics(
        button: true,
        selected: sel,
        label: label,
        child: GestureDetector(
          onTap: on,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: c,
              shape: BoxShape.circle,
              border: Border.all(color: sel ? const Color(0xFFE9C46A) : Colors.white54, width: sel ? 3 : 1.5),
            ),
          ),
        ),
      );

  void _set(void Function() f) {
    f();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final th = tasbihThemes[_theme];
    final ring = tasbihRingColors[_ring];
    final it = _item;
    final c = _st.count(it.id);
    final done = it.target > 0 && c >= it.target;
    final progress = it.target > 0 ? (c / it.target).clamp(0.0, 1.0) : (c % 100) / 100;
    const fg = Colors.white;
    final fs = _fs;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: th.bg,
        body: Stack(children: [
          Positioned.fill(child: CustomPaint(painter: _PatternPainter(th.pattern))),
          // الضغط في أي مكان من الصفحة يَعُدّ (أمر المالك ٢٨ ديسمبر ٦:٤٣ ص)
          Positioned.fill(child: GestureDetector(key: const Key('tasbihTapArea'), behavior: HitTestBehavior.opaque, onTap: _tap)),
          Column(children: [
            Material(
              color: th.bar,
              child: SafeArea(
                bottom: false,
                top: !_full,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Row(children: [
                    IconButton(tooltip: 'رجوع', onPressed: () => Navigator.maybePop(context), icon: const Icon(Icons.arrow_forward_rounded, color: fg)),
                    _barBtn(Icons.format_list_bulleted_rounded, 'الأذكار', _openList, fg),
                    _barBtn(Icons.restart_alt_rounded, 'تصفير', () => setState(() {
                          _st.reset(it.id);
                          _resetClock();
                        }), fg),
                    _barBtn(Icons.undo_rounded, 'تراجع', c > 0 ? () => setState(() => _st.add(it.id, -1)) : null, fg),
                    _barBtn(Icons.flag_rounded, 'العدد', () => _edit(item: it), fg),
                    _barBtn(Icons.add_rounded, 'إضافة', () => _edit(), fg),
                    _barBtn(_tools ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded, 'الأدوات', () => setState(() {
                          _tools = !_tools;
                          if (!_tools) _colors = false;
                        }), fg),
                  ]),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 220),
                    child: !_tools
                        ? const SizedBox(width: double.infinity)
                        : Column(children: [
                            Divider(height: 1, color: fg.withValues(alpha: .15)),
                            Row(children: [
                              _toolBtn(Icons.palette_rounded, 'الألوان', () => setState(() => _colors = !_colors), fg, active: _colors),
                              _toolBtn(Icons.text_increase_rounded, 'تكبير', () => _set(() => _p.setDouble('tasbih_fs', (fs + .1).clamp(.7, 1.6))), fg),
                              _toolBtn(Icons.text_decrease_rounded, 'تصغير', () => _set(() => _p.setDouble('tasbih_fs', (fs - .1).clamp(.7, 1.6))), fg),
                              _toolBtn(_vib ? Icons.vibration_rounded : Icons.mobile_off_rounded, 'اهتزاز', () => _set(() => _p.setBool('tasbih_vib', !_vib)), fg, active: _vib),
                              _toolBtn(_snd ? Icons.volume_up_rounded : Icons.volume_off_rounded, 'صوت', () => _set(() => _p.setBool('tasbih_snd', !_snd)), fg, active: _snd),
                              _toolBtn(_full ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded, 'ملء الشاشة', _toggleFull, fg, active: _full),
                              _toolBtn(Icons.light_mode_rounded, 'لا تُطفأ', () {
                                _set(() => _p.setBool('tasbih_keep', !_keep));
                                NativeBridge.keepScreenOn(_keep);
                              }, fg, active: _keep),
                              _toolBtn(Icons.settings_rounded, 'الإعدادات', () async {
                                await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TasbihSettingsScreen()));
                                if (mounted) setState(() {});
                              }, fg),
                            ]),
                            if (_colors) ...[
                              Divider(height: 1, color: fg.withValues(alpha: .15)),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                                child: Row(children: [
                                  const SizedBox(width: 82, child: Text('الخلفية', style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.w700))),
                                  for (var i = 0; i < tasbihThemes.length; i++)
                                    _dot(tasbihThemes[i].bg, i == _theme, () => _set(() => _p.setInt('tasbih_bg', i)), 'الخلفية ${tasbihThemes[i].name}'),
                                ]),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                                child: Row(children: [
                                  const SizedBox(width: 82, child: Text('لون الدائرة', style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.w700))),
                                  for (var i = 0; i < tasbihRingColors.length; i++)
                                    _dot(tasbihRingColors[i], i == _ring, () => _set(() => _p.setInt('tasbih_ring', i)), 'لون الدائرة ${i + 1}'),
                                ]),
                              ),
                            ],
                          ]),
                  ),
                ]),
              ),
            ),
            Expanded(
              child: IgnorePointer(
                child: LayoutBuilder(builder: (ctx, k) {
                  final d = math.min(k.maxWidth * .84, k.maxHeight * .55).clamp(160.0, 420.0);
                  return Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                    // أمر المالك (٣٠ ديسمبر ٧:٠٩ ص، وافق ٧:٢١ ص): «فتح مساحة النص… وتصغير لكي يظهر النص كله وتكبيره كذلك»
                    // الذكر كاملاً بلا «…»، والطويل يصغر خطه وحده حتى يتسع، وزرّا التكبير والتصغير يغيّرانه.
                    Flexible(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: FittedBox(
                          key: const Key('tasbihFullText'),
                          fit: BoxFit.scaleDown,
                          child: SizedBox(
                            width: k.maxWidth - 32,
                            child: Text(it.text,
                                textAlign: TextAlign.center,
                                style: TextStyle(fontFamily: 'CardAmiri', fontSize: tasbihTextSize(it.text.length) * fs, height: 1.6, fontWeight: FontWeight.w700, color: th.text)),
                          ),
                        ),
                      ),
                    ),
                    Text(
                        '${it.target > 0 ? 'الهدف: ${digits(it.target, true)}' : 'عدّ مفتوح'} • اليوم: ${digits(_st.today(), true)} • المجموع: ${digits(_st.total(it.id), true)}',
                        style: TextStyle(color: th.sub, fontSize: 14 * fs, fontWeight: FontWeight.w700)),
                    SizedBox(
                      width: d,
                      height: d,
                      child: CustomPaint(
                        painter: _RingPainter(progress, ring, th.track),
                        child: Padding(
                          padding: EdgeInsets.all(d * .045),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(colors: [th.c1, th.c2], stops: const [0, .75]),
                              boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 24, offset: Offset(0, 8))],
                            ),
                            child: Center(
                              child: MergeSemantics(
                                child: Column(mainAxisSize: MainAxisSize.min, children: [
                                  Text(digits(c, true), style: TextStyle(fontSize: d * .3 * fs.clamp(.8, 1.2), fontWeight: FontWeight.w900, color: th.number, height: 1.1)),
                                  // الوقت خارج قراءة قارئ الشاشة حتى لا يقطع «العدد من الهدف» ولا يُقرأ كل ثانية
                                  ExcludeSemantics(
                                    child: Directionality(
                                      textDirection: TextDirection.ltr,
                                      child: Text(_elapsed, key: const Key('tasbihClock'), style: TextStyle(color: th.number.withValues(alpha: .9), fontSize: 24 * fs, fontWeight: FontWeight.w700, letterSpacing: 1)),
                                    ),
                                  ),
                                  Text(it.target > 0 ? 'من ${digits(it.target, true)}' : 'عدّ مفتوح', style: TextStyle(color: th.number.withValues(alpha: .8), fontSize: 18 * fs)),
                                  if (done) const Text('تمّ ✓', style: TextStyle(color: Color(0xFFE9C46A), fontWeight: FontWeight.w800, fontSize: 17)),
                                ]),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Text('اضغط في أي مكان من الشاشة للعدّ', style: TextStyle(color: th.hint, fontSize: 14)),
                  ]);
                }),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}

/// قائمة الأذكار صفحة كاملة (أمر المالك ٢٧ ديسمبر): الضغط يختار الذكر، والضغط المطوّل للتعديل أو الحذف.
class _AdhkarList extends StatefulWidget {
  final _TasbihScreenState host;
  const _AdhkarList({required this.host});
  @override
  State<_AdhkarList> createState() => _AdhkarListState();
}

class _AdhkarListState extends State<_AdhkarList> {
  _TasbihScreenState get h => widget.host;

  void _menu(TasbihItem x) => showModalBottomSheet(
        context: context,
        builder: (c) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(title: Text(x.text, style: const TextStyle(fontWeight: FontWeight.w700))),
            ListTile(leading: const Icon(Icons.edit_rounded), title: const Text('تعديل الذكر أو عدده'), onTap: () async {
              Navigator.pop(c);
              await h._edit(item: x);
              if (mounted) setState(() {});
            }),
            ListTile(leading: const Icon(Icons.delete_outline_rounded, color: Colors.red), title: const Text('حذف من المسبحة'), onTap: () async {
              Navigator.pop(c);
              await h._delete(x);
              if (mounted) setState(() {});
            }),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final th = tasbihThemes[h._theme];
    return Scaffold(
      backgroundColor: th.bg,
      appBar: AppBar(
        backgroundColor: th.bar,
        foregroundColor: Colors.white,
        title: const Text('الأذكار'),
        actions: [
          IconButton(
            tooltip: 'إضافة ذكر جديد',
            icon: const Icon(Icons.add_rounded),
            onPressed: () async {
              await h._edit();
              if (mounted) setState(() {});
            },
          ),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(10),
          child: Text('اضغط الذكر لتسبّح به، واضغط مطوّلاً لتعديله أو حذفه', style: TextStyle(color: th.hint, fontSize: 13)),
        ),
        Expanded(
          child: ListView.separated(
            itemCount: h._items.length,
            separatorBuilder: (c, i) => Divider(height: 1, color: th.text.withValues(alpha: .15)),
            itemBuilder: (c, i) {
              final x = h._items[i];
              final sel = x.id == h._cur;
              return ListTile(
                selected: sel,
                title: Text(x.text, style: TextStyle(fontFamily: 'CardAmiri', fontSize: 20, height: 1.6, fontWeight: FontWeight.w700, color: th.text)),
                subtitle: Text(
                    '${x.target > 0 ? 'العدد: ${digits(x.target, true)}' : 'عدّ مفتوح'} • المجموع: ${digits(h._st.total(x.id), true)}',
                    style: TextStyle(color: th.sub, fontSize: 12.5)),
                trailing: sel ? const Icon(Icons.check_circle_rounded, color: Color(0xFFE9C46A)) : null,
                onTap: () {
                  h._select(x.id);
                  Navigator.pop(context);
                },
                onLongPress: () => _menu(x),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text('قال ﷺ: «أَلَا أُنَبِّئُكُمْ بِخَيْرِ أَعْمَالِكُمْ… ذِكْرُ اللَّهِ تَعَالَى» (رواه الترمذي وابن ماجه).',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: th.hint)),
        ),
      ]),
    );
  }
}

/// خط الدائرة: مسار خافت، وفوقه قوس باللون المختار يمتد مع العدّ.
class _RingPainter extends CustomPainter {
  final double v;
  final Color color, track;
  _RingPainter(this.v, this.color, this.track);
  @override
  void paint(Canvas c, Size s) {
    final w = s.width * .022;
    final r = Rect.fromLTWH(w / 2, w / 2, s.width - w, s.height - w);
    c.drawArc(r, 0, math.pi * 2, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..color = track);
    if (v > 0) {
      c.drawArc(r, -math.pi / 2, math.pi * 2 * v, false, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round
        ..color = color);
    }
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.v != v || o.color != color || o.track != track;
}

/// زخرفة الخلفية: دوائر متداخلة خفيفة.
class _PatternPainter extends CustomPainter {
  final Color color;
  _PatternPainter(this.color);
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = color;
    const g = 56.0;
    for (var y = 0.0; y < s.height + g; y += g) {
      for (var x = 0.0; x < s.width + g; x += g) {
        c.drawCircle(Offset(x, y), g * .7, p);
      }
    }
  }

  @override
  bool shouldRepaint(_PatternPainter o) => o.color != color;
}
