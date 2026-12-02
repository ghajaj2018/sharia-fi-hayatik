import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/config.dart';

/// كل ملف يُحمَّل له طريقان: «ملفات البيانات» في إصدار GitHub الثابت أولاً، ثم الرابط الأصلي احتياطاً.
void main() {
  test('كتاب من مكتبة الشيخ وحيد', () {
    expect(Flavor.mirrors('${Flavor.raw}books/waheed/06.pdf'), ['${Flavor.data}data-files/book-06.pdf', '${Flavor.raw}books/waheed/06.pdf']);
  });
  test('صفحة مصحف', () => expect(Flavor.mirrors('${Flavor.raw}assets/mushaf/pages/page144.jpg').first, '${Flavor.data}data-mushaf/mushaf-page144.jpg'));
  test('الكتب الستة', () => expect(Flavor.mirrors('${Flavor.raw}assets/data/six_books.json').first, '${Flavor.data}data-files/six_books.json'));
  test('صوت ذكر: نسختنا قبل مستودع rn0x', () =>
      expect(Flavor.mirrors('${Flavor.adhkarBase}/audio/7.mp3'), ['${Flavor.data}data-files/adhkar-7.mp3', '${Flavor.adhkarBase}/audio/7.mp3']));
  test('رابط بلا نسخة يبقى كما هو', () => expect(Flavor.mirrors('https://everyayah.com/x.mp3'), ['https://everyayah.com/x.mp3']));
}
