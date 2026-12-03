import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sharia_fi_hayatik/logic/native.dart';

/// أوامر المالك (٣ ديسمبر): الصامت بعد الأذان، ومصغّرة مواقيت الصلاة.
void main() {
  const riyadh = (name: 'الرياض', lat: 24.7136, lng: 46.6753, tz: 3.0, method: 'umm');

  test('فترات الصامت: تبدأ بعد الأذان بخمس دقائق وتدوم المدة المختارة، لكل صلاة مختارة', () async {
    SharedPreferences.setMockInitialValues({'silent_on': true, 'silent_min': 60, 'adhan_asr': false});
    final p = await SharedPreferences.getInstance();
    final slots = NativeBridge.silentSlots(p, riyadh, from: DateTime(2026, 12, 3, 0, 1));
    expect(slots.length, 28); // ٧ أيام × ٤ صلوات (العصر مستثنى)
    for (final s in slots) {
      expect(s.$2 - s.$1, 60 * 60 * 1000);
    }
    for (var i = 1; i < slots.length; i++) {
      expect(slots[i].$1 > slots[i - 1].$1, isTrue);
    }
  });

  test('بيانات المصغّرة: ٧ أيام، ولكل يوم ستة مواقيت بالترتيب مع الشروق بعد الفجر', () {
    final j = jsonDecode(NativeBridge.widgetJson(riyadh, from: DateTime(2026, 12, 3))) as Map<String, dynamic>;
    expect(j['place'], 'الرياض');
    final days = j['days'] as List;
    expect(days.length, 7);
    expect(days.first['d'], '2026-12-03');
    final t = days.first['t'] as List;
    expect([for (final x in t) x['n']], ['الفجر', 'الشروق', 'الظهر', 'العصر', 'المغرب', 'العشاء']);
    for (var i = 1; i < t.length; i++) {
      expect((t[i]['ms'] as int) > (t[i - 1]['ms'] as int), isTrue);
    }
    expect('${t.first['s']}', contains('ص'));
    expect('${days.first['hijri']}', contains('هـ'));
  });
}
