import 'package:intl/intl.dart';

const List<String> _weekdays = <String>[
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];

const List<String> _months = <String>[
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

final NumberFormat _thousands = NumberFormat('#,###', 'en');

/// ١٥٠ → "150 ج.م" (أرقام لاتينية زي التصميم المعتمد).
String money(num value) => '${_thousands.format(value.round())} ج.م';

String moneyShort(num value) => _thousands.format(value.round());

String weekdayName(DateTime date) => _weekdays[date.weekday - 1];

String monthName(DateTime date) => _months[date.month - 1];

/// "السبت 20/12"
String dayLabel(DateTime date) =>
    '${weekdayName(date)} ${date.day}/${date.month}';

/// "السبت 20 ديسمبر"
String dayLabelLong(DateTime date) =>
    '${weekdayName(date)} ${date.day} ${monthName(date)}';

String dayIso(DateTime date) {
  final String m = date.month.toString().padLeft(2, '0');
  final String d = date.day.toString().padLeft(2, '0');
  return '${date.year}-$m-$d';
}

DateTime? parseDay(String iso) => DateTime.tryParse(iso);

/// "النهاردة" / "بكرة" / اسم اليوم
String relativeDayLabel(String iso) {
  final DateTime? date = parseDay(iso);
  if (date == null) {
    return iso;
  }
  final DateTime now = DateTime.now();
  final DateTime today = DateTime(now.year, now.month, now.day);
  final DateTime target = DateTime(date.year, date.month, date.day);
  final int diff = target.difference(today).inDays;
  if (diff == 0) {
    return 'النهاردة';
  }
  if (diff == 1) {
    return 'بكرة';
  }
  if (diff == -1) {
    return 'امبارح';
  }
  return dayLabel(date);
}

String clockLabel(DateTime time) {
  final String h = time.hour.toString().padLeft(2, '0');
  final String m = time.minute.toString().padLeft(2, '0');
  return '$h:$m';
}

String dayAndClock(String iso, DateTime time) =>
    '${relativeDayLabel(iso)} · ${clockLabel(time)}';

/// أيام الحجز: النهاردة + ٦ أيام.
List<DateTime> nextDays([int count = 7]) {
  final DateTime now = DateTime.now();
  final DateTime today = DateTime(now.year, now.month, now.day);
  return List<DateTime>.generate(count, (int i) => today.add(Duration(days: i)));
}

/// "٤.٨" بالنجوم.
String ratingText(double value) => value <= 0 ? '—' : value.toStringAsFixed(1);

String initials(String name) {
  final List<String> parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((String part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) {
    return '؟';
  }
  if (parts.length == 1) {
    return parts.first.substring(0, 1);
  }
  return parts.first.substring(0, 1) + parts[1].substring(0, 1);
}
