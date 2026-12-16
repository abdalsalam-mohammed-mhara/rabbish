import 'package:intl/intl.dart';

/// Money is integer dirhams everywhere (1 LYD = 1000), same as the API.
class Fmt {
  static String _loc(String lang) => lang == 'ar' ? 'ar' : 'en';

  static String money(int dirhams, String lang, {bool decimals = false}) {
    // Latin digits in both languages — standard in Libyan commerce and avoids mixed-digit confusion.
    // Never rounded: a driver collects this amount in cash. Whole dinars drop the fraction, the rest keep it.
    final pattern = decimals || dirhams % 10 != 0 ? '#,##0.000' : (dirhams % 1000 == 0 ? '#,##0' : '#,##0.00');
    final s = NumberFormat(pattern, 'en').format(dirhams / 1000);
    return lang == 'ar' ? '$s د.ل' : '$s LYD';
  }

  static String number(num n) => NumberFormat.decimalPattern('en').format(n);

  /// intl's Arabic locale emits Arabic-Indic digits (١٢:٣٩); normalise to Latin to match prices, codes and plates.
  static String _latn(String s) => s.replaceAllMapped(RegExp('[٠-٩]'), (m) => String.fromCharCode(m[0]!.codeUnitAt(0) - 0x0660 + 0x30));

  static String date(DateTime d, String lang) => _latn(DateFormat.yMMMd(_loc(lang)).format(d.toLocal()));
  static String time(DateTime d, String lang) => _latn(DateFormat.Hm(_loc(lang)).format(d.toLocal()));
  static String dateTime(DateTime d, String lang) => '${_latn(DateFormat.MMMd(_loc(lang)).format(d.toLocal()))} · ${time(d, lang)}';

  static String ago(DateTime d, String lang) {
    final m = DateTime.now().difference(d).inMinutes;
    final ar = lang == 'ar';
    if (m < 1) return ar ? 'الآن' : 'just now';
    if (m < 60) return ar ? 'قبل $m د' : '${m}m ago';
    final h = m ~/ 60;
    if (h < 24) return ar ? 'قبل $h س' : '${h}h ago';
    final days = h ~/ 24;
    return ar ? 'قبل $days يوم' : '${days}d ago';
  }
}
