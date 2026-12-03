import 'package:flutter/material.dart';
import '../models/category_item.dart';
import '../models/expense.dart';
import '../theme/app_colors.dart';
import '../utils/formatters.dart';
import 'swipe_action_card.dart';

/// "الثوابت" section at the top of the home screen, holding up to 4 pinned expenses.
class PinnedSection extends StatelessWidget {
  final List<Expense> pinnedExpenses;
  final CategoryItem Function(String id) categoryFor;
  final String currencySymbol;
  final bool useArabicNumerals;
  final void Function(Expense expense) onTap;
  final void Function(Expense expense) onDoubleTap;
  final void Function(Expense expense) onDelete;
  final void Function(Expense expense) onTogglePin;
  final VoidCallback? onShowAll;

  const PinnedSection({
    super.key,
    required this.pinnedExpenses,
    required this.categoryFor,
    required this.currencySymbol,
    required this.useArabicNumerals,
    required this.onTap,
    required this.onDoubleTap,
    required this.onDelete,
    required this.onTogglePin,
    this.onShowAll,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Text(
                  'الثوابت',
                  style: TextStyle(
                    color: c.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: c.surfaceElevated,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: c.surfaceBorder),
                  ),
                  child: Text(
                    '${pinnedExpenses.length}/4',
                    style: TextStyle(
                      color: c.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            if (pinnedExpenses.isNotEmpty && onShowAll != null)
              GestureDetector(
                onTap: onShowAll,
                child: Text(
                  'عرض الكل',
                  style: TextStyle(
                    color: c.gold,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (pinnedExpenses.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: c.surfaceBorder),
            ),
            child: Row(
              children: [
                Icon(Icons.push_pin_outlined, color: c.goldDim, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'اسحب أي مصروف لليسار لتثبيته هنا (سلفة، إيجار، قسط... بحد أقصى 4)',
                    style: TextStyle(color: c.textSecondary, fontSize: 12.5),
                  ),
                ),
              ],
            ),
          )
        else
          SizedBox(
            height: 116,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: pinnedExpenses.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final item = pinnedExpenses[index];
                final cat = categoryFor(item.categoryId);
                return SizedBox(
                  width: 164,
                  child: SwipeActionCard(
                    isPinned: true,
                    onTap: () => onTap(item),
                    onDoubleTap: () => onDoubleTap(item),
                    onDelete: () => onDelete(item),
                    onTogglePin: () => onTogglePin(item),
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      width: 164,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: c.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: c.surfaceBorder),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            cat.iconData,
                            color: index == 0 ? c.cyan : c.gold,
                            size: 22,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: c.textPrimary,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            Formatters.formatAmount(
                              item.amount,
                              currencySymbol: currencySymbol,
                              useArabicNumerals: useArabicNumerals,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: c.textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
