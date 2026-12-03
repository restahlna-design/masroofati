import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/expense_provider.dart';
import '../theme/app_colors.dart';

class ManageCategoriesScreen extends StatelessWidget {
  const ManageCategoriesScreen({super.key});

  Future<void> _showAddDialog(BuildContext context) async {
    final c = AppColors.of(context);
    final nameController = TextEditingController();
    final emojis = ['☕', '🎮', '📚', '✈️', '🐾', '🏋️', '🎵', '🧾', '🛠️', '💐'];
    final colors = [
      0xFFE6C896,
      0xFF7CE8FF,
      0xFF8BE4B4,
      0xFFFF8A8A,
      0xFFC5A3FF,
      0xFFFFD166,
    ];
    var selectedEmoji = emojis.first;
    var selectedColor = colors.first;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('إضافة تصنيف جديد'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'اسم التصنيف',
                  hintText: 'مثال: قهوة، سفر، اشتراكات...',
                ),
              ),
              const SizedBox(height: 14),
              Text('الأيقونة', style: TextStyle(color: c.textSecondary, fontSize: 12)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: emojis.map((e) {
                  final sel = e == selectedEmoji;
                  return GestureDetector(
                    onTap: () => setState(() => selectedEmoji = e),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: sel ? c.gold.withValues(alpha: 0.2) : c.surfaceElevated,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: sel ? c.gold : c.surfaceBorder,
                        ),
                      ),
                      child: Center(child: Text(e, style: const TextStyle(fontSize: 19))),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Text('اللون', style: TextStyle(color: c.textSecondary, fontSize: 12)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                children: colors.map((col) {
                  final sel = col == selectedColor;
                  return GestureDetector(
                    onTap: () => setState(() => selectedColor = col),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(col),
                        border: sel
                            ? Border.all(color: c.textPrimary, width: 2.5)
                            : null,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('إلغاء', style: TextStyle(color: c.textSecondary)),
            ),
            FilledButton(
              onPressed: () {
                if (nameController.text.trim().isEmpty) return;
                context.read<ExpenseProvider>().addCustomCategory(
                      name: nameController.text.trim(),
                      emoji: selectedEmoji,
                      colorValue: selectedColor,
                    );
                Navigator.pop(ctx);
              },
              style: FilledButton.styleFrom(
                backgroundColor: c.gold,
                foregroundColor: const Color(0xFF0B0D10),
              ),
              child: const Text('إضافة'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final ep = context.watch<ExpenseProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('إدارة التصنيفات'),
        actions: [
          IconButton(
            icon: Icon(Icons.add_circle_outline_rounded, color: c.gold),
            onPressed: () => _showAddDialog(context),
          ),
        ],
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(18),
        itemCount: ep.categories.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final cat = ep.categories[index];
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: c.surfaceBorder),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: cat.color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Center(
                    child: Text(cat.emoji, style: const TextStyle(fontSize: 19)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    cat.name,
                    style: TextStyle(
                      color: c.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (cat.isCustom)
                  IconButton(
                    icon: Icon(Icons.delete_outline_rounded, color: c.danger),
                    onPressed: () => ep.deleteCustomCategory(cat.id),
                  )
                else
                  Text(
                    'أساسي',
                    style: TextStyle(color: c.textSecondary, fontSize: 12),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
