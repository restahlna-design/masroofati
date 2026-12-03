import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/expense_provider.dart';
import '../providers/settings_provider.dart';
import '../services/backup_service.dart';
import '../services/export_service.dart';
import '../theme/app_colors.dart';
import '../utils/formatters.dart';
import 'manage_categories_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final sp = context.watch<SettingsProvider>();
    final ep = context.watch<ExpenseProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
        children: [
          _SectionTitle(c: c, title: 'المظهر'),
          _SettingsCard(
            c: c,
            children: [
              ListTile(
                leading: Icon(Icons.dark_mode_outlined, color: c.gold),
                title: const Text('مظهر التطبيق'),
                subtitle: Text(
                  switch (sp.settings.themeMode) {
                    ThemeMode.dark => 'الوضع الليلي',
                    ThemeMode.light => 'الوضع النهاري',
                    ThemeMode.system => 'تلقائي حسب النظام',
                  },
                  style: TextStyle(color: c.textSecondary),
                ),
                trailing: DropdownButton<ThemeMode>(
                  value: sp.settings.themeMode,
                  underline: const SizedBox.shrink(),
                  dropdownColor: c.surfaceElevated,
                  items: const [
                    DropdownMenuItem(value: ThemeMode.dark, child: Text('ليلي')),
                    DropdownMenuItem(
                        value: ThemeMode.light, child: Text('نهاري')),
                    DropdownMenuItem(
                        value: ThemeMode.system, child: Text('تلقائي')),
                  ],
                  onChanged: (m) {
                    if (m != null) sp.setThemeMode(m);
                  },
                ),
              ),
              Divider(color: c.surfaceBorder, height: 1),
              SwitchListTile(
                secondary: Icon(Icons.pin_outlined, color: c.gold),
                title: const Text('الأرقام العربية (١٢٣)'),
                value: sp.settings.useArabicNumerals,
                activeThumbColor: c.gold,
                onChanged: sp.setUseArabicNumerals,
              ),
            ],
          ),
          const SizedBox(height: 18),

          _SectionTitle(c: c, title: 'التصنيفات'),
          _SettingsCard(
            c: c,
            children: [
              ListTile(
                leading: Icon(Icons.category_outlined, color: c.gold),
                title: const Text('إدارة التصنيفات'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ManageCategoriesScreen(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          _SectionTitle(c: c, title: 'النسخ الاحتياطي والاستعادة (.mexp)'),
          _SettingsCard(
            c: c,
            children: [
              ListTile(
                leading: Icon(Icons.cloud_upload_outlined, color: c.cyan),
                title: const Text('نسخ احتياطي الآن'),
                subtitle: Text(
                  'حفظ ملف .mexp في Google Drive أو iCloud أو الجهاز بدون تسجيل دخول',
                  style: TextStyle(color: c.textSecondary, fontSize: 12),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _backupNow(context, ep, sp),
              ),
              Divider(color: c.surfaceBorder, height: 1),
              ListTile(
                leading: Icon(Icons.restore_page_outlined, color: c.gold),
                title: const Text('استعادة نسخة احتياطية'),
                subtitle: Text(
                  'استيراد ملف .mexp مع معاينة البيانات وخيار الدمج أو الاستبدال',
                  style: TextStyle(color: c.textSecondary, fontSize: 12),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _restoreBackup(context, ep, sp),
              ),
            ],
          ),
          const SizedBox(height: 18),

          _SectionTitle(c: c, title: 'تصدير واستيراد البيانات'),
          _SettingsCard(
            c: c,
            children: [
              ListTile(
                leading: Icon(Icons.table_chart_outlined, color: c.gold),
                title: const Text('تصدير إلى CSV'),
                onTap: () async {
                  final all = await ep.getAllExpensesForBackup();
                  await ExportService().exportToCsv(
                    expenses: all,
                    categoriesById: ep.categoriesById,
                    currencySymbol: sp.settings.currencySymbol,
                  );
                },
              ),
              Divider(color: c.surfaceBorder, height: 1),
              ListTile(
                leading: Icon(Icons.data_object_rounded, color: c.cyan),
                title: const Text('تصدير إلى JSON'),
                onTap: () async {
                  final all = await ep.getAllExpensesForBackup();
                  await ExportService().exportToJson(
                    expenses: all,
                    categories: ep.categories,
                  );
                },
              ),
              Divider(color: c.surfaceBorder, height: 1),
              ListTile(
                leading: Icon(Icons.file_open_outlined, color: c.gold),
                title: const Text('استيراد من JSON'),
                onTap: () => _importJson(context, ep),
              ),
            ],
          ),
          const SizedBox(height: 18),

          _SectionTitle(c: c, title: 'إدارة وحذف البيانات'),
          _SettingsCard(
            c: c,
            children: [
              ListTile(
                leading: Icon(Icons.delete_sweep_outlined, color: c.danger),
                title: Text(
                  'حذف مصاريف الشهر المحدد (بدون الثوابت)',
                  style: TextStyle(color: c.danger),
                ),
                onTap: () => _deleteMonthOnly(context, ep, sp),
              ),
              Divider(color: c.surfaceBorder, height: 1),
              ListTile(
                leading: Icon(Icons.delete_forever_rounded, color: c.danger),
                title: Text(
                  'حذف جميع البيانات',
                  style: TextStyle(
                    color: c.danger,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onTap: () => _deleteAll(context, ep),
              ),
            ],
          ),
          const SizedBox(height: 18),

          _SettingsCard(
            c: c,
            children: [
              ListTile(
                leading: Icon(Icons.info_outline_rounded, color: c.gold),
                title: const Text('حول التطبيق'),
                subtitle: Text(
                  'مصروفاتي — الإصدار 1.0.0\nالعملة: الدينار العراقي (د.ع) • يعمل بدون إنترنت بالكامل',
                  style: TextStyle(color: c.textSecondary, fontSize: 12.5),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _backupNow(
    BuildContext context,
    ExpenseProvider ep,
    SettingsProvider sp,
  ) async {
    final c = AppColors.of(context);
    final passController = TextEditingController();
    final password = await showDialog<String?>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إنشاء نسخة احتياطية (.mexp)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'يمكنك إضافة كلمة مرور لتشفير الملف (اختياري).',
              style: TextStyle(color: c.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: passController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'كلمة المرور (اختياري)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, null),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, passController.text),
            style: FilledButton.styleFrom(
              backgroundColor: c.gold,
              foregroundColor: const Color(0xFF0B0D10),
            ),
            child: const Text('متابعة'),
          ),
        ],
      ),
    );

    if (password == null || !context.mounted) return;

    final allExpenses = await ep.getAllExpensesForBackup();
    final allPayments = await ep.getAllCommitmentPaymentsForBackup();
    final ok = await BackupService().createAndSaveBackup(
      expenses: allExpenses,
      categories: ep.categories,
      commitmentPayments: allPayments,
      settings: sp.settings,
      password: password.isEmpty ? null : password,
    );
    if (context.mounted && ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم إنشاء النسخة الاحتياطية بنجاح')),
      );
    }
  }

  Future<void> _restoreBackup(
    BuildContext context,
    ExpenseProvider ep,
    SettingsProvider sp,
  ) async {
    final c = AppColors.of(context);
    final service = BackupService();

    try {
      final rawBytes = await service.pickBackupFileBytes();
      if (rawBytes == null || !context.mounted) return;

      BackupPreview? preview;
      String? password;

      while (preview == null) {
        try {
          preview = service.parseBackupBytes(rawBytes, password: password);
        } on BackupException catch (e) {
          if (!e.needsPassword || !context.mounted) {
            rethrow;
          }
          final passCtrl = TextEditingController();
          password = await showDialog<String?>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('النسخة الاحتياطية مشفرة'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(e.message, style: TextStyle(color: c.textSecondary)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: passCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'كلمة المرور'),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, null),
                  child: const Text('إلغاء'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, passCtrl.text),
                  child: const Text('فك التشفير'),
                ),
              ],
            ),
          );
          if (password == null) return;
        }
      }

      if (!context.mounted) return;
      final dateStr = Formatters.formatDateFull(preview.manifest.createdAt);
      final choice = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('معاينة النسخة الاحتياطية'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('تاريخ النسخة: $dateStr'),
              Text('عدد المصاريف: ${preview!.manifest.expenseCount}'),
              Text('عدد الثوابت: ${preview.manifest.pinnedCount}'),
              const SizedBox(height: 12),
              Text(
                'تحذير: استبدال البيانات سيحذف البيانات الحالية ويعيد بيانات النسخة فقط. خيار الدمج يضيف المصاريف غير الموجودة.',
                style: TextStyle(color: c.danger, fontSize: 12.5, height: 1.4),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            OutlinedButton(
              onPressed: () => Navigator.pop(ctx, 'merge'),
              child: const Text('دمج'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, 'replace'),
              style: FilledButton.styleFrom(backgroundColor: c.danger),
              child: const Text('استبدال الكل'),
            ),
          ],
        ),
      );

      if (choice == null || !context.mounted) return;
      await ep.restoreBackup(
        expenses: preview.expenses,
        categories: preview.categories,
        commitmentPayments: preview.commitmentPayments,
        replaceExisting: choice == 'replace',
      );
      if (choice == 'replace') {
        await sp.applyRestoredSettings(preview.settings);
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تمت استعادة النسخة الاحتياطية بنجاح')),
        );
      }
    } on BackupException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر استعادة النسخة: $e')),
        );
      }
    }
  }

  Future<void> _importJson(BuildContext context, ExpenseProvider ep) async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (files.isEmpty) return;
      final f = files.first;
      final raw = await f.xFile.readAsString();
      final items = ExportService().parseImportedJson(raw);
      await ep.importJsonExpenses(items);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تم استيراد ${items.length} مصروف بنجاح')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('فشل الاستيراد: $e')),
        );
      }
    }
  }

  Future<void> _deleteMonthOnly(
    BuildContext context,
    ExpenseProvider ep,
    SettingsProvider sp,
  ) async {
    final c = AppColors.of(context);
    final label = Formatters.monthYearLabel(
      ep.selectedMonth,
      useArabicNumerals: sp.settings.useArabicNumerals,
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('حذف مصاريف $label؟'),
        content: const Text(
          'سيتم حذف مصاريف الشهر العادية فقط مع الحفاظ على جميع الثوابت (السلف والأقساط).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: c.danger),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      final cnt = await ep.deleteSelectedMonthRegularExpenses();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تم حذف $cnt مصروف من $label')),
        );
      }
    }
  }

  Future<void> _deleteAll(BuildContext context, ExpenseProvider ep) async {
    final c = AppColors.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تحذير: حذف جميع البيانات؟'),
        content: const Text(
          'سيتم حذف جميع المصاريف والثوابت والتصنيفات المخصصة نهائيًا. لا يمكن التراجع عن هذا الإجراء!',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: c.danger),
            child: const Text('حذف الكل نهائيًا'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await ep.deleteAllData();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم مسح جميع البيانات')),
        );
      }
    }
  }
}

class _SectionTitle extends StatelessWidget {
  final AppColors c;
  final String title;
  const _SectionTitle({required this.c, required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, right: 4),
      child: Text(
        title,
        style: TextStyle(
          color: c.textSecondary,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final AppColors c;
  final List<Widget> children;
  const _SettingsCard({required this.c, required this.children});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: c.surfaceBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}
