import 'package:easy_localization/easy_localization.dart';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/services/analytics_service.dart';

class CategoryDonut extends StatelessWidget {
  const CategoryDonut({super.key, required this.shares});

  final List<CategoryShare> shares;

  @override
  Widget build(BuildContext context) {
    if (shares.isEmpty) {
      return SizedBox(
        height: 200,
        child: Center(
          child: Text(
            'dashboard.no_category_data'.tr(),
            style: const TextStyle(color: AppColors.textMuted),
          ),
        ),
      );
    }

    final intlLoc = Formatters.intlLocaleForLang(context.locale.languageCode);
    final total = shares.fold<double>(0, (a, b) => a + b.value);
    return Row(
      children: [
        Expanded(
          flex: 5,
          child: AspectRatio(
            aspectRatio: 1,
            child: PieChart(
              PieChartData(
                centerSpaceRadius: 56,
                sectionsSpace: 4,
                startDegreeOffset: -90,
                sections: [
                  for (int i = 0; i < shares.length; i++)
                    PieChartSectionData(
                      value: shares[i].value,
                      color: AppColors.chartPalette[i % AppColors.chartPalette.length],
                      radius: 38,
                      showTitle: false,
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          flex: 6,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0; i < shares.length; i++) ...[
                _Legend(
                  intlLoc: intlLoc,
                  color: AppColors.chartPalette[i % AppColors.chartPalette.length],
                  label: shares[i].label,
                  value: shares[i].value,
                  total: total,
                ),
                if (i < shares.length - 1) const SizedBox(height: 12),
              ]
            ],
          ),
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({
    required this.intlLoc,
    required this.color,
    required this.label,
    required this.value,
    required this.total,
  });

  final String intlLoc;
  final Color color;
  final String label;
  final double value;
  final double total;

  @override
  Widget build(BuildContext context) {
    final pct = total == 0 ? 0.0 : (value / total) * 100;
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: AppColors.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Text(
          '${pct.toStringAsFixed(1)}%',
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textMuted,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          Formatters.moneyCompact(value),
          
          style: const TextStyle(
            fontSize: 12.5,
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
