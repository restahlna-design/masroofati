import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../database/database_helper.dart';
import '../models/expense.dart';
import '../providers/expense_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_colors.dart';
import '../utils/formatters.dart';

class AddEditExpenseSheet extends StatefulWidget {
  final Expense? existing;
  final bool forcePinned;

  const AddEditExpenseSheet({
    super.key,
    this.existing,
    this.forcePinned = false,
  });

  /// Shows a simple 2-option chooser when pressing the + button:
  /// 1) إنشاء مصروف (monthly expense)
  /// 2) إنشاء قسط أو سلفة (isolated fixed commitment in الثوابت)
  static Future<void> showAddChooser(BuildContext context) async {
    final c = AppColors.of(context);
    await showModalBottomSheet(
      context: context,
      backgroundColor: c.surface,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.surfaceBorder,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'إضافة جديدة',
                style: TextStyle(
                  color: c.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              _ChooserTile(
                c: c,
                icon: Icons.receipt_long_rounded,
                accent: c.gold,
                title: 'إنشاء مصروف',
                subtitle: 'يُضاف إلى مصاريف الشهر الحالي',
                onTap: () {
                  Navigator.pop(ctx);
                  show(context, forcePinned: false);
                },
              ),
              const SizedBox(height: 10),
              _ChooserTile(
                c: c,
                icon: Icons.account_balance_wallet_rounded,
                accent: c.cyan,
                title: 'إنشاء قسط أو سلفة',
                subtitle: 'يُثبّت في الثوابت بسجل دفعات شهري مستقل',
                onTap: () {
                  Navigator.pop(ctx);
                  show(context, forcePinned: true);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Future<void> show(
    BuildContext context, {
    Expense? existing,
    bool forcePinned = false,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddEditExpenseSheet(
        existing: existing,
        forcePinned: forcePinned,
      ),
    );
  }

  @override
  State<AddEditExpenseSheet> createState() => _AddEditExpenseSheetState();
}

class _AddEditExpenseSheetState extends State<AddEditExpenseSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  late String _categoryId;
  late DateTime _dateTime;
  late bool _isPinned;
  bool _saving = false;

  bool get isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleController = TextEditingController(text: e?.title ?? '');
    _amountController = TextEditingController(
      text: e != null
          ? (e.amount == e.amount.truncateToDouble()
              ? e.amount.toInt().toString()
              : e.amount.toString())
          : '',
    );
    _noteController = TextEditingController(text: e?.note ?? '');
    _categoryId = e?.categoryId ?? (widget.forcePinned ? 'advance' : 'other');
    _dateTime = e?.dateTime ?? DateTime.now();
    _isPinned = widget.forcePinned || (e?.isPinned ?? false);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateTime,
      firstDate: DateTime(2015),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _dateTime = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _dateTime.hour,
          _dateTime.minute,
        );
      });
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dateTime),
    );
    if (picked != null) {
      setState(() {
        _dateTime = DateTime(
          _dateTime.year,
          _dateTime.month,
          _dateTime.day,
          picked.hour,
          picked.minute,
        );
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _saving) return;

    final rawAmount = Formatters.toWesternDigits(_amountController.text)
        .replaceAll(',', '')
        .replaceAll(' ', '')
        .trim();
    final amount = double.tryParse(rawAmount);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى إدخال مبلغ صحيح')),
      );
      return;
    }

    setState(() => _saving = true);
    final ep = context.read<ExpenseProvider>();

    if (_isPinned && (widget.existing == null || !widget.existing!.isPinned)) {
      if (ep.pinnedExpenses.length >= DatabaseHelper.maxPinnedCount) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('يمكن تثبيت 4 ملاحظات فقط.')),
        );
        return;
      }
    }

    if (isEditing) {
      await ep.updateExpense(
        widget.existing!.copyWith(
          title: _titleController.text.trim(),
          amount: amount,
          categoryId: _categoryId,
          note: _noteController.text.trim().isEmpty
              ? null
              : _noteController.text.trim(),
          clearNote: _noteController.text.trim().isEmpty,
          dateTime: _dateTime,
          isPinned: _isPinned,
        ),
      );
    } else {
      await ep.addExpense(
        title: _titleController.text.trim(),
        amount: amount,
        categoryId: _categoryId,
        note: _noteController.text,
        dateTime: _dateTime,
        isPinned: _isPinned,
      );
    }

    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final ep = context.watch<ExpenseProvider>();
    final sp = context.watch<SettingsProvider>();
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: Border(top: BorderSide(color: c.surfaceBorder)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.surfaceBorder,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isEditing
                        ? (widget.forcePinned
                            ? 'تعديل القسط / السلفة'
                            : 'تعديل المصروف')
                        : (widget.forcePinned
                            ? 'إنشاء قسط أو سلفة'
                            : 'إضافة مصروف جديد'),
                    style: TextStyle(
                      color: c.textPrimary,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close_rounded, color: c.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _titleController,
                autofocus: !isEditing,
                textInputAction: TextInputAction.next,
                style: TextStyle(color: c.textPrimary, fontSize: 15.5),
                decoration: const InputDecoration(
                  labelText: 'وصف المصروف *',
                  hintText: 'مثال: شراء مواد للبيت، بنزين، غداء...',
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'يرجى كتابة وصف المصروف';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,٠-٩]')),
                ],
                style: TextStyle(
                  color: c.gold,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
                decoration: InputDecoration(
                  labelText: 'المبلغ *',
                  hintText: '25000',
                  suffixText: sp.settings.currencySymbol,
                  suffixStyle: TextStyle(
                    color: c.goldDim,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'يرجى إدخال المبلغ';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              Text(
                'التصنيف',
                style: TextStyle(
                  color: c.textSecondary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 42,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: ep.categories.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final cat = ep.categories[index];
                    final selected = cat.id == _categoryId;
                    return ChoiceChip(
                      selected: selected,
                      onSelected: (_) => setState(() => _categoryId = cat.id),
                      backgroundColor: c.surfaceElevated,
                      selectedColor: c.gold.withValues(alpha: 0.18),
                      side: BorderSide(
                        color: selected ? c.gold : c.surfaceBorder,
                      ),
                      label: Text(
                        '${cat.emoji} ${cat.name}',
                        style: TextStyle(
                          color: selected ? c.gold : c.textPrimary,
                          fontSize: 12.5,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: _pickDate,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: c.surfaceElevated,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: c.surfaceBorder),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.calendar_today_rounded,
                                size: 16, color: c.gold),
                            const SizedBox(width: 8),
                            Text(
                              Formatters.formatDateFull(
                                _dateTime,
                                useArabicNumerals: sp.settings.useArabicNumerals,
                              ),
                              style: TextStyle(
                                color: c.textPrimary,
                                fontSize: 13.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: InkWell(
                      onTap: _pickTime,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: c.surfaceElevated,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: c.surfaceBorder),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.access_time_rounded,
                                size: 16, color: c.cyan),
                            const SizedBox(width: 8),
                            Text(
                              Formatters.formatTime(
                                _dateTime,
                                useArabicNumerals: sp.settings.useArabicNumerals,
                              ),
                              style: TextStyle(
                                color: c.textPrimary,
                                fontSize: 13.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _noteController,
                maxLines: 2,
                style: TextStyle(color: c.textPrimary, fontSize: 14),
                decoration: const InputDecoration(
                  labelText: 'ملاحظات إضافية (اختياري)',
                  hintText: 'أي تفاصيل إضافية...',
                ),
              ),
              if (!widget.forcePinned) ...[
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'تثبيت في الثوابت',
                    style: TextStyle(
                      color: c.textPrimary,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'تبقى ظاهرة في أعلى التطبيق (بحد أقصى 4)',
                    style: TextStyle(color: c.textSecondary, fontSize: 12),
                  ),
                  value: _isPinned,
                  activeThumbColor: c.gold,
                  onChanged: (v) => setState(() => _isPinned = v),
                ),
              ],
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                  backgroundColor: c.gold,
                  foregroundColor: const Color(0xFF0B0D10),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  isEditing
                      ? 'حفظ التعديلات'
                      : (widget.forcePinned
                          ? 'حفظ القسط / السلفة'
                          : 'حفظ المصروف'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChooserTile extends StatelessWidget {
  final AppColors c;
  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ChooserTile({
    required this.c,
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: c.surfaceElevated,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: c.surfaceBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: accent, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: c.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: c.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: c.textSecondary),
          ],
        ),
      ),
    );
  }
}
