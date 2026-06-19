import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color,
    this.radius = 22,
    this.border,
    this.gradient,
    this.shadow = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final double radius;
  final BoxBorder? border;
  final Gradient? gradient;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: gradient,
        color: gradient == null
            ? (color ?? (isDark ? AppColors.darkCard : AppColors.card))
            : null,
        borderRadius: BorderRadius.circular(radius),
        border: border,
        boxShadow: shadow
            ? [
                BoxShadow(
                  color: isDark
                      ? Colors.black.withValues(alpha: .35)
                      : const Color(0xFF9CA3AF).withValues(alpha: .25),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ]
            : const [],
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}
