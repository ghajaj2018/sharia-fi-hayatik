import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../widgets.dart';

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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _init = true;
    _st = TasbihStore(AppScope.of(context).prefs);
    _items = _st.items();
    _cur = _items.any((x) => x.id == _st.current) ? _st.current! : _items.first.id;
  }

  TasbihItem get _item => _items.firstWhere((x) => x.id == _cur, orElse: () => _items.first);

  void _tap() {
    final it = _item;
    _st.add(it.id, 1);
    final c = _st.count(it.id);
    if (it.target > 0 && c == it.target) {
      HapticFeedback.heavyImpact();
      toast(context, 'أتممت ${digits(it.target, true)} ✓ بارك الله فيك');
    } else if (c % 33 == 0) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.selectionClick();
    }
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
    if (res == null) return;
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
    if (ok != true) return;
    setState(() {
      _items.removeWhere((x) => x.id == it.id);
      if (_items.isEmpty) _items = List.of(tasbihDefaults);
      if (_cur == it.id) _cur = _items.first.id;
    });
    await _st.saveItems(_items);
  }

  @override
  Widget build(BuildContext context) {
    final it = _item;
    final c = _st.count(it.id);
    final done = it.target > 0 && c >= it.target;
    final progress = it.target > 0 ? (c / it.target).clamp(0.0, 1.0) : (c % 100) / 100;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AppPage(title: 'المسبحة الإلكترونية', icon: Icons.radio_button_checked_rounded, subtitle: 'اضغط الدائرة للعدّ، واضغط مطوّلاً على أي ذكر لتعديله أو حذفه', children: [
      // أمر المالك (٢٤ ديسمبر ٨:٤٧ ص): «اي شئ مثل هذا في التطبيق اجعله ظاهر المستخدم» — الأذكار كلها ظاهرة دون سحب
      Wrap(
        runSpacing: 6,
        children: [
          for (final x in _items)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 6),
              child: GestureDetector(
                onLongPress: () => showModalBottomSheet(
                  context: context,
                  builder: (c) => SafeArea(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      ListTile(title: Text(x.text, style: const TextStyle(fontWeight: FontWeight.w700))),
                      ListTile(leading: const Icon(Icons.edit_rounded), title: const Text('تعديل الذكر أو عدده'), onTap: () {
                        Navigator.pop(c);
                        _edit(item: x);
                      }),
                      ListTile(leading: const Icon(Icons.delete_outline_rounded, color: Colors.red), title: const Text('حذف من المسبحة'), onTap: () {
                        Navigator.pop(c);
                        _delete(x);
                      }),
                    ]),
                  ),
                ),
                child: ChoiceChip(
                  label: Text(x.text, maxLines: 1, overflow: TextOverflow.ellipsis),
                  selected: x.id == _cur,
                  onSelected: (_) => setState(() {
                    _cur = x.id;
                    _st.current = x.id;
                  }),
                ),
              ),
            ),
          ActionChip(avatar: const Icon(Icons.add_rounded, size: 18), label: const Text('إضافة ذكر جديد'), onPressed: () => _edit()),
        ],
      ),
      const SizedBox(height: 14),
      Text(it.text, textAlign: TextAlign.center, style: TextStyle(fontSize: 24, height: 1.8, fontWeight: FontWeight.w800, color: SectionColors.text(context, SectionColors.tafsir))),
      const SizedBox(height: 14),
      Center(
        child: Semantics(
          button: true,
          label: 'عُدّ',
          child: GestureDetector(
            onTap: _tap,
            child: SizedBox(
              width: 250,
              height: 250,
              child: Stack(alignment: Alignment.center, children: [
                SizedBox(
                  width: 250,
                  height: 250,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 12,
                    backgroundColor: dark ? const Color(0xFF233528) : const Color(0xFFE8EFE6),
                    color: done ? const Color(0xFFB8860B) : SectionColors.tafsir,
                  ),
                ),
                Container(
                  width: 214,
                  height: 214,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const RadialGradient(colors: [Color(0xFF2E8B57), Color(0xFF0E5A32)]),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .25), blurRadius: 12, offset: const Offset(0, 5))],
                  ),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text(digits(c, true), style: const TextStyle(fontSize: 64, fontWeight: FontWeight.w900, color: Colors.white, height: 1.1)),
                    Text(it.target > 0 ? 'من ${digits(it.target, true)}' : 'عدّ مفتوح', style: const TextStyle(color: Colors.white70, fontSize: 16)),
                    if (done) const Text('تمّ ✓', style: TextStyle(color: Color(0xFFFFD98A), fontWeight: FontWeight.w800, fontSize: 16)),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
      const SizedBox(height: 14),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        OutlinedButton.icon(
          onPressed: c > 0
              ? () => setState(() {
                    _st.add(it.id, -1);
                  })
              : null,
          icon: const Icon(Icons.undo_rounded),
          label: const Text('تراجع'),
        ),
        const SizedBox(width: 8),
        OutlinedButton.icon(onPressed: () => setState(() => _st.reset(it.id)), icon: const Icon(Icons.restart_alt_rounded), label: const Text('تصفير')),
        const SizedBox(width: 8),
        OutlinedButton.icon(onPressed: () => _edit(item: it), icon: const Icon(Icons.flag_rounded), label: const Text('العدد')),
      ]),
      const SizedBox(height: 10),
      // زر ظاهر دائماً لإضافة ذكر جديد (زرّ آخر شريط الأذكار قد يكون خارج الشاشة)
      SizedBox(
        width: double.infinity,
        child: FilledButton.tonalIcon(onPressed: () => _edit(), icon: const Icon(Icons.add_circle_outline_rounded), label: const Text('إضافة ذكر جديد')),
      ),
      const SizedBox(height: 12),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
            Column(children: [Text(digits(_st.total(it.id), true), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)), const Text('مجموع هذا الذكر')]),
            Column(children: [Text(digits(_st.today(), true), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)), const Text('مجموع اليوم')]),
          ]),
        ),
      ),
      Text('قال ﷺ: «أَلَا أُنَبِّئُكُمْ بِخَيْرِ أَعْمَالِكُمْ… ذِكْرُ اللَّهِ تَعَالَى» (رواه الترمذي وابن ماجه).',
          textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: Theme.of(context).hintColor)),
    ]);
  }
}
