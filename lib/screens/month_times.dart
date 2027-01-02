// أمر المالك (٢ يناير ٢٠٢٧ ١١:١٣ ص، من مراجعة النواقص): «جدول مواقيت الشهر وإمساكية رمضان»
// جدول مواقيت الشهر كاملاً لموقع المستخدم، يُتنقّل بين الشهور، ويُشارك نصاً. وفي رمضان يصير إمساكية:
// عمود الإمساك (قبل الفجر بعشر دقائق) والإفطار (المغرب)، ويوم الشهر الهجري بجانب كل يوم.
import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hijri/hijri_calendar.dart';

import '../logic/native.dart';
import '../logic/prayer.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../widgets.dart';
import 'tools.dart';

class MonthTimesScreen extends StatefulWidget {
  const MonthTimesScreen({super.key});
  @override
  State<MonthTimesScreen> createState() => _MonthTimesScreenState();
}

class _MonthTimesScreenState extends State<MonthTimesScreen> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  static const _cols = ['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha'];

  List<(DateTime, HijriCalendar, Map<String, double>)> _rows(AppState s) {
    final p = currentPlace(s);
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    return [
      for (var d = 1; d <= days; d++)
        () {
          final date = DateTime(_month.year, _month.month, d, 12);
          final h = hijriOf(date);
          return (date, h, prayerTimes(date, p.lat, p.lng, p.tz, p.method, ramadan: h.hMonth == 9));
        }(),
    ];
  }

  String _text(AppState s, List<(DateTime, HijriCalendar, Map<String, double>)> rows) {
    final ar = s.ar;
    final p = currentPlace(s);
    final b = StringBuffer('مواقيت الصلاة — ${p.name}\n${gregMonths(ar)[_month.month - 1]} ${digits(_month.year, ar)}م\n\n');
    for (final r in rows) {
      final ram = r.$2.hMonth == 9;
      b.writeln('${digits(r.$1.day, ar)} (${digits(r.$2.hDay, ar)} ${hijriMonths(ar)[r.$2.hMonth - 1]})'
          '${ram ? ' | الإمساك ${fmtHour(r.$3['fajr']! - 10 / 60, ar)}' : ''}'
          ' | الفجر ${fmtHour(r.$3['fajr']!, ar)} | الشروق ${fmtHour(r.$3['sunrise']!, ar)} | الظهر ${fmtHour(r.$3['dhuhr']!, ar)}'
          ' | العصر ${fmtHour(r.$3['asr']!, ar)} | ${ram ? 'الإفطار' : 'المغرب'} ${fmtHour(r.$3['maghrib']!, ar)} | العشاء ${fmtHour(r.$3['isha']!, ar)}');
    }
    b.write('\nمن تطبيق الشريعة في حياتك');
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final ar = s.ar;
    final rows = _rows(s);
    final ramadan = rows.any((r) => r.$2.hMonth == 9);
    final today = DateTime.now();
    final cols = [if (ramadan) 'imsak', ..._cols];
    String head(String k) => k == 'imsak' ? 'الإمساك' : (k == 'maghrib' && ramadan ? 'المغرب\nالإفطار' : s.t('p_$k'));
    const small = TextStyle(fontSize: 11.5, fontFeatures: [FontFeature.tabularFigures()]);
    return AppPage(
      title: ramadan ? 'إمساكية رمضان' : 'مواقيت الشهر',
      subtitle: currentPlace(s).name,
      icon: Icons.calendar_view_month_rounded,
      children: [
        Row(children: [
          IconButton(
            key: const Key('monthPrev'),
            tooltip: 'الشهر السابق',
            icon: const Icon(Icons.chevron_right_rounded),
            onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1)),
          ),
          Expanded(
            child: Text('${gregMonths(ar)[_month.month - 1]} ${digits(_month.year, ar)}م', textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          ),
          IconButton(
            key: const Key('monthNext'),
            tooltip: 'الشهر التالي',
            icon: const Icon(Icons.chevron_left_rounded),
            onPressed: () => setState(() => _month = DateTime(_month.year, _month.month + 1)),
          ),
        ]),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton.icon(
            key: const Key('monthShare'),
            icon: const Icon(Icons.share_rounded),
            label: Text(Platform.isAndroid ? 'مشاركة الجدول' : 'نسخ الجدول'),
            onPressed: () async {
              final txt = _text(s, rows);
              if (Platform.isAndroid && await NativeBridge.shareText(txt)) return;
              await Clipboard.setData(ClipboardData(text: txt));
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('نُسخ جدول الشهر')));
            },
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            key: const Key('monthTable'),
            columnSpacing: 10,
            horizontalMargin: 6,
            headingRowHeight: ramadan ? 46 : 38,
            dataRowMinHeight: 34,
            dataRowMaxHeight: 40,
            headingTextStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Color(0xFF0E5A32)),
            columns: [
              const DataColumn(label: Text('اليوم')),
              for (final k in cols) DataColumn(label: Text(head(k), textAlign: TextAlign.center)),
            ],
            rows: [
              for (final r in rows)
                DataRow(
                  color: WidgetStatePropertyAll(
                    r.$1.day == today.day && r.$1.month == today.month && r.$1.year == today.year ? const Color(0x33C9A84A) : null,
                  ),
                  cells: [
                    DataCell(Text('${digits(r.$1.day, ar)}\n${digits(r.$2.hDay, ar)} ${hijriMonths(ar)[r.$2.hMonth - 1]}',
                        style: const TextStyle(fontSize: 11, height: 1.2))),
                    for (final k in cols) DataCell(Text(fmtHour(k == 'imsak' ? r.$3['fajr']! - 10 / 60 : r.$3[k]!, ar), style: small)),
                  ],
                ),
            ],
          ),
        ),
        if (ramadan)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('الإمساك قبل الفجر بعشر دقائق احتياطاً، والإفطار عند أذان المغرب.', style: TextStyle(fontSize: 12.5, color: Theme.of(context).hintColor)),
          ),
      ],
    );
  }
}
