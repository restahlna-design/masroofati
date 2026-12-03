import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/expense.dart';
import '../providers/expense_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_colors.dart';
import '../utils/formatters.dart';
import 'add_edit_expense_sheet.dart';

class ExpenseDetailsScreen extends StatelessWidget {
  final Expense expense;

  const ExpenseDetailsScreen({super.key, required this.expense});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final ep = context.watch<ExpenseProvider>();
    final sp = context.watch<SettingsProvider>();

    // Keep live copy if edited while viewing
    final current = ep.pinnedExpenses
            .followedBy(ep.regularExpenses)
            .where((e) => e.id == expense.id)
            .firstOrNull ??
        expense;
    final cat = ep.categoryFor(current.categoryId);

    return Scaffold(
      appBar: AppBar(
        title: const Text('تفاصيل المصروف'),
        actions: [
          IconButton(
            icon: Icon(
              current.isPinned
                  ? Icons.push_pin_rounded
                  : Icons.push_pin_outlined,
              color: current.isPinned ? c.gold : c.textSecondary,
            ),
            tooltip: current.isPinned ? 'إلغاء التثبيت' : 'تثبيت',
            onPressed: () async {
              final res = await ep.togglePin(current);
              if (!context.mounted) return;
              if (res == PinActionResult.limitReached) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('يمكن تثبيت 4 ملاحظات فقط.')),
                );
              }
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: c.surfaceBorder),
              ),
              child: Column(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: cat.color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Center(
                      child: Text(cat.emoji, style: const TextStyle(fontSize: 30)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    current.title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: c.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    Formatters.formatAmount(
                      current.amount,
                      currencySymbol: sp.settings.currencySymbol,
                      useArabicNumerals: sp.settings.useArabicNumerals,
                    ),
                    style: TextStyle(
                      color: c.gold,
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: c.surfaceElevated,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: c.surfaceBorder),
                    ),
                    child: Text(
                      '${cat.emoji} ${cat.name}',
                      style: TextStyle(
                        color: c.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: c.surfaceBorder),
              ),
              child: Column(
                children: [
                  _DetailRow(
                    icon: Icons.calendar_today_rounded,
                    label: 'التاريخ',
                    value: Formatters.formatDateFull(
                      current.dateTime,
                      useArabicNumerals: sp.settings.useArabicNumerals,
                    ),
                  ),
                  Divider(color: c.surfaceBorder, height: 24),
                  _DetailRow(
                    icon: Icons.access_time_rounded,
                    label: 'الوقت',
                    value: Formatters.formatTime(
                      current.dateTime,
                      useArabicNumerals: sp.settings.useArabicNumerals,
                    ),
                  ),
                  if (current.note != null && current.note!.isNotEmpty) ...[
                    Divider(color: c.surfaceBorder, height: 24),
                    _DetailRow(
                      icon: Icons.notes_rounded,
                      label: 'الملاحظات',
                      value: current.note!,
                    ),
                  ],
                ],
              ),
            ),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _confirmDelete(context, ep, current),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: c.danger,
                      side: BorderSide(color: c.danger.withValues(alpha: 0.5)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text(
                      'حذف',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: () => AddEditExpenseSheet.show(
                      context,
                      existing: current,
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: c.gold,
                      foregroundColor: const Color(0xFF0B0D10),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.edit_rounded),
                    label: const Text(
                      'تعديل',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    ExpenseProvider ep,
    Expense target,
  ) async {
    final c = AppColors.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('هل تريد حذف هذه الملاحظة؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('إلغاء', style: TextStyle(color: c.textSecondary)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: c.danger),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await ep.deleteExpense(target.id);
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('تم حذف المصروف'),
            action: SnackBarAction(
              label: 'تراجع',
              onPressed: () => ep.insertExistingExpense(target),
            ),
          ),
        );
      }
    }
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: c.gold),
        const SizedBox(width: 10),
        Text(
          label,
          style: TextStyle(color: c.textSecondary, fontSize: 13.5),
        ),
        const Spacer(),
        Flexible(
          flex: 2,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              color: c.textPrimary,
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
