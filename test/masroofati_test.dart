import 'package:flutter_test/flutter_test.dart';
import 'package:masroofati/database/database_helper.dart';
import 'package:masroofati/models/app_settings.dart';
import 'package:masroofati/models/category_item.dart';
import 'package:masroofati/providers/expense_provider.dart';
import 'package:masroofati/services/backup_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Database db;
  late DatabaseHelper dbHelper;
  late ExpenseProvider provider;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    db = await openDatabase(
      inMemoryDatabasePath,
      version: 1,
      onCreate: (db, version) => DatabaseHelper.instance.createSchema(db, version),
    );
    dbHelper = DatabaseHelper.instance;
    dbHelper.setTestDatabase(db);
    provider = ExpenseProvider(db: dbHelper);
    await provider.init();
  });

  tearDown(() async {
    await db.close();
  });

  test('Add, update, delete expense and auto-recalculate monthly total', () async {
    final dec = DateTime(2026, 12, 3, 12, 30);
    await provider.selectMonth(DateTime(2026, 12));

    await provider.addExpense(
      title: 'مواد غذائية',
      amount: 75000,
      categoryId: 'groceries',
      dateTime: dec,
    );
    expect(provider.regularExpenses.length, 1);
    expect(provider.monthlyTotal, 75000);

    await provider.addExpense(
      title: 'بنزين',
      amount: 30000,
      categoryId: 'fuel',
      dateTime: dec,
    );
    expect(provider.monthlyTotal, 105000);

    final first = provider.regularExpenses.first;
    await provider.updateExpense(first.copyWith(amount: 50000));
    expect(provider.monthlyTotal, 125000);

    await provider.deleteExpense(first.id);
    expect(provider.monthlyTotal, 75000);
  });

  test('Pinning max 4 notes and unpinning works as expected', () async {
    final now = DateTime(2026, 12, 3, 10, 0);
    await provider.selectMonth(DateTime(2026, 12));

    for (var i = 1; i <= 5; i++) {
      await provider.addExpense(
        title: 'ثابت $i',
        amount: i * 10000.0,
        categoryId: 'advance',
        dateTime: now.add(Duration(minutes: i)),
      );
    }

    final items = List.of(provider.regularExpenses);
    for (var i = 0; i < 4; i++) {
      final res = await provider.togglePin(items[i]);
      expect(res, PinActionResult.pinned);
    }
    expect(provider.pinnedExpenses.length, 4);

    // 5th pin must be rejected
    final fifthRes = await provider.togglePin(items[4]);
    expect(fifthRes, PinActionResult.limitReached);
    expect(provider.pinnedExpenses.length, 4);

    // Unpin one, then pin the 5th
    final unpinRes = await provider.togglePin(provider.pinnedExpenses.first);
    expect(unpinRes, PinActionResult.unpinned);
    expect(provider.pinnedExpenses.length, 3);

    final retryRes = await provider.togglePin(items[4]);
    expect(retryRes, PinActionResult.pinned);
    expect(provider.pinnedExpenses.length, 4);
  });

  test('Delete month regular expenses preserves pinned items (الثوابت)', () async {
    final dec = DateTime(2026, 12, 3, 12, 0);
    await provider.selectMonth(DateTime(2026, 12));

    await provider.addExpense(
      title: 'قسط السيارة',
      amount: 250000,
      categoryId: 'car',
      dateTime: dec,
      isPinned: true,
    );
    await provider.addExpense(
      title: 'سلفة',
      amount: 100000,
      categoryId: 'advance',
      dateTime: dec,
      isPinned: true,
    );
    await provider.addExpense(
      title: 'غداء',
      amount: 12000,
      categoryId: 'restaurants',
      dateTime: dec,
    );
    await provider.addExpense(
      title: 'بنزين',
      amount: 30000,
      categoryId: 'fuel',
      dateTime: dec,
    );

    expect(provider.pinnedExpenses.length, 2);
    expect(provider.regularExpenses.length, 2);

    final deletedCount = await provider.deleteSelectedMonthRegularExpenses();
    expect(deletedCount, 2);
    expect(provider.regularExpenses.isEmpty, true);
    expect(provider.pinnedExpenses.length, 2);
    // Pinned items (الثوابت) are isolated from monthly expenses total
    expect(provider.monthlyTotal, 0);

    // Add isolated payment notes inside the loan/installment
    final carLoan = provider.pinnedExpenses.first;
    await provider.addCommitmentPayment(
      commitmentId: carLoan.id,
      amount: 50000,
      note: 'تسديد شهر ديسمبر',
      dateTime: dec,
    );
    final payments = await provider.getCommitmentPayments(carLoan.id);
    expect(payments.length, 1);
    expect(provider.paidForCommitment(carLoan.id), 50000);
    // Still isolated from monthly total
    expect(provider.monthlyTotal, 0);
  });

  test('Month switching, search, and sorting work accurately', () async {
    await provider.addExpense(
      title: 'غداء ديسمبر',
      amount: 15000,
      categoryId: 'restaurants',
      dateTime: DateTime(2026, 12, 2, 13, 0),
    );
    await provider.addExpense(
      title: 'بنزين نوفمبر',
      amount: 40000,
      categoryId: 'fuel',
      dateTime: DateTime(2026, 11, 20, 18, 0),
    );

    await provider.selectMonth(DateTime(2026, 12));
    expect(provider.monthlyTotal, 15000);
    expect(provider.regularExpenses.length, 1);

    await provider.selectMonth(DateTime(2026, 11));
    expect(provider.monthlyTotal, 40000);
    expect(provider.regularExpenses.length, 1);

    await provider.setFilters(timeFilter: ExpenseTimeFilter.all);
    await provider.setSearchQuery('بنزين');
    expect(provider.regularExpenses.length, 1);
    expect(provider.regularExpenses.first.title, 'بنزين نوفمبر');
  });

  test('Backup .mexp creation, encryption, validation, and restore', () async {
    final dec = DateTime(2026, 12, 3, 9, 0);
    await provider.selectMonth(DateTime(2026, 12));
    await provider.addExpense(
      title: 'اشتراك إنترنت',
      amount: 35000,
      categoryId: 'bills',
      dateTime: dec,
      isPinned: true,
    );
    await provider.addExpense(
      title: 'قهوة',
      amount: 5000,
      categoryId: 'restaurants',
      dateTime: dec,
    );

    final allExpenses = await provider.getAllExpensesForBackup();
    final backupService = BackupService();
    final encryptedBytes = await backupService.buildBackupBytes(
      expenses: allExpenses,
      categories: CategoryItem.defaults,
      settings: const AppSettings(),
      password: 'secret-pass',
    );

    // Without password -> throws needsPassword
    expect(
      () => backupService.parseBackupBytes(encryptedBytes),
      throwsA(
        isA<BackupException>().having((e) => e.needsPassword, 'needsPassword', true),
      ),
    );

    // Wrong password -> throws needsPassword
    expect(
      () => backupService.parseBackupBytes(encryptedBytes, password: 'wrong'),
      throwsA(
        isA<BackupException>().having((e) => e.needsPassword, 'needsPassword', true),
      ),
    );

    // Correct password -> parses cleanly
    final preview = backupService.parseBackupBytes(
      encryptedBytes,
      password: 'secret-pass',
    );
    expect(preview.manifest.expenseCount, 2);
    expect(preview.manifest.pinnedCount, 1);

    // Delete all data and restore
    await provider.deleteAllData();
    expect(provider.monthlyTotal, 0);

    await provider.restoreBackup(
      expenses: preview.expenses,
      categories: preview.categories,
      replaceExisting: true,
    );
    expect(provider.pinnedExpenses.length, 1);
    expect(provider.regularExpenses.length, 1);
    expect(provider.monthlyTotal, 5000);
  });
}
