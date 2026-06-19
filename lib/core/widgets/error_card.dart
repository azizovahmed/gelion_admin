import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'soft_card.dart';

/// Friendly inline error card used everywhere instead of dumping a raw
/// exception into the widget tree. Detects Firestore permission-denied
/// and points the admin to the security rules they need to deploy.
class ErrorCard extends StatelessWidget {
  const ErrorCard({
    super.key,
    required this.error,
    this.title,
    this.compact = false,
  });

  final Object error;
  final String? title;
  final bool compact;

  bool get _isPermission {
    final s = error.toString().toLowerCase();
    return s.contains('permission-denied') ||
        s.contains('missing or insufficient permissions');
  }

  @override
  Widget build(BuildContext context) {
    final isPerm = _isPermission;
    final color = isPerm ? AppColors.warning : AppColors.danger;
    final bg = isPerm ? AppColors.warningSoft : AppColors.dangerSoft;
    final icon = isPerm ? Icons.lock_outline_rounded : Icons.error_outline_rounded;

    final heading = title ??
        (isPerm
            ? context.tr('errors.permission_title')
            : context.tr('errors.generic_title'));

    final message = isPerm
        ? context.tr('errors.permission_body')
        : error.toString();

    return SoftCard(
      padding: EdgeInsets.all(compact ? 14 : 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  heading,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
