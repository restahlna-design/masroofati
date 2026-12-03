import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../models/category_item.dart';
import '../models/commitment_payment.dart';
import '../models/expense.dart';

enum PinActionResult { pinned, unpinned, limitReached }

class ExpenseProvider extends ChangeNotifier {
  final DatabaseHelper _db;

  ExpenseProvider({DatabaseHelper? db}) : _db = db ?? DatabaseHelper.instance;

  static const int _pageSize = 40;

  List<Expense> _pinnedExpenses = [];
  List<Expense> _regularExpenses = [];
  List<CategoryItem> _categories = [];
  Map<String, CategoryItem> _categoriesById = {};
  Map<String, double> _commitmentPaidTotals = {};
  MonthlyStats _monthlyStats = MonthlyStats.empty;
  double _monthlyTotal = 0.0;

  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  ExpenseTimeFilter _timeFilter = ExpenseTimeFilter.thisMonth;
  ExpenseSortOrder _sortOrder = ExpenseSortOrder.newestFirst;
  String? _selectedCategoryId;
  String _searchQuery = '';

  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;

  List<Expense> get pinnedExpenses => _pinnedExpenses;
  List<Expense> get regularExpenses => _regularExpenses;
  List<CategoryItem> get categories => _categories;
  Map<String, CategoryItem> get categoriesById => _categoriesById;
  Map<String, double> get commitmentPaidTotals => _commitmentPaidTotals;
  double paidForCommitment(String id) => _commitmentPaidTotals[id] ?? 0.0;
  MonthlyStats get monthlyStats => _monthlyStats;
  double get monthlyTotal => _monthlyTotal;
  DateTime get selectedMonth => _selectedMonth;
  ExpenseTimeFilter get timeFilter => _timeFilter;
  ExpenseSortOrder get sortOrder => _sortOrder;
  String? get selectedCategoryId => _selectedCategoryId;
  String get searchQuery => _searchQuery;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMore => _hasMore;

  CategoryItem categoryFor(String id) {
    return _categoriesById[id] ??
        _categoriesById['other'] ??
        CategoryItem.defaults.last;
  }

  Future<void> init() async {
    _isLoading = true;
    notifyListeners();
    await _loadCategories();
    await refreshAll();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> _loadCategories() async {
    _categories = await _db.getCategories();
    _categoriesById = {for (final c in _categories) c.id: c};
  }

  Future<void> refreshAll() async {
    _pinnedExpenses = await _db.getPinnedExpenses();
    _commitmentPaidTotals = await _db.getAllCommitmentPaidTotals();
    _monthlyTotal = await _db.getMonthlyTotal(
      _selectedMonth.year,
      _selectedMonth.month,
    );
    _monthlyStats = await _db.getMonthlyStats(
      _selectedMonth.year,
      _selectedMonth.month,
    );
    await _loadFirstPage();
    notifyListeners();
  }

  Future<void> _loadFirstPage() async {
    _hasMore = true;
    final items = await _db.getExpenses(
      year: _selectedMonth.year,
      month: _selectedMonth.month,
      timeFilter: _timeFilter,
      sortOrder: _sortOrder,
      categoryId: _selectedCategoryId,
      searchQuery: _searchQuery,
      limit: _pageSize,
      offset: 0,
    );
    _regularExpenses = items;
    if (items.length < _pageSize) {
      _hasMore = false;
    }
  }

  Future<void> loadMore() async {
    if (_isLoadingMore || !_hasMore) return;
    _isLoadingMore = true;
    notifyListeners();

    final more = await _db.getExpenses(
      year: _selectedMonth.year,
      month: _selectedMonth.month,
      timeFilter: _timeFilter,
      sortOrder: _sortOrder,
      categoryId: _selectedCategoryId,
      searchQuery: _searchQuery,
      limit: _pageSize,
      offset: _regularExpenses.length,
    );
    _regularExpenses.addAll(more);
    if (more.length < _pageSize) {
      _hasMore = false;
    }
    _isLoadingMore = false;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Filters & Month Selection
  // ---------------------------------------------------------------------------

  Future<void> selectMonth(DateTime month) async {
    _selectedMonth = DateTime(month.year, month.month);
    _timeFilter = ExpenseTimeFilter.thisMonth;
    await refreshAll();
  }

  Future<void> setSearchQuery(String query) async {
    _searchQuery = query;
    await _loadFirstPage();
    notifyListeners();
  }

  Future<void> setFilters({
    ExpenseTimeFilter? timeFilter,
    ExpenseSortOrder? sortOrder,
    String? categoryId,
    bool clearCategory = false,
  }) async {
    if (timeFilter != null) _timeFilter = timeFilter;
    if (sortOrder != null) _sortOrder = sortOrder;
    if (clearCategory) {
      _selectedCategoryId = null;
    } else if (categoryId != null) {
      _selectedCategoryId = categoryId;
    }
    await _loadFirstPage();
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Expense Operations
  // ---------------------------------------------------------------------------

  Future<void> addExpense({
    required String title,
    required double amount,
    required String categoryId,
    String? note,
    required DateTime dateTime,
    bool isPinned = false,
  }) async {
    final now = DateTime.now();
    final expense = Expense(
      id: 'exp_${now.microsecondsSinceEpoch}',
      title: title.trim(),
      amount: amount,
      categoryId: categoryId,
      note: (note != null && note.trim().isNotEmpty) ? note.trim() : null,
      dateTime: dateTime,
      isPinned: isPinned,
      createdAt: now,
      updatedAt: now,
    );
    await _db.insertExpense(expense);
    await refreshAll();
  }

  Future<void> insertExistingExpense(Expense expense) async {
    await _db.insertExpense(expense);
    await refreshAll();
  }

  Future<void> updateExpense(Expense updated) async {
    await _db.updateExpense(updated.copyWith(updatedAt: DateTime.now()));
    await refreshAll();
  }

  Future<void> deleteExpense(String id) async {
    await _db.deleteExpense(id);
    await refreshAll();
  }

  Future<int> deleteSelectedMonthRegularExpenses() async {
    final count = await _db.deleteMonthRegularExpenses(
      _selectedMonth.year,
      _selectedMonth.month,
    );
    await refreshAll();
    return count;
  }

  Future<PinActionResult> togglePin(Expense expense) async {
    if (expense.isPinned) {
      await _db.updateExpense(
        expense.copyWith(isPinned: false, updatedAt: DateTime.now()),
      );
      await refreshAll();
      return PinActionResult.unpinned;
    }

    final currentCount = await _db.getPinnedCount();
    if (currentCount >= DatabaseHelper.maxPinnedCount) {
      return PinActionResult.limitReached;
    }

    await _db.updateExpense(
      expense.copyWith(isPinned: true, updatedAt: DateTime.now()),
    );
    await refreshAll();
    return PinActionResult.pinned;
  }

  // ---------------------------------------------------------------------------
  // Commitment Payments (Isolated Ledger)
  // ---------------------------------------------------------------------------

  Future<List<CommitmentPayment>> getCommitmentPayments(String commitmentId) {
    return _db.getCommitmentPayments(commitmentId);
  }

  Future<void> addCommitmentPayment({
    required String commitmentId,
    required double amount,
    String? note,
    required DateTime dateTime,
  }) async {
    final now = DateTime.now();
    final payment = CommitmentPayment(
      id: 'cp_${now.microsecondsSinceEpoch}',
      commitmentId: commitmentId,
      amount: amount,
      note: (note != null && note.trim().isNotEmpty) ? note.trim() : null,
      dateTime: dateTime,
      createdAt: now,
      updatedAt: now,
    );
    await _db.insertCommitmentPayment(payment);
    await refreshAll();
  }

  Future<void> updateCommitmentPayment(CommitmentPayment updated) async {
    await _db.updateCommitmentPayment(
      updated.copyWith(updatedAt: DateTime.now()),
    );
    await refreshAll();
  }

  Future<void> deleteCommitmentPayment(String id) async {
    await _db.deleteCommitmentPayment(id);
    await refreshAll();
  }

  // ---------------------------------------------------------------------------
  // Categories Operations
  // ---------------------------------------------------------------------------

  Future<void> addCustomCategory({
    required String name,
    required String emoji,
    required int colorValue,
  }) async {
    final cat = CategoryItem(
      id: 'cat_${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim(),
      emoji: emoji,
      iconCodePoint: 0xe148, // Icons.category_rounded
      colorValue: colorValue,
      isCustom: true,
      sortOrder: _categories.length,
    );
    await _db.insertCategory(cat);
    await _loadCategories();
    notifyListeners();
  }

  Future<void> deleteCustomCategory(String id) async {
    await _db.deleteCategory(id);
    await _loadCategories();
    await refreshAll();
  }

  // ---------------------------------------------------------------------------
  // Backup / Import / Reset
  // ---------------------------------------------------------------------------

  Future<List<Expense>> getAllExpensesForBackup() {
    return _db.getAllExpenses();
  }

  Future<List<CommitmentPayment>> getAllCommitmentPaymentsForBackup() {
    return _db.getAllCommitmentPayments();
  }

  Future<void> restoreBackup({
    required List<Expense> expenses,
    required List<CategoryItem> categories,
    List<CommitmentPayment> commitmentPayments = const [],
    required bool replaceExisting,
  }) async {
    await _db.restoreData(
      expenses: expenses,
      categories: categories,
      commitmentPayments: commitmentPayments,
      replaceExisting: replaceExisting,
    );
    await _loadCategories();
    await refreshAll();
  }

  Future<void> importJsonExpenses(List<Expense> expenses) async {
    await _db.restoreData(
      expenses: expenses,
      categories: _categories,
      replaceExisting: false,
    );
    await refreshAll();
  }

  Future<void> deleteAllData() async {
    await _db.deleteAllData();
    await _loadCategories();
    await refreshAll();
  }
}
