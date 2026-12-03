import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Circular Floating Action Button with a subtle breathing Neon ring
/// and a tactile 1.0 -> 0.92 -> 1.0 press scale animation.
class NeonFab extends StatefulWidget {
  final VoidCallback onPressed;
  final double size;

  const NeonFab({
    super.key,
    required this.onPressed,
    this.size = 58,
  });

  @override
  State<NeonFab> createState() => _NeonFabState();
}

class _NeonFabState extends State<NeonFab> with TickerProviderStateMixin {
  late final AnimationController _glowController;
  late final Animation<double> _glowAnimation;
  late final AnimationController _scaleController;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat(reverse: true);

    _glowAnimation = CurvedAnimation(
      parent: _glowController,
      curve: Curves.easeInOutSine,
    );

    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.92).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _glowController.dispose();
    _scaleController.dispose();
    super.dispose();
  }

  Future<void> _handleTap() async {
    await _scaleController.forward();
    await _scaleController.reverse();
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: Listenable.merge([_glowAnimation, _scaleAnimation]),
      builder: (context, child) {
        final glow = _glowAnimation.value;
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: GestureDetector(
            onTap: _handleTap,
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark ? const Color(0xFF151921) : c.surface,
                border: Border.all(
                  color: Color.lerp(
                    c.gold.withValues(alpha: 0.45),
                    c.gold,
                    glow,
                  )!,
                  width: 1.8,
                ),
                boxShadow: [
                  BoxShadow(
                    color: c.gold.withValues(alpha: 0.14 + glow * 0.22),
                    blurRadius: 14 + glow * 10,
                    spreadRadius: 1 + glow * 2,
                  ),
                  BoxShadow(
                    color: c.cyan.withValues(alpha: 0.06 + glow * 0.10),
                    blurRadius: 18 + glow * 8,
                    spreadRadius: 0,
                  ),
                ],
              ),
              child: Center(
                child: Icon(
                  Icons.add_rounded,
                  size: 30,
                  color: isDark ? Colors.white : c.gold,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
