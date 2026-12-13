/// نسخة الويب: لا تحفظ الحزمة (مساحة المتصفح محدودة)، وتنزّلها عند كل فتح.
/// تبقى البيانات المدمجة متاحة دون اتصال.
Future<String?> read() async => null;
Future<void> write(String body) async {}
Future<String?> readKey(String key) async => null;
Future<void> writeKey(String key, String body) async {}
Future<Set<String>> keys() async => const {};

Future<String> dirPath() async => '';

String? readPathSync(String path) => null;
