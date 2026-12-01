import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sharia_fi_hayatik/screens/tasbih.dart';
import 'package:sharia_fi_hayatik/util/arabic.dart';

void main() {
  test('المسبحة: العدّ والمجموع والتصفير وحفظ الأذكار الجديدة', () async {
    SharedPreferences.setMockInitialValues({});
    final st = TasbihStore(await SharedPreferences.getInstance());
    expect(st.items().length, tasbihDefaults.length);
    st.add('subhan', 1);
    st.add('subhan', 1);
    expect(st.count('subhan'), 2);
    expect(st.today(), 2);
    st.reset('subhan');
    expect(st.count('subhan'), 0);
    expect(st.total('subhan'), 2);
    st.add('subhan', -1);
    expect(st.count('subhan'), 0);
    await st.saveItems([...st.items(), const TasbihItem('u1', 'سُبْحَانَ اللَّهِ الْعَظِيمِ', 0, custom: true)]);
    final l = st.items();
    expect(l.last.text, 'سُبْحَانَ اللَّهِ الْعَظِيمِ');
    expect(l.last.target, 0);
    expect(l.last.custom, isTrue);
  });
  test('الأرقام العربية', () => expect(int.parse(toLatinDigits('١٠٠')), 100));
}
