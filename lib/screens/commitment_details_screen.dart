import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/commitment_payment.dart';
import '../models/expense.dart';
import '../providers/expense_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_colors.dart';
import '../utils/formatters.dart';
import 'add_edit_expense_sheet.dart';

/// Dedicated, isolated ledger screen for a fixed commitment (سلفة أو قسط).
/// Displays total amount, paid amount, remaining balance, and a list of
/// monthly payment notes that can be added, edited, or deleted independently
/// of regular monthly expenses.
class CommitmentDetailsScreen extends StatefulWidget {
  final Expense commitment;

  const CommitmentDetailsScreen({super.key, required this.commitment});

  @override
  State<CommitmentDetailsScreen> createState() =>
      _CommitmentDetailsScreenState();
}

class _CommitmentDetailsScreenState extends State<CommitmentDetailsScreen> {
  List<CommitmentPayment> _payments = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadPayments();
  }

  Future<void> _loadPayments() async {
    final ep = context.read<ExpenseProvider>();
    final list = await ep.getCommitmentPayments(widget.commitment.id);
    if (mounted) {
      setState(() {
        _payments = list;
        _loading = false;
      });
    }
  }

  Future<void> _showAddEditPaymentDialog({CommitmentPayment? existing}) async {
    final c = AppColors.of(context);
    final ep = context.read<ExpenseProvider>();
    final amountCtrl = TextEditingController(
      text: existing != null
          ? (existing.amount == existing.amount.truncateToDouble()
              ? existing.amount.toInt().toString()
              : existing.amount.toString())
          : '',
    );
    final noteCtrl = TextEditingController(
      text: existing?.note ??
          'تسديد شهر ${Formatters.monthName(DateTime.now().month)}',
    );
    var selectedDate = existing?.dateTime ?? DateTime.now();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'تسجيل دفعة تسديد' : 'تعديل الدفعة'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: amountCtrl,
                autofocus: existing == null,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,٠-٩]')),
                ],
                style: TextStyle(
                  color: c.gold,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
                decoration: const InputDecoration(
                  labelText: 'مبلغ الدفعة *',
                  suffixText: 'د.ع',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'ملاحظة (مثال: تسديد شهر ديسمبر)',
                ),
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: selectedDate,
                    firstDate: DateTime(2015),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) {
                    setDialogState(() {
                      selectedDate = DateTime(
                        picked.year,
                        picked.month,
                        picked.day,
                        selectedDate.hour,
                        selectedDate.minute,
                      );
                    });
                  }
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: c.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: c.surfaceBorder),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_today_rounded,
                          size: 16, color: c.gold),
                      const SizedBox(width: 8),
                      Text(Formatters.formatDateFull(selectedDate)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('إلغاء', style: TextStyle(color: c.textSecondary)),
            ),
            FilledButton(
              onPressed: () {
                final raw = Formatters.toWesternDigits(amountCtrl.text)
                    .replaceAll(',', '')
                    .trim();
                final amt = double.tryParse(raw);
                if (amt == null || amt <= 0) return;
                Navigator.pop(ctx, true);
              },
              style: FilledButton.styleFrom(
                backgroundColor: c.gold,
                foregroundColor: const Color(0xFF0B0D10),
              ),
              child: Text(existing == null ? 'حفظ الدفعة' : 'حفظ التعديل'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      final raw = Formatters.toWesternDigits(amountCtrl.text)
          .replaceAll(',', '')
          .trim();
      final amt = double.parse(raw);
      if (existing == null) {
        await ep.addCommitmentPayment(
          commitmentId: widget.commitment.id,
          amount: amt,
          note: noteCtrl.text,
          dateTime: selectedDate,
        );
      } else {
        await ep.updateCommitmentPayment(
          existing.copyWith(
            amount: amt,
            note: noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim(),
            clearNote: noteCtrl.text.trim().isEmpty,
            dateTime: selectedDate,
          ),
        );
      }
      await _loadPayments();
    }
  }

  Future<void> _deletePayment(CommitmentPayment payment) async {
    final c = AppColors.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف هذه الدفعة؟'),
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
    if (ok == true && mounted) {
      await context.read<ExpenseProvider>().deleteCommitmentPayment(payment.id);
      await _loadPayments();
    }
  }

  Future<void> _deleteCommitment(Expense current) async {
    final c = AppColors.of(context);
    final ep = context.read<ExpenseProvider>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف السلفة / القسط؟'),
        content: const Text(
          'سيتم حذف هذه الملاحظة وجميع دفعات التسديد بداخلها.',
        ),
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
    if (ok == true && mounted) {
      await ep.deleteExpense(current.id);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final ep = context.watch<ExpenseProvider>();
    final sp = context.watch<SettingsProvider>();
    final ar = sp.settings.useArabicNumerals;

    final current = ep.pinnedExpenses
            .followedBy(ep.regularExpenses)
            .where((e) => e.id == widget.commitment.id)
            .firstOrNull ??
        widget.commitment;
    final cat = ep.categoryFor(current.categoryId);

    final totalPaid = _payments.fold<double>(0, (sum, p) => sum + p.amount);
    final remaining = (current.amount - totalPaid).clamp(0.0, double.infinity);
    final progress =
        current.amount > 0 ? (totalPaid / current.amount).clamp(0.0, 1.0) : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: Text(current.title),
        actions: [
          IconButton(
            icon: Icon(Icons.edit_outlined, color: c.gold),
            tooltip: 'تعديل',
            onPressed: () => AddEditExpenseSheet.show(
              context,
              existing: current,
              forcePinned: true,
            ),
          ),
          IconButton(
            icon: Icon(Icons.delete_outline_rounded, color: c.danger),
            tooltip: 'حذف',
            onPressed: () => _deleteCommitment(current),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: c.surfaceBorder),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Text(cat.emoji, style: const TextStyle(fontSize: 26)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'المبلغ الكلي',
                              style: TextStyle(
                                color: c.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              Formatters.formatAmount(
                                current.amount,
                                useArabicNumerals: ar,
                              ),
                              style: TextStyle(
                                color: c.gold,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 7,
                      backgroundColor: c.surfaceElevated,
                      valueColor: AlwaysStoppedAnimation(c.cyan),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'المسدّد',
                            style: TextStyle(
                              color: c.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            Formatters.formatAmount(
                              totalPaid,
                              useArabicNumerals: ar,
                            ),
                            style: TextStyle(
                              color: c.success,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'المتبقي',
                            style: TextStyle(
                              color: c.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            Formatters.formatAmount(
                              remaining,
                              useArabicNumerals: ar,
                            ),
                            style: TextStyle(
                              color: c.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'سجل الدفعات (${_payments.length})',
                  style: TextStyle(
                    color: c.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _showAddEditPaymentDialog(),
                  style: FilledButton.styleFrom(
                    backgroundColor: c.gold,
                    foregroundColor: const Color(0xFF0B0D10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text(
                    'تسجيل دفعة',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _payments.isEmpty
                    ? Center(
                        child: Text(
                          'لم يتم تسجيل أي دفعات تسديد بعد',
                          style: TextStyle(
                            color: c.textSecondary,
                            fontSize: 14,
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
                        itemCount: _payments.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final p = _payments[index];
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: c.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: c.surfaceBorder),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.check_circle_outline_rounded,
                                  color: c.success,
                                  size: 22,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        p.note ?? 'دفعة تسديد',
                                        style: TextStyle(
                                          color: c.textPrimary,
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        Formatters.formatDateFull(
                                          p.dateTime,
                                          useArabicNumerals: ar,
                                        ),
                                        style: TextStyle(
                                          color: c.textSecondary,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  Formatters.formatAmount(
                                    p.amount,
                                    useArabicNumerals: ar,
                                  ),
                                  style: TextStyle(
                                    color: c.gold,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                IconButton(
                                  icon: Icon(
                                    Icons.edit_outlined,
                                    size: 18,
                                    color: c.textSecondary,
                                  ),
                                  onPressed: () =>
                                      _showAddEditPaymentDialog(existing: p),
                                ),
                                IconButton(
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 18,
                                    color: c.danger,
                                  ),
                                  onPressed: () => _deletePayment(p),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
