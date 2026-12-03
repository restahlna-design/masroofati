import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Wraps any card to reveal [Delete] and [Pin/Unpin] actions on a physical
/// swipe to the left, while preserving clean Single Tap and Double Tap.
class SwipeActionCard extends StatefulWidget {
  final Widget child;
  final bool isPinned;
  final VoidCallback onDelete;
  final VoidCallback onTogglePin;
  final VoidCallback? onTap;
  final VoidCallback? onDoubleTap;
  final BorderRadius borderRadius;

  const SwipeActionCard({
    super.key,
    required this.child,
    required this.isPinned,
    required this.onDelete,
    required this.onTogglePin,
    this.onTap,
    this.onDoubleTap,
    this.borderRadius = const BorderRadius.all(Radius.circular(18)),
  });

  @override
  State<SwipeActionCard> createState() => _SwipeActionCardState();
}

class _SwipeActionCardState extends State<SwipeActionCard>
    with SingleTickerProviderStateMixin {
  static const double _maxReveal = 136.0;
  double _offset = 0.0;
  late final AnimationController _animController;
  Animation<double>? _snapAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..addListener(() {
        if (_snapAnim != null) {
          setState(() => _offset = _snapAnim!.value);
        }
      });
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _animateTo(double target) {
    _snapAnim = Tween<double>(begin: _offset, end: target).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
    _animController.forward(from: 0);
  }

  void _close() {
    if (_offset != 0) _animateTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);

    return ClipRRect(
      borderRadius: widget.borderRadius,
      child: Stack(
        children: [
          Positioned.fill(
            child: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: c.surfaceElevated,
                borderRadius: widget.borderRadius,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _ActionButton(
                    icon: widget.isPinned
                        ? Icons.push_pin_outlined
                        : Icons.push_pin_rounded,
                    label: widget.isPinned ? 'إلغاء' : 'تثبيت',
                    color: c.gold,
                    onTap: () {
                      _close();
                      widget.onTogglePin();
                    },
                  ),
                  const SizedBox(width: 8),
                  _ActionButton(
                    icon: Icons.delete_outline_rounded,
                    label: 'حذف',
                    color: c.danger,
                    onTap: () {
                      _close();
                      widget.onDelete();
                    },
                  ),
                ],
              ),
            ),
          ),
          Transform.translate(
            offset: Offset(_offset, 0),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (_offset < -10) {
                  _close();
                } else {
                  widget.onTap?.call();
                }
              },
              onDoubleTap: () {
                if (_offset < -10) {
                  _close();
                } else {
                  widget.onDoubleTap?.call();
                }
              },
              onHorizontalDragUpdate: (details) {
                setState(() {
                  _offset = (_offset + details.delta.dx).clamp(-_maxReveal, 0.0);
                });
              },
              onHorizontalDragEnd: (details) {
                final vx = details.primaryVelocity ?? 0;
                if (vx < -250 || _offset < -_maxReveal * 0.45) {
                  _animateTo(-_maxReveal);
                } else {
                  _animateTo(0);
                }
              },
              child: widget.child,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 56,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 19),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
