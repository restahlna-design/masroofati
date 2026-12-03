import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../utils/formatters.dart';

/// Monthly total summary card with animated amount counter, month selector,
/// and the signature glowing cyan-to-gold arc gauge.
class MonthlySummaryCard extends StatelessWidget {
  final double total;
  final DateTime selectedMonth;
  final String currencySymbol;
  final bool useArabicNumerals;
  final VoidCallback onSelectMonth;

  const MonthlySummaryCard({
    super.key,
    required this.total,
    required this.selectedMonth,
    required this.currencySymbol,
    required this.useArabicNumerals,
    required this.onSelectMonth,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? const [Color(0xFF191D25), Color(0xFF12151B)]
              : [c.surface, c.surfaceElevated],
        ),
        border: Border.all(color: c.surfaceBorder, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.38 : 0.06),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'مصروف هذا الشهر',
                style: TextStyle(
                  color: c.textSecondary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              InkWell(
                onTap: onSelectMonth,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: c.surfaceElevated,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: c.surfaceBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.calendar_month_rounded,
                        size: 14,
                        color: c.gold,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        Formatters.monthYearLabel(
                          selectedMonth,
                          useArabicNumerals: useArabicNumerals,
                        ),
                        style: TextStyle(
                          color: c.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: c.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: total),
            duration: const Duration(milliseconds: 550),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) {
              return Text(
                Formatters.formatAmount(
                  value,
                  currencySymbol: currencySymbol,
                  useArabicNumerals: useArabicNumerals,
                ),
                style: TextStyle(
                  color: c.gold,
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.3,
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 36,
            width: 230,
            child: CustomPaint(
              painter: _NeonArcPainter(
                cyan: c.cyan,
                gold: c.gold,
                trackColor: c.surfaceBorder,
                progress: total > 0 ? 0.72 : 0.15,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NeonArcPainter extends CustomPainter {
  final Color cyan;
  final Color gold;
  final Color trackColor;
  final double progress;

  _NeonArcPainter({
    required this.cyan,
    required this.gold,
    required this.trackColor,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      0,
      8,
      size.width,
      size.height * 3.8,
    );
    const startAngle = -math.pi * 0.76;
    const sweepAngle = math.pi * 0.52;

    final trackPaint = Paint()
      ..color = trackColor.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, startAngle, sweepAngle, false, trackPaint);

    final activeSweep = sweepAngle * progress.clamp(0.0, 1.0);
    final glowPaint = Paint()
      ..shader = LinearGradient(
        colors: [cyan, gold],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);

    canvas.drawArc(rect, startAngle, activeSweep, false, glowPaint);

    final corePaint = Paint()
      ..shader = LinearGradient(
        colors: [cyan, gold],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, startAngle, activeSweep, false, corePaint);
  }

  @override
  bool shouldRepaint(covariant _NeonArcPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.cyan != cyan ||
        oldDelegate.gold != gold;
  }
}
