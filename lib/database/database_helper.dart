import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/category_item.dart';
import '../models/commitment_payment.dart';
import '../models/expense.dart';

enum ExpenseTimeFilter { all, today, thisWeek, thisMonth }

enum ExpenseSortOrder { newestFirst, highestAmount, lowestAmount }

class MonthlyStats {
  final double total;
  final int count;
  final double highest;
  final double average;
  final Map<String, double> byCategory;

  const MonthlyStats({
    required this.total,
    required this.count,
    required this.highest,
    required this.average,
    required this.byCategory,
  });

  static const empty = MonthlyStats(
    total: 0,
    count: 0,
    highest: 0,
    average: 0,
    byCategory: {},
  );
}

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._();
  DatabaseHelper._();

  static const _dbName = 'masroofati.db';
  static const _dbVersion = 2;
  static const int maxPinnedCount = 4;

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDatabase();
    return _db!;
  }

  /// Allows injecting an in-memory or test database for unit tests.
  void setTestDatabase(Database db) {
    _db = db;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, _dbName);
    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: createSchema,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createCommitmentPaymentsTable(db);
    }
  }

  Future<void> _createCommitmentPaymentsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS commitment_payments (
        id TEXT PRIMARY KEY,
        commitment_id TEXT NOT NULL,
        amount REAL NOT NULL,
        note TEXT,
        date_time INTEGER NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_cp_commitment ON commitment_payments (commitment_id, date_time DESC)',
    );
  }

  Future<void> createSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE expenses (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        amount REAL NOT NULL,
        category_id TEXT NOT NULL,
        note TEXT,
        date_time INTEGER NOT NULL,
        is_pinned INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_expenses_date_pinned ON expenses (is_pinned, date_time DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_expenses_category ON expenses (category_id)',
    );

    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        emoji TEXT NOT NULL,
        icon_code_point INTEGER NOT NULL,
        color_value INTEGER NOT NULL,
        is_custom INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');

    final batch = db.batch();
    for (final cat in CategoryItem.defaults) {
      batch.insert('categories', cat.toMap());
    }
    await batch.commit(noResult: true);

    await _createCommitmentPaymentsTable(db);
  }

  // ---------------------------------------------------------------------------
  // Expenses CRUD
  // ---------------------------------------------------------------------------

  Future<void> insertExpense(Expense expense) async {
    final db = await database;
    await db.insert(
      'expenses',
      expense.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateExpense(Expense expense) async {
    final db = await database;
    await db.update(
      'expenses',
      expense.toMap(),
      where: 'id = ?',
      whereArgs: [expense.id],
    );
  }

  Future<void> deleteExpense(String id) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('expenses', where: 'id = ?', whereArgs: [id]);
      await txn.delete(
        'commitment_payments',
        where: 'commitment_id = ?',
        whereArgs: [id],
      );
    });
  }

  /// Deletes all regular (non-pinned) expenses for the given month/year.
  /// Pinned items ("الثوابت" such as loans & installments) are preserved.
  Future<int> deleteMonthRegularExpenses(int year, int month) async {
    final db = await database;
    final start = DateTime(year, month, 1).millisecondsSinceEpoch;
    final end = DateTime(year, month + 1, 1).millisecondsSinceEpoch;
    return db.delete(
      'expenses',
      where: 'is_pinned = 0 AND date_time >= ? AND date_time < ?',
      whereArgs: [start, end],
    );
  }

  Future<int> getPinnedCount() async {
    final db = await database;
    final res = await db.rawQuery(
      'SELECT COUNT(*) as cnt FROM expenses WHERE is_pinned = 1',
    );
    return Sqflite.firstIntValue(res) ?? 0;
  }

  Future<List<Expense>> getPinnedExpenses() async {
    final db = await database;
    final rows = await db.query(
      'expenses',
      where: 'is_pinned = 1',
      orderBy: 'created_at DESC',
      limit: maxPinnedCount,
    );
    return rows.map(Expense.fromMap).toList();
  }

  Future<List<Expense>> getExpenses({
    required int year,
    required int month,
    ExpenseTimeFilter timeFilter = ExpenseTimeFilter.thisMonth,
    ExpenseSortOrder sortOrder = ExpenseSortOrder.newestFirst,
    String? categoryId,
    String? searchQuery,
    bool includePinned = false,
    int limit = 50,
    int offset = 0,
  }) async {
    final db = await database;
    final whereParts = <String>[];
    final args = <Object?>[];

    if (!includePinned) {
      whereParts.add('is_pinned = 0');
    }

    final now = DateTime.now();
    switch (timeFilter) {
      case ExpenseTimeFilter.thisMonth:
        final start = DateTime(year, month, 1).millisecondsSinceEpoch;
        final end = DateTime(year, month + 1, 1).millisecondsSinceEpoch;
        whereParts.add('date_time >= ? AND date_time < ?');
        args.addAll([start, end]);
      case ExpenseTimeFilter.today:
        final start = DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
        final end = DateTime(now.year, now.month, now.day + 1).millisecondsSinceEpoch;
        whereParts.add('date_time >= ? AND date_time < ?');
        args.addAll([start, end]);
      case ExpenseTimeFilter.thisWeek:
        final startOfToday = DateTime(now.year, now.month, now.day);
        final start = startOfToday.subtract(const Duration(days: 6)).millisecondsSinceEpoch;
        final end = startOfToday.add(const Duration(days: 1)).millisecondsSinceEpoch;
        whereParts.add('date_time >= ? AND date_time < ?');
        args.addAll([start, end]);
      case ExpenseTimeFilter.all:
        break;
    }

    if (categoryId != null && categoryId.isNotEmpty) {
      whereParts.add('category_id = ?');
      args.add(categoryId);
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final q = '%${searchQuery.trim()}%';
      whereParts.add(
        '(title LIKE ? OR note LIKE ? OR CAST(amount AS TEXT) LIKE ? OR category_id IN (SELECT id FROM categories WHERE name LIKE ?))',
      );
      args.addAll([q, q, q, q]);
    }

    final orderBy = switch (sortOrder) {
      ExpenseSortOrder.newestFirst => 'date_time DESC, created_at DESC',
      ExpenseSortOrder.highestAmount => 'amount DESC, date_time DESC',
      ExpenseSortOrder.lowestAmount => 'amount ASC, date_time DESC',
    };

    final rows = await db.query(
      'expenses',
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: orderBy,
      limit: limit,
      offset: offset,
    );
    return rows.map(Expense.fromMap).toList();
  }

  Future<double> getMonthlyTotal(int year, int month) async {
    final db = await database;
    final start = DateTime(year, month, 1).millisecondsSinceEpoch;
    final end = DateTime(year, month + 1, 1).millisecondsSinceEpoch;
    final res = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) as total FROM expenses WHERE is_pinned = 0 AND date_time >= ? AND date_time < ?',
      [start, end],
    );
    return (res.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  Future<MonthlyStats> getMonthlyStats(int year, int month) async {
    final db = await database;
    final start = DateTime(year, month, 1).millisecondsSinceEpoch;
    final end = DateTime(year, month + 1, 1).millisecondsSinceEpoch;

    final summaryRes = await db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(amount), 0) as total,
        COUNT(*) as cnt,
        COALESCE(MAX(amount), 0) as highest,
        COALESCE(AVG(amount), 0) as avg_amt
      FROM expenses
      WHERE is_pinned = 0 AND date_time >= ? AND date_time < ?
      ''',
      [start, end],
    );

    final row = summaryRes.first;
    final count = (row['cnt'] as int?) ?? 0;
    if (count == 0) return MonthlyStats.empty;

    final catRes = await db.rawQuery(
      '''
      SELECT category_id, COALESCE(SUM(amount), 0) as total
      FROM expenses
      WHERE is_pinned = 0 AND date_time >= ? AND date_time < ?
      GROUP BY category_id
      ORDER BY total DESC
      ''',
      [start, end],
    );

    final byCategory = <String, double>{};
    for (final r in catRes) {
      byCategory[r['category_id'] as String] = (r['total'] as num).toDouble();
    }

    return MonthlyStats(
      total: (row['total'] as num).toDouble(),
      count: count,
      highest: (row['highest'] as num).toDouble(),
      average: (row['avg_amt'] as num).toDouble(),
      byCategory: byCategory,
    );
  }

  Future<List<Expense>> getAllExpenses() async {
    final db = await database;
    final rows = await db.query('expenses', orderBy: 'date_time DESC');
    return rows.map(Expense.fromMap).toList();
  }

  // ---------------------------------------------------------------------------
  // Commitment Payments (Isolated Ledger inside Pinned Loans / Installments)
  // ---------------------------------------------------------------------------

  Future<List<CommitmentPayment>> getCommitmentPayments(
    String commitmentId,
  ) async {
    final db = await database;
    final rows = await db.query(
      'commitment_payments',
      where: 'commitment_id = ?',
      whereArgs: [commitmentId],
      orderBy: 'date_time DESC, created_at DESC',
    );
    return rows.map(CommitmentPayment.fromMap).toList();
  }

  Future<Map<String, double>> getAllCommitmentPaidTotals() async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT commitment_id, COALESCE(SUM(amount), 0) as paid FROM commitment_payments GROUP BY commitment_id',
    );
    return {
      for (final r in rows)
        r['commitment_id'] as String: (r['paid'] as num).toDouble(),
    };
  }

  Future<void> insertCommitmentPayment(CommitmentPayment payment) async {
    final db = await database;
    await db.insert(
      'commitment_payments',
      payment.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateCommitmentPayment(CommitmentPayment payment) async {
    final db = await database;
    await db.update(
      'commitment_payments',
      payment.toMap(),
      where: 'id = ?',
      whereArgs: [payment.id],
    );
  }

  Future<void> deleteCommitmentPayment(String id) async {
    final db = await database;
    await db.delete('commitment_payments', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<CommitmentPayment>> getAllCommitmentPayments() async {
    final db = await database;
    final rows = await db.query('commitment_payments', orderBy: 'date_time DESC');
    return rows.map(CommitmentPayment.fromMap).toList();
  }

  // ---------------------------------------------------------------------------
  // Categories CRUD
  // ---------------------------------------------------------------------------

  Future<List<CategoryItem>> getCategories() async {
    final db = await database;
    final rows = await db.query('categories', orderBy: 'sort_order ASC');
    return rows.map(CategoryItem.fromMap).toList();
  }

  Future<void> insertCategory(CategoryItem category) async {
    final db = await database;
    await db.insert(
      'categories',
      category.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteCategory(String id) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.update(
        'expenses',
        {'category_id': 'other'},
        where: 'category_id = ?',
        whereArgs: [id],
      );
      await txn.delete(
        'categories',
        where: 'id = ? AND is_custom = 1',
        whereArgs: [id],
      );
    });
  }

  // ---------------------------------------------------------------------------
  // Backup / Restore / Reset
  // ---------------------------------------------------------------------------

  Future<void> restoreData({
    required List<Expense> expenses,
    required List<CategoryItem> categories,
    List<CommitmentPayment> commitmentPayments = const [],
    required bool replaceExisting,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      if (replaceExisting) {
        await txn.delete('commitment_payments');
        await txn.delete('expenses');
        await txn.delete('categories');
        for (final cat in categories) {
          await txn.insert(
            'categories',
            cat.toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        for (final exp in expenses) {
          await txn.insert(
            'expenses',
            exp.toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        for (final cp in commitmentPayments) {
          await txn.insert(
            'commitment_payments',
            cp.toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      } else {
        // Merge mode: preserve existing, insert or update incoming,
        // and enforce max 4 pinned items safely.
        for (final cat in categories) {
          await txn.insert(
            'categories',
            cat.toMap(),
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        }
        final pinnedRes = await txn.rawQuery(
          'SELECT COUNT(*) as cnt FROM expenses WHERE is_pinned = 1',
        );
        var currentPinned = Sqflite.firstIntValue(pinnedRes) ?? 0;

        for (final exp in expenses) {
          var toInsert = exp;
          if (exp.isPinned && currentPinned >= maxPinnedCount) {
            toInsert = exp.copyWith(isPinned: false);
          } else if (exp.isPinned) {
            currentPinned++;
          }
          await txn.insert(
            'expenses',
            toInsert.toMap(),
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        }
        for (final cp in commitmentPayments) {
          await txn.insert(
            'commitment_payments',
            cp.toMap(),
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        }
      }
    });
  }

  Future<void> deleteAllData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('commitment_payments');
      await txn.delete('expenses');
      await txn.delete('categories');
      for (final cat in CategoryItem.defaults) {
        await txn.insert('categories', cat.toMap());
      }
    });
  }
}
