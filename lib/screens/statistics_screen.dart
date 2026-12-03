import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/expense_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_colors.dart';
import '../utils/formatters.dart';

class StatisticsScreen extends StatelessWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final ep = context.watch<ExpenseProvider>();
    final sp = context.watch<SettingsProvider>();
    final stats = ep.monthlyStats;
    final sym = sp.settings.currencySymbol;
    final ar = sp.settings.useArabicNumerals;

    final entries = stats.byCategory.entries.toList();

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 110),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'الإحصائيات',
                style: TextStyle(
                  color: c.textPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: c.surfaceBorder),
                ),
                child: Text(
                  Formatters.monthYearLabel(
                    ep.selectedMonth,
                    useArabicNumerals: ar,
                  ),
                  style: TextStyle(
                    color: c.gold,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _StatBox(
                  c: c,
                  label: 'إجمالي هذا الشهر',
                  value: Formatters.formatAmount(
                    stats.total,
                    currencySymbol: sym,
                    useArabicNumerals: ar,
                  ),
                  accent: c.gold,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatBox(
                  c: c,
                  label: 'عدد المصاريف',
                  value: ar
                      ? Formatters.toArabicDigits('${stats.count}')
                      : '${stats.count}',
                  accent: c.cyan,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _StatBox(
                  c: c,
                  label: 'أعلى مصروف',
                  value: Formatters.formatAmount(
                    stats.highest,
                    currencySymbol: sym,
                    useArabicNumerals: ar,
                  ),
                  accent: c.danger,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatBox(
                  c: c,
                  label: 'متوسط المصروف',
                  value: Formatters.formatAmount(
                    stats.average,
                    currencySymbol: sym,
                    useArabicNumerals: ar,
                  ),
                  accent: c.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          if (entries.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 42),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: c.surfaceBorder),
              ),
              child: Center(
                child: Text(
                  'لا توجد مصاريف مسجلة لهذا الشهر',
                  style: TextStyle(color: c.textSecondary, fontSize: 14),
                ),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: c.surfaceBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'توزيع المصاريف حسب التصنيف',
                    style: TextStyle(
                      color: c.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...entries.map((e) {
                    final cat = ep.categoryFor(e.key);
                    final pct = stats.total > 0 ? (e.value / stats.total) : 0.0;
                    final pctLabel = '${(pct * 100).toStringAsFixed(0)}%';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Text(cat.emoji, style: const TextStyle(fontSize: 17)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  cat.name,
                                  style: TextStyle(
                                    color: c.textPrimary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text(
                                ar
                                    ? Formatters.toArabicDigits(pctLabel)
                                    : pctLabel,
                                style: TextStyle(
                                  color: c.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                Formatters.formatAmount(
                                  e.value,
                                  currencySymbol: sym,
                                  useArabicNumerals: ar,
                                ),
                                style: TextStyle(
                                  color: c.textPrimary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: pct,
                              minHeight: 6,
                              backgroundColor: c.surfaceElevated,
                              valueColor: AlwaysStoppedAnimation(cat.color),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final AppColors c;
  final String label;
  final String value;
  final Color accent;

  const _StatBox({
    required this.c,
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(color: c.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: accent,
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
