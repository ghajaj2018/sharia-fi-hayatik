import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../logic/adhan.dart';
import '../state.dart';
import '../util/arabic.dart';
import 'tools.dart' show currentPlace, fmtHour;

/// إعدادات التسبيح وتذكير الأذكار (أمر المالك ٢٨ ديسمبر ١:١٤ م، والصورة المعتمدة ١:١٩ م):
/// «اريد تنبيهات صوتية في التسبيح مثل هذا، وكذلك تنبيهات اذكار للمستخدم مثل سبحان الله والحمدلله…».
const _bg = Color(0xFF0D3B26), _card = Color(0xFF174A32), _line = Color(0xFF2E6B48), _soft = Color(0xFF9FD8B5), _gold = Color(0xFFE9C46A);

class TasbihPrefs {
  final SharedPreferences p;
  TasbihPrefs(this.p);
  bool get bead => p.getBool('tasbih_snd') ?? false;
  bool get s33 => p.getBool('tasbih_s33') ?? false;
  bool get s100 => p.getBool('tasbih_s100') ?? false;
  bool get sDone => p.getBool('tasbih_sdone') ?? true;
  bool get vibAll => p.getBool('tasbih_vib') ?? true;
  bool get vib33 => p.getBool('tasbih_vib33') ?? true;
}

Widget _title(String t) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 8),
      child: Text(t, style: const TextStyle(color: _soft, fontSize: 15, fontWeight: FontWeight.w800)),
    );

Widget _box(List<Widget> rows) => Container(
      margin: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(18), border: Border.all(color: _line)),
      child: Column(children: [
        for (var i = 0; i < rows.length; i++) ...[if (i > 0) const Divider(height: 1, color: _line, indent: 14, endIndent: 14), rows[i]],
      ]),
    );

Widget _sw(String t, String? sub, bool v, ValueChanged<bool> on) => SwitchListTile(
      value: v,
      onChanged: on,
      activeTrackColor: const Color(0xFF8FD1AA),
      title: Text(t, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
      subtitle: sub == null ? null : Text(sub, style: const TextStyle(color: Color(0xFFA9CBB6), fontSize: 12.5)),
    );

PreferredSizeWidget _bar(String t) => AppBar(backgroundColor: _bg, foregroundColor: Colors.white, title: Text(t), shape: const Border(bottom: BorderSide(color: _line)));

class TasbihSettingsScreen extends StatefulWidget {
  const TasbihSettingsScreen({super.key});
  @override
  State<TasbihSettingsScreen> createState() => _TasbihSettingsScreenState();
}

class _TasbihSettingsScreenState extends State<TasbihSettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).prefs;
    final t = TasbihPrefs(p);
    void set(String k, bool v) {
      p.setBool(k, v);
      setState(() {});
    }
    return Scaffold(
      backgroundColor: _bg,
      appBar: _bar('إعدادات التسبيح'),
      body: ListView(padding: const EdgeInsets.only(bottom: 30), children: [
        _title('التنبيهات الصوتية'),
        _box([
          _sw('حبّة صوتية', 'صوت خفيف مع كل تسبيحة', t.bead, (v) => set('tasbih_snd', v)),
          _sw('تنبيه صوتي عند ٣٣', 'عند كل ٣٣ تسبيحة', t.s33, (v) => set('tasbih_s33', v)),
          _sw('تنبيه صوتي عند ١٠٠', 'عند كل ١٠٠ تسبيحة', t.s100, (v) => set('tasbih_s100', v)),
          _sw('تنبيه عند إتمام العدد', 'صوت مميّز إذا بلغت الهدف', t.sDone, (v) => set('tasbih_sdone', v)),
        ]),
        _title('الاهتزاز'),
        _box([
          _sw('اهتزاز مع كل تسبيحة', null, t.vibAll, (v) => set('tasbih_vib', v)),
          _sw('اهتزاز عند ٣٣ و١٠٠', null, t.vib33, (v) => set('tasbih_vib33', v)),
        ]),
        _title('تذكير بالأذكار'),
        _box([
          ListTile(
            title: const Text('تذكير بالأذكار طوال اليوم', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
            subtitle: Text(Adhan.dhkOn(p) ? 'مفعّل • اضغط لاختيار الأذكار والمدة' : 'متوقف • اضغط لاختيار الأذكار والمدة', style: const TextStyle(color: Color(0xFFA9CBB6), fontSize: 12.5)),
            trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white70),
            onTap: () async {
              await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DhikrRemindersScreen()));
              if (mounted) setState(() {});
            },
          ),
        ]),
      ]),
    );
  }
}

class DhikrRemindersScreen extends StatefulWidget {
  const DhikrRemindersScreen({super.key});
  @override
  State<DhikrRemindersScreen> createState() => _DhikrRemindersScreenState();
}

class _DhikrRemindersScreenState extends State<DhikrRemindersScreen> {
  bool _dirty = false;
  AppState? _s;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _s = AppScope.of(context);
  }

  /// عند الخروج من الصفحة بعد أي تغيير: يُعاد ترتيب التذكيرات.
  @override
  void dispose() {
    final s = _s;
    if (_dirty && s != null && Adhan.supported) Adhan.reschedule(s.prefs, currentPlace(s)).catchError((_) => 0);
    super.dispose();
  }

  String _every(int m) => switch (m) { 60 => 'ساعة', 120 => 'ساعتان', 180 => '٣ ساعات', _ => '${digits(m, true)} دقيقة' };

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = s.prefs;
    void ch(void Function() f) {
      f();
      _dirty = true;
      setState(() {});
    }

    Future<void> time(String k, int cur) async {
      final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: cur ~/ 60, minute: cur % 60));
      if (t != null) ch(() => p.setInt(k, t.hour * 60 + t.minute));
    }

    final picked = Adhan.dhkPicked(p);
    void toggle(String id) => ch(() => p.setStringList('dhk_list', picked.contains(id) ? picked.where((x) => x != id).toList() : <String>[...picked, id]));
    Widget check(String text, bool on, VoidCallback tap, {bool amiri = true}) => ListTile(
          onTap: tap,
          title: Text(text, style: TextStyle(fontFamily: amiri ? 'CardAmiri' : null, color: Colors.white, fontSize: amiri ? 20 : 15, fontWeight: FontWeight.w700, height: 1.5)),
          trailing: Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(color: on ? _gold : null, borderRadius: BorderRadius.circular(8), border: Border.all(color: on ? _gold : const Color(0xFF8FD1AA), width: 2.5)),
            child: on ? const Icon(Icons.check_rounded, size: 22, color: _bg) : null,
          ),
        );
    return Scaffold(
      backgroundColor: _bg,
      appBar: _bar('تذكير بالأذكار'),
      body: ListView(padding: const EdgeInsets.only(top: 14, bottom: 30), children: [
        _box([
          _sw('تشغيل التذكير', 'يظهر الذكر في إشعار، ويُنطق بصوت رجل', Adhan.dhkOn(p), (v) async {
            if (v && Adhan.supported) await Adhan.requestPermissions();
            ch(() => p.setBool('dhk_on', v));
          }),
          _sw('رنّة الشيخ وحيد مع الذكر', 'الرنّة التي اخترتها في «الأذان والتنبيهات»', Adhan.dhkSay(p), (v) => ch(() => p.setBool('dhk_say', v))),
        ]),
        _title('كل كم يذكّرني؟'),
        _box([
          Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              for (final m in Adhan.dhkEveryChoices)
                ChoiceChip(
                  label: Text(_every(m)),
                  selected: Adhan.dhkEvery(p) == m,
                  selectedColor: _gold,
                  onSelected: (_) => ch(() => p.setInt('dhk_every', m)),
                ),
            ]),
          ),
          ListTile(
            title: const Text('من الساعة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            trailing: Text(fmtHour(Adhan.dhkFrom(p) / 60, true), style: const TextStyle(color: _gold, fontSize: 16, fontWeight: FontWeight.w800)),
            onTap: () => time('dhk_from', Adhan.dhkFrom(p)),
          ),
          ListTile(
            title: const Text('إلى الساعة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            trailing: Text(fmtHour(Adhan.dhkTo(p) / 60, true), style: const TextStyle(color: _gold, fontSize: 16, fontWeight: FontWeight.w800)),
            onTap: () => time('dhk_to', Adhan.dhkTo(p)),
          ),
        ]),
        _title('الأذكار (تتناوب بالترتيب)'),
        _box([
          for (final d in Adhan.dhikrChoices) check(d.$2, picked.contains(d.$1), () => toggle(d.$1)),
          check('+ أذكار المسبحة التي أضفتها', Adhan.dhkCustom(p), () => ch(() => p.setBool('dhk_custom', !Adhan.dhkCustom(p))), amiri: false),
        ]),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 20, 14, 0),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: _gold, foregroundColor: _bg, padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: () => Adhan.testDhikr(p),
            icon: const Icon(Icons.volume_up_rounded),
            label: const Text('جرّب التذكير الآن', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          ),
        ),
      ]),
    );
  }
}
