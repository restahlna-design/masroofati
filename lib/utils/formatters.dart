import 'package:intl/intl.dart';

class Formatters {
  static const List<String> arabicMonths = [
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

  static String toArabicDigits(String input) {
    const western = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    const eastern = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    var result = input;
    for (var i = 0; i < western.length; i++) {
      result = result.replaceAll(western[i], eastern[i]);
    }
    return result;
  }

  static String toWesternDigits(String input) {
    const eastern = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    const persian = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    var result = input;
    for (var i = 0; i < 10; i++) {
      result = result.replaceAll(eastern[i], '$i');
      result = result.replaceAll(persian[i], '$i');
    }
    return result;
  }

  static String formatAmount(
    double amount, {
    String currencySymbol = 'د.ع',
    bool useArabicNumerals = false,
    bool includeCurrency = true,
  }) {
    final isWhole = amount == amount.truncateToDouble();
    final formatter = isWhole
        ? NumberFormat('#,##0', 'en_US')
        : NumberFormat('#,##0.##', 'en_US');
    var formatted = formatter.format(amount);
    if (useArabicNumerals) {
      formatted = toArabicDigits(formatted);
    }
    return includeCurrency ? '$formatted $currencySymbol' : formatted;
  }

  static String monthName(int month) {
    return arabicMonths[(month - 1).clamp(0, 11)];
  }

  static String monthYearLabel(DateTime date, {bool useArabicNumerals = false}) {
    final year = useArabicNumerals ? toArabicDigits('${date.year}') : '${date.year}';
    return '${monthName(date.month)} $year';
  }

  static String formatTime(DateTime dt, {bool useArabicNumerals = false}) {
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour < 12 ? 'ص' : 'م';
    var str = '$hour12:$minute $period';
    if (useArabicNumerals) {
      str = toArabicDigits(str);
    }
    return str;
  }

  static String formatDateShort(DateTime dt, {bool useArabicNumerals = false}) {
    final day = dt.day.toString().padLeft(2, '0');
    final m = monthName(dt.month);
    var str = '$day $m';
    if (useArabicNumerals) {
      str = toArabicDigits(str);
    }
    return str;
  }

  static String formatDateFull(DateTime dt, {bool useArabicNumerals = false}) {
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final year = dt.year;
    var str = '$day/$month/$year';
    if (useArabicNumerals) {
      str = toArabicDigits(str);
    }
    return str;
  }

  /// Returns e.g. "اليوم — 11:30 ص", "أمس — 8:20 م", or "01 ديسمبر — 2:15 م".
  static String formatRelativeDateTime(
    DateTime dt, {
    bool useArabicNumerals = false,
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final target = DateTime(dt.year, dt.month, dt.day);

    final String datePart;
    if (target == today) {
      datePart = 'اليوم';
    } else if (target == yesterday) {
      datePart = 'أمس';
    } else if (dt.year == now.year) {
      datePart = formatDateShort(dt, useArabicNumerals: useArabicNumerals);
    } else {
      datePart = formatDateFull(dt, useArabicNumerals: useArabicNumerals);
    }

    final timePart = formatTime(dt, useArabicNumerals: useArabicNumerals);
    return '$datePart — $timePart';
  }
}
