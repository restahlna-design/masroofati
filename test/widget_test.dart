import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masroofati/main.dart';
import 'package:masroofati/providers/expense_provider.dart';
import 'package:masroofati/providers/settings_provider.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('MasroofatiApp renders home screen', (tester) async {
    final settingsProvider = SettingsProvider();
    final expenseProvider = ExpenseProvider();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: settingsProvider),
          ChangeNotifierProvider.value(value: expenseProvider),
        ],
        child: const MasroofatiApp(),
      ),
    );

    expect(find.text('مصروفاتي'), findsOneWidget);
    expect(find.text('مصروف هذا الشهر'), findsOneWidget);
    expect(find.text('الثوابت'), findsOneWidget);
    expect(find.byIcon(Icons.add_rounded), findsWidgets);
  });
}
