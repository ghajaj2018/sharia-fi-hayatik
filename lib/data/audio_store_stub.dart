/// نسخة الويب: لا تحميل للصوت، فيُشغَّل من الإنترنت.
Future<String?> localAudio(String rel) async => null;
Future<void> saveAudio(String rel, List<int> bytes) async {}
Future<Set<String>> audioNames(String dir) async => {};
Future<int> audioSize([String dir = '']) async => 0;
Future<void> deleteAudio(String rel) async {}
const audioSupported = false;
Future<List<int>?> readLocal(String rel) async => null;
Future<int> countFiles(String dir) async => 0;
Future<String> pathFor(String rel) async => rel;
Future<bool> fetchTo(String url, String rel, void Function(int got, int total) onProgress, bool Function() cancelled) async => false;
Future<int> partSize(String rel) async => 0;
