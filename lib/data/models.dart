class Surah {
  final int number, ayahCount;
  final String nameAr, nameEn;
  Surah.fromJson(Map<String, dynamic> j)
      : number = j['number'],
        ayahCount = j['ayahCount'],
        nameAr = j['nameAr'],
        nameEn = j['nameEn'];
  String name(bool ar) => ar ? nameAr : nameEn;
}

/// شرح آية أو مجموعة آيات (from..to) — يطابق ayah_tafsir / ayah_messages / ayah_applications.
class AyahTafsir {
  final int surah, from, to;
  final String tafsir, message, source;
  final List<String> applications;
  AyahTafsir.fromJson(Map<String, dynamic> j)
      : surah = j['surah'],
        from = j['from'],
        to = j['to'],
        tafsir = j['tafsir'],
        message = j['message'],
        source = j['source'],
        applications = List<String>.from(j['applications']);
  bool covers(int s, int a) => s == surah && a >= from && a <= to;
}

class HadithBook {
  final String id, nameAr, nameEn;
  HadithBook.fromJson(Map<String, dynamic> j)
      : id = j['id'],
        nameAr = j['nameAr'],
        nameEn = j['nameEn'];
  String name(bool ar) => ar ? nameAr : nameEn;
}

/// العناصر السبعة لشرح الحديث.
class HadithElement {
  final String id, nameAr, nameEn;
  HadithElement.fromJson(Map<String, dynamic> j)
      : id = j['id'],
        nameAr = j['nameAr'],
        nameEn = j['nameEn'];
  String name(bool ar) => ar ? nameAr : nameEn;
}

class Hadith {
  final String id, book, narrator, text, grade;
  /// تسجيل صوتي معتمد للحديث (مثلاً من قناة السنة النبوية بعد الإذن)؛ إن غاب يُقرأ بالصوت الآلي.
  final String? audio;
  final int number;
  final bool partial;
  final Map<String, dynamic> commentary;
  Hadith.fromJson(Map<String, dynamic> j)
      : id = j['id'],
        book = j['book'],
        number = j['no'] is int ? j['no'] : int.tryParse('${j['no']}'.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
        narrator = j['narr'],
        text = j['text'],
        grade = j['grade'],
        partial = j['part'] == true,
        audio = j['audio'] as String?,
        commentary = Map<String, dynamic>.from(j['c'] ?? {});
}

class Activity {
  final String id, nameAr, nameEn;
  final List<String>? fiqh, haram, zakat;
  Activity.fromJson(Map<String, dynamic> j)
      : id = j['id'],
        nameAr = j['ar'],
        nameEn = j['en'],
        fiqh = (j['fiqh'] as List?)?.cast<String>(),
        haram = (j['haram'] as List?)?.cast<String>(),
        zakat = (j['zakat'] as List?)?.cast<String>();
  String name(bool ar) => ar ? nameAr : nameEn;
  bool get hasContent => fiqh != null || haram != null || zakat != null;
}
