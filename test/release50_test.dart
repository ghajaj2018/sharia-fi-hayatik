import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/logic/recitation.dart';

/// أمر المالك (١٧ ديسمبر ٤:٢٦–٤:٣٧ م): إضافة القرّاء «كلهم».
void main() {
  test('القرّاء الجدد موجودون، والثلاثة المطلوبون بأوقات الآيات من mp3quran', () {
    for (final n in ['عبدالله خياط', 'عبدالله البعيجان', 'عبدالولي الأركاني', 'عبدالله المطرود', 'صلاح البدير', 'خالد الجليل', 'بندر بليلة', 'إدريس أبكر',
        'عادل الكلباني', 'محمد اللحيدان', 'توفيق الصايغ', 'عبدالعزيز الأحمد', 'أحمد بن علي الحذيفي', 'خالد القحطاني', 'محمد جبريل', 'صلاح بوخاطر',
        'إبراهيم الأخضر', 'أكرم العلاقمي', 'ياسر سلامة', 'سهل ياسين', 'محمد عبدالكريم', 'علي حجاج السويسي', 'مصطفى إسماعيل (مجوّد)', 'أحمد نعينع (مجوّد)']) {
      expect(reciters.any((r) => r.ar == n), isTrue, reason: n);
    }
    final k = reciters.firstWhere((r) => r.id == 'khayyat');
    expect(k.timed, isTrue);
    expect(surahAudio(k, 2).toString(), 'https://cdn.mp3quran.net/audio/abdullah-khayyat/r1/002.mp3');
    expect(timingUrl(k, 2).toString(), 'https://mp3quran.net/api/v3/ayat_timing?surah=2&read=61');
    expect(reciters.map((r) => r.id).toSet().length, reciters.length);
  });
}
