import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/logic/compass.dart';
import 'package:sharia_fi_hayatik/logic/prayer.dart';

void main() {
  // الهاتف مستلقٍ على الطاولة: الجاذبية على محور z، والمجال المغناطيسي له مركّبة أفقية نحو الشمال ومركّبة نازلة.
  test('أعلى الهاتف نحو الشمال = ٠°', () {
    expect(headingFrom(0, 0, 9.8, 0, 30, -40)!, closeTo(0, 0.5));
  });
  test('أعلى الهاتف نحو الشرق = ٩٠°', () {
    // إذا اتجه أعلى الهاتف شرقاً صار الشمال على يسار الهاتف (−x)
    expect(headingFrom(0, 0, 9.8, -30, 0, -40)!, closeTo(90, 0.5));
  });
  test('أعلى الهاتف نحو الجنوب = ١٨٠°', () {
    expect(headingFrom(0, 0, 9.8, 0, -30, -40)!, closeTo(180, 0.5));
  });
  test('أعلى الهاتف نحو الغرب = ٢٧٠°', () {
    expect(headingFrom(0, 0, 9.8, 30, 0, -40)!, closeTo(270, 0.5));
  });
  test('قراءة غير صالحة تعيد null', () {
    expect(headingFrom(0, 0, 0, 0, 30, -40), isNull);
  });
  test('الفرق والتنعيم عند الالتفاف', () {
    expect(turnBy(350, 10), closeTo(20, 1e-9));
    expect(turnBy(10, 350), closeTo(-20, 1e-9));
    expect(smooth(350, 10, 0.5), closeTo(0, 1e-9));
  });
  test('القبلة من القاهرة والرياض', () {
    expect(qiblaDegrees(30.0444, 31.2357), closeTo(136, 1.5));
    expect(qiblaDegrees(24.7136, 46.6753), closeTo(244, 1.5));
  });
}
