import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../database/database_helper.dart';
import '../models/expense.dart';
import '../providers/expense_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_colors.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state.dart';
import '../widgets/expense_card.dart';
import '../widgets/monthly_summary_card.dart';
import '../widgets/pinned_section.dart';
import 'add_edit_expense_sheet.dart';
import 'commitment_details_screen.dart';
import 'expense_details_screen.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onOpenSettings;

  const HomeScreen({super.key, required this.onOpenSettings});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  bool _showSearch = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 220) {
      context.read<ExpenseProvider>().loadMore();
    }
  }

  Future<void> _confirmDelete(Expense expense) async {
    final c = AppColors.of(context);
    final ep = context.read<ExpenseProvider>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('هل تريد حذف هذه الملاحظة؟'),
        content: Text(
          expense.title,
          style: TextStyle(color: c.textSecondary),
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
    if (confirmed == true && mounted) {
      await ep.deleteExpense(expense.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('تم حذف المصروف'),
          action: SnackBarAction(
            label: 'تراجع',
            onPressed: () => ep.insertExistingExpense(expense),
          ),
        ),
      );
    }
  }

  Future<void> _handleTogglePin(Expense expense) async {
    final ep = context.read<ExpenseProvider>();
    final result = await ep.togglePin(expense);
    if (!mounted) return;
    if (result == PinActionResult.limitReached) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يمكن تثبيت 4 ملاحظات فقط.')),
      );
    }
  }

  Future<void> _confirmDeleteMonthExpenses() async {
    final c = AppColors.of(context);
    final ep = context.read<ExpenseProvider>();
    final sp = context.read<SettingsProvider>();
    final monthLabel = Formatters.monthYearLabel(
      ep.selectedMonth,
      useArabicNumerals: sp.settings.useArabicNumerals,
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('حذف مصاريف $monthLabel؟'),
        content: Text(
          'سيتم حذف جميع المصاريف العادية لهذا الشهر فقط.\nالملاحظات المثبتة في "الثوابت" (مثل السلف والأقساط) لن يتم حذفها.',
          style: TextStyle(color: c.textSecondary, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('إلغاء', style: TextStyle(color: c.textSecondary)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: c.danger),
            child: const Text('حذف مصاريف الشهر'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final deleted = await ep.deleteSelectedMonthRegularExpenses();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            deleted > 0
                ? 'تم حذف $deleted مصروف من $monthLabel مع الإبقاء على الثوابت'
                : 'لا توجد مصاريف عادية لحذفها في هذا الشهر',
          ),
        ),
      );
    }
  }

  Future<void> _showMonthPicker() async {
    final c = AppColors.of(context);
    final ep = context.read<ExpenseProvider>();
    final sp = context.read<SettingsProvider>();
    final now = DateTime.now();

    // Generate last 18 months + next 2 months for quick switching
    final months = List.generate(20, (i) {
      return DateTime(now.year, now.month + 2 - i);
    });

    await showModalBottomSheet(
      context: context,
      backgroundColor: c.surface,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: c.surfaceBorder,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'اختر الشهر',
                    style: TextStyle(
                      color: c.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      ep.selectMonth(DateTime(now.year, now.month));
                    },
                    child: Text('الشهر الحالي', style: TextStyle(color: c.gold)),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 300,
              child: ListView.builder(
                itemCount: months.length,
                itemBuilder: (_, index) {
                  final m = months[index];
                  final selected = m.year == ep.selectedMonth.year &&
                      m.month == ep.selectedMonth.month;
                  return ListTile(
                    title: Text(
                      Formatters.monthYearLabel(
                        m,
                        useArabicNumerals: sp.settings.useArabicNumerals,
                      ),
                      style: TextStyle(
                        color: selected ? c.gold : c.textPrimary,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                    trailing: selected
                        ? Icon(Icons.check_circle_rounded, color: c.gold)
                        : null,
                    onTap: () {
                      Navigator.pop(ctx);
                      ep.selectMonth(m);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showFilterSheet() async {
    final c = AppColors.of(context);
    final ep = context.read<ExpenseProvider>();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: c.surface,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'تصفية وترتيب المصاريف',
                          style: TextStyle(
                            color: c.textPrimary,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            ep.setFilters(
                              timeFilter: ExpenseTimeFilter.thisMonth,
                              sortOrder: ExpenseSortOrder.newestFirst,
                              clearCategory: true,
                            );
                            Navigator.pop(ctx);
                          },
                          child: Text(
                            'إعادة ضبط',
                            style: TextStyle(color: c.gold),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'الفترة الزمنية',
                      style: TextStyle(color: c.textSecondary, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _filterChip(
                          c,
                          'هذا الشهر',
                          ep.timeFilter == ExpenseTimeFilter.thisMonth,
                          () {
                            ep.setFilters(timeFilter: ExpenseTimeFilter.thisMonth);
                            setModalState(() {});
                          },
                        ),
                        _filterChip(
                          c,
                          'اليوم',
                          ep.timeFilter == ExpenseTimeFilter.today,
                          () {
                            ep.setFilters(timeFilter: ExpenseTimeFilter.today);
                            setModalState(() {});
                          },
                        ),
                        _filterChip(
                          c,
                          'هذا الأسبوع',
                          ep.timeFilter == ExpenseTimeFilter.thisWeek,
                          () {
                            ep.setFilters(timeFilter: ExpenseTimeFilter.thisWeek);
                            setModalState(() {});
                          },
                        ),
                        _filterChip(
                          c,
                          'الكل',
                          ep.timeFilter == ExpenseTimeFilter.all,
                          () {
                            ep.setFilters(timeFilter: ExpenseTimeFilter.all);
                            setModalState(() {});
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'الترتيب',
                      style: TextStyle(color: c.textSecondary, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _filterChip(
                          c,
                          'الأحدث أولاً',
                          ep.sortOrder == ExpenseSortOrder.newestFirst,
                          () {
                            ep.setFilters(sortOrder: ExpenseSortOrder.newestFirst);
                            setModalState(() {});
                          },
                        ),
                        _filterChip(
                          c,
                          'المصاريف الأعلى',
                          ep.sortOrder == ExpenseSortOrder.highestAmount,
                          () {
                            ep.setFilters(
                                sortOrder: ExpenseSortOrder.highestAmount);
                            setModalState(() {});
                          },
                        ),
                        _filterChip(
                          c,
                          'المصاريف الأقل',
                          ep.sortOrder == ExpenseSortOrder.lowestAmount,
                          () {
                            ep.setFilters(
                                sortOrder: ExpenseSortOrder.lowestAmount);
                            setModalState(() {});
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'التصنيف',
                      style: TextStyle(color: c.textSecondary, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 40,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _filterChip(
                            c,
                            'الكل',
                            ep.selectedCategoryId == null,
                            () {
                              ep.setFilters(clearCategory: true);
                              setModalState(() {});
                            },
                          ),
                          const SizedBox(width: 8),
                          ...ep.categories.map((cat) {
                            return Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: _filterChip(
                                c,
                                '${cat.emoji} ${cat.name}',
                                ep.selectedCategoryId == cat.id,
                                () {
                                  ep.setFilters(categoryId: cat.id);
                                  setModalState(() {});
                                },
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _filterChip(
    AppColors c,
    String label,
    bool selected,
    VoidCallback onTap,
  ) {
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          color: selected ? c.gold : c.textPrimary,
          fontSize: 12.5,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      selected: selected,
      onSelected: (_) => onTap(),
      backgroundColor: c.surfaceElevated,
      selectedColor: c.gold.withValues(alpha: 0.16),
      side: BorderSide(color: selected ? c.gold : c.surfaceBorder),
    );
  }

  void _showAllPinnedSheet() {
    final c = AppColors.of(context);
    final ep = context.read<ExpenseProvider>();
    final sp = context.read<SettingsProvider>();

    showModalBottomSheet(
      context: context,
      backgroundColor: c.surface,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'الثوابت (${ep.pinnedExpenses.length}/4)',
                style: TextStyle(
                  color: c.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              ...ep.pinnedExpenses.map((e) {
                final cat = ep.categoryFor(e.categoryId);
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Text(cat.emoji, style: const TextStyle(fontSize: 22)),
                  title: Text(
                    e.title,
                    style: TextStyle(
                      color: c.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    Formatters.formatAmount(
                      e.amount,
                      currencySymbol: sp.settings.currencySymbol,
                      useArabicNumerals: sp.settings.useArabicNumerals,
                    ),
                    style: TextStyle(color: c.gold, fontWeight: FontWeight.w700),
                  ),
                  trailing: IconButton(
                    icon: Icon(Icons.push_pin_rounded, color: c.gold),
                    tooltip: 'إلغاء التثبيت',
                    onPressed: () {
                      Navigator.pop(ctx);
                      _handleTogglePin(e);
                    },
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CommitmentDetailsScreen(commitment: e),
                      ),
                    );
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final ep = context.watch<ExpenseProvider>();
    final sp = context.watch<SettingsProvider>();

    final sectionTitle = switch (ep.timeFilter) {
      ExpenseTimeFilter.thisMonth =>
        'مصاريف ${Formatters.monthName(ep.selectedMonth.month)}',
      ExpenseTimeFilter.today => 'مصاريف اليوم',
      ExpenseTimeFilter.thisWeek => 'مصاريف هذا الأسبوع',
      ExpenseTimeFilter.all => 'جميع المصاريف',
    };

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        controller: _scrollController,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'مصروفاتي',
                        style: TextStyle(
                          color: c.textPrimary,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Row(
                        children: [
                          _HeaderIconButton(
                            icon: _showSearch
                                ? Icons.search_off_rounded
                                : Icons.search_rounded,
                            onTap: () {
                              setState(() => _showSearch = !_showSearch);
                              if (!_showSearch &&
                                  _searchController.text.isNotEmpty) {
                                _searchController.clear();
                                ep.setSearchQuery('');
                              }
                            },
                          ),
                          const SizedBox(width: 8),
                          _HeaderIconButton(
                            icon: Icons.settings_outlined,
                            onTap: widget.onOpenSettings,
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (_showSearch) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: _searchController,
                      autofocus: true,
                      onChanged: ep.setSearchQuery,
                      style: TextStyle(color: c.textPrimary, fontSize: 14.5),
                      decoration: InputDecoration(
                        hintText: 'ابحث بالاسم، التصنيف، المبلغ، أو الملاحظة...',
                        prefixIcon: Icon(Icons.search_rounded, color: c.gold),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: Icon(
                                  Icons.clear_rounded,
                                  color: c.textSecondary,
                                ),
                                onPressed: () {
                                  _searchController.clear();
                                  ep.setSearchQuery('');
                                },
                              )
                            : null,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  // Monthly Summary Card
                  MonthlySummaryCard(
                    total: ep.monthlyTotal,
                    selectedMonth: ep.selectedMonth,
                    currencySymbol: sp.settings.currencySymbol,
                    useArabicNumerals: sp.settings.useArabicNumerals,
                    onSelectMonth: _showMonthPicker,
                  ),
                  const SizedBox(height: 22),
                  // Pinned Section ("الثوابت")
                  PinnedSection(
                    pinnedExpenses: ep.pinnedExpenses,
                    categoryFor: ep.categoryFor,
                    currencySymbol: sp.settings.currencySymbol,
                    useArabicNumerals: sp.settings.useArabicNumerals,
                    onTap: (e) => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CommitmentDetailsScreen(commitment: e),
                      ),
                    ),
                    onDoubleTap: (e) => AddEditExpenseSheet.show(
                      context,
                      existing: e,
                      forcePinned: true,
                    ),
                    onDelete: _confirmDelete,
                    onTogglePin: _handleTogglePin,
                    onShowAll: _showAllPinnedSheet,
                  ),
                  const SizedBox(height: 22),
                  // Monthly Expenses Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        sectionTitle,
                        style: TextStyle(
                          color: c.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Row(
                        children: [
                          if (ep.regularExpenses.isNotEmpty &&
                              ep.timeFilter == ExpenseTimeFilter.thisMonth)
                            IconButton(
                              onPressed: _confirmDeleteMonthExpenses,
                              tooltip: 'حذف مصاريف الشهر (بدون الثوابت)',
                              icon: Icon(
                                Icons.delete_sweep_outlined,
                                color: c.danger.withValues(alpha: 0.85),
                                size: 22,
                              ),
                            ),
                          IconButton(
                            onPressed: _showFilterSheet,
                            tooltip: 'تصفية وترتيب',
                            icon: Icon(
                              Icons.tune_rounded,
                              color: (ep.selectedCategoryId != null ||
                                      ep.sortOrder !=
                                          ExpenseSortOrder.newestFirst ||
                                      ep.timeFilter !=
                                          ExpenseTimeFilter.thisMonth)
                                  ? c.cyan
                                  : c.gold,
                              size: 22,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
          if (ep.isLoading)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CircularProgressIndicator()),
            )
          else if (ep.regularExpenses.isEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 110),
              sliver: SliverToBoxAdapter(
                child: EmptyState(
                  onAddPressed: () =>
                      AddEditExpenseSheet.showAddChooser(context),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 110),
              sliver: SliverList.separated(
                itemCount: ep.regularExpenses.length + (ep.isLoadingMore ? 1 : 0),
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  if (index >= ep.regularExpenses.length) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  final expense = ep.regularExpenses[index];
                  return ExpenseCard(
                    key: ValueKey(expense.id),
                    expense: expense,
                    category: ep.categoryFor(expense.categoryId),
                    currencySymbol: sp.settings.currencySymbol,
                    useArabicNumerals: sp.settings.useArabicNumerals,
                    isHighlighted: index == 0,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ExpenseDetailsScreen(expense: expense),
                      ),
                    ),
                    onDoubleTap: () =>
                        AddEditExpenseSheet.show(context, existing: expense),
                    onDelete: () => _confirmDelete(expense),
                    onTogglePin: () => _handleTogglePin(expense),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _HeaderIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: c.surfaceBorder),
        ),
        child: Icon(icon, color: c.gold, size: 20),
      ),
    );
  }
}
