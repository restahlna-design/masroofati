import 'package:flutter/material.dart';
import '../models/category_item.dart';
import '../models/expense.dart';
import '../theme/app_colors.dart';
import '../utils/formatters.dart';
import 'swipe_action_card.dart';

/// Individual expense row/card styled after the reference design:
/// Category icon + title + timestamp on the right, prominent amount + glow indicator on the left.
class ExpenseCard extends StatelessWidget {
  final Expense expense;
  final CategoryItem category;
  final String currencySymbol;
  final bool useArabicNumerals;
  final bool isHighlighted;
  final VoidCallback onTap;
  final VoidCallback onDoubleTap;
  final VoidCallback onDelete;
  final VoidCallback onTogglePin;

  const ExpenseCard({
    super.key,
    required this.expense,
    required this.category,
    required this.currencySymbol,
    required this.useArabicNumerals,
    this.isHighlighted = false,
    required this.onTap,
    required this.onDoubleTap,
    required this.onDelete,
    required this.onTogglePin,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 12),
            child: child,
          ),
        );
      },
      child: SwipeActionCard(
        isPinned: expense.isPinned,
        onTap: onTap,
        onDoubleTap: onDoubleTap,
        onDelete: onDelete,
        onTogglePin: onTogglePin,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: c.surfaceBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: category.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    category.emoji,
                    style: const TextStyle(fontSize: 19),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            expense.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: c.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (expense.note != null && expense.note!.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Icon(
                            Icons.notes_rounded,
                            size: 13,
                            color: c.textSecondary,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          Formatters.formatRelativeDateTime(
                            expense.dateTime,
                            useArabicNumerals: useArabicNumerals,
                          ),
                          style: TextStyle(
                            color: c.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: c.surfaceElevated,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            category.name,
                            style: TextStyle(
                              color: c.textSecondary,
                              fontSize: 10.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                Formatters.formatAmount(
                  expense.amount,
                  currencySymbol: currencySymbol,
                  useArabicNumerals: useArabicNumerals,
                ),
                style: TextStyle(
                  color: c.textPrimary,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 10),
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 3.5,
                height: isHighlighted ? 22 : 6,
                decoration: BoxDecoration(
                  color: isHighlighted ? c.cyan : c.goldDim.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(4),
                  boxShadow: isHighlighted
                      ? [
                          BoxShadow(
                            color: c.cyan.withValues(alpha: 0.55),
                            blurRadius: 8,
                          ),
                        ]
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
