import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/theme_extensions.dart';
import 'soft_card.dart';

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.delta,
    this.color,
    this.gradient,
    this.foreground,
  });

  final String label;
  final String value;
  final IconData icon;
  final String? delta;
  final Color? color;
  final Gradient? gradient;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final accent = color ?? context.accentColor;
    final isHero = gradient != null;
    final fg = foreground ??
        (isHero ? Colors.white : Theme.of(context).colorScheme.onSurface);
    final fgMuted = isHero
        ? Colors.white.withValues(alpha: .85)
        : AppColors.textSecondary;

    return SoftCard(
      gradient: gradient,
      shadow: true,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isHero
                      ? Colors.white.withValues(alpha: .18)
                      : accent.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 22,
                  color: isHero ? Colors.white : accent,
                ),
              ),
              const Spacer(),
              if (delta != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: isHero
                        ? Colors.white.withValues(alpha: .18)
                        : AppColors.successSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.trending_up_rounded,
                        size: 13,
                        color: isHero ? Colors.white : AppColors.success,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        delta!,
                        style: TextStyle(
                          color: isHero ? Colors.white : AppColors.success,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            value,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -.4,
              color: fg,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: fgMuted,
            ),
          ),
        ],
      ),
    );
  }
}
