import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/category_item.dart';
import '../models/expense.dart';
import '../utils/formatters.dart';

class ExportService {
  /// Exports all expenses to a UTF-8 CSV file (with BOM for Excel Arabic support)
  /// and opens the native OS share/save sheet.
  Future<void> exportToCsv({
    required List<Expense> expenses,
    required Map<String, CategoryItem> categoriesById,
    required String currencySymbol,
  }) async {
    final buffer = StringBuffer();
    buffer.writeln('ID,العنوان,المبلغ,العملة,التصنيف,التاريخ,الوقت,مثبت,ملاحظات');

    for (final e in expenses) {
      final catName = categoriesById[e.categoryId]?.name ?? 'أخرى';
      final dateStr = Formatters.formatDateFull(e.dateTime);
      final timeStr = Formatters.formatTime(e.dateTime);
      final escapedTitle = _csvEscape(e.title);
      final escapedNote = _csvEscape(e.note ?? '');
      final escapedCat = _csvEscape(catName);
      buffer.writeln(
        '${e.id},$escapedTitle,${e.amount},$currencySymbol,$escapedCat,$dateStr,$timeStr,${e.isPinned ? "نعم" : "لا"},$escapedNote',
      );
    }

    // UTF-8 BOM + content
    final bytes = <int>[0xEF, 0xBB, 0xBF, ...utf8.encode(buffer.toString())];
    final dir = await getTemporaryDirectory();
    final dateTag = _dateTag();
    final file = File(p.join(dir.path, 'Masroofati_Export_$dateTag.csv'));
    await file.writeAsBytes(bytes, flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'text/csv')],
        subject: 'تصدير مصروفاتي (CSV)',
      ),
    );
  }

  /// Exports all expenses and categories to a structured JSON file.
  Future<void> exportToJson({
    required List<Expense> expenses,
    required List<CategoryItem> categories,
  }) async {
    final payload = {
      'app': 'مصروفاتي',
      'exportedAt': DateTime.now().toIso8601String(),
      'count': expenses.length,
      'categories': categories.map((c) => c.toJson()).toList(),
      'expenses': expenses.map((e) => e.toJson()).toList(),
    };

    final jsonStr = const JsonEncoder.withIndent('  ').convert(payload);
    final dir = await getTemporaryDirectory();
    final dateTag = _dateTag();
    final file = File(p.join(dir.path, 'Masroofati_Export_$dateTag.json'));
    await file.writeAsString(jsonStr, flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/json')],
        subject: 'تصدير مصروفاتي (JSON)',
      ),
    );
  }

  /// Imports expenses from a JSON file exported by this app.
  List<Expense> parseImportedJson(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is Map<String, dynamic> && decoded['expenses'] is List) {
      final list = decoded['expenses'] as List;
      return list
          .map((item) => Expense.fromJson(item as Map<String, dynamic>))
          .toList();
    }
    throw const FormatException('ملف JSON غير صالح');
  }

  String _csvEscape(String value) {
    final cleaned = value.replaceAll('\r\n', ' ').replaceAll('\n', ' ');
    if (cleaned.contains(',') || cleaned.contains('"')) {
      return '"${cleaned.replaceAll('"', '""')}"';
    }
    return cleaned;
  }

  String _dateTag() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }
}
