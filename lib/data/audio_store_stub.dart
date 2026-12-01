/// نسخة الويب: لا تحميل للصوت، فيُشغَّل من الإنترنت.
Future<String?> localAudio(String rel) async => null;
Future<void> saveAudio(String rel, List<int> bytes) async {}
Future<Set<String>> audioNames(String dir) async => {};
Future<int> audioSize([String dir = '']) async => 0;
Future<void> deleteAudio(String rel) async {}
const audioSupported = false;
