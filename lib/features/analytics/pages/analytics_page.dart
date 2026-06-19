import 'dart:convert';

import 'package:csv/csv.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_card.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/food_image.dart';
import '../../../core/widgets/soft_card.dart';
import '../../../core/widgets/stat_card.dart';
import '../../../data/models/order.dart';
import '../../../data/services/analytics_service.dart';
import '../../../data/services/order_service.dart';
import '../../dashboard/widgets/category_donut.dart';

class AnalyticsPage extends ConsumerWidget {
  const AnalyticsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isMobile = Responsive.isMobile(context);
    final stats = ref.watch(dashboardStatsProvider);
    final revenue = ref.watch(last7DaysRevenueProvider);
    final topProducts = ref.watch(topProductsProvider);
    final categories = ref.watch(categoryBreakdownProvider);
    final orders = ref.watch(ordersStreamProvider);
    final lc = context.locale.languageCode;

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeader(
            title: 'analytics.title'.tr(),
            subtitle: 'analytics.subtitle'.tr(),
            actions: [
              OutlinedButton.icon(
                onPressed: () => _exportCsv(context, orders.value ?? const []),
                icon: const Icon(Icons.download_rounded, size: 18),
                label: Text('analytics.export_csv'.tr()),
              ),
            ],
          ),
          const SizedBox(height: 20),
          stats.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => ErrorCard(error: e),
            data: (s) => LayoutBuilder(
              builder: (context, c) {
                final cols = c.maxWidth > 1280
                    ? 4
                    : c.maxWidth > 900
                        ? 3
                        : c.maxWidth > 560
                            ? 2
                            : 1;
                return GridView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cols,
                    crossAxisSpacing: 20,
                    mainAxisSpacing: 20,
                    childAspectRatio: 1.55,
                  ),
                  children: [
                    StatCard(
                      label: 'analytics.revenue_today'.tr(),
                      value: Formatters.money(s.todayRevenue, localeCode: lc),
                      icon: Icons.today_rounded,
                      gradient: AppColors.cardHighlight,
                    ),
                    StatCard(
                      label: 'analytics.aov'.tr(),
                      value: Formatters.money(
                        s.totalOrders == 0 ? 0 : s.totalRevenue / s.totalOrders,
                        localeCode: lc,
                      ),
                      icon: Icons.equalizer_rounded,
                      color: AppColors.primaryDark,
                    ),
                    StatCard(
                      label: 'analytics.active_customers'.tr(),
                      value: '${s.totalUsers}',
                      icon: Icons.people_alt_rounded,
                      color: AppColors.primary,
                    ),
                    StatCard(
                      label: 'analytics.conversion'.tr(),
                      value: s.totalUsers == 0
                          ? 'analytics.dash'.tr()
                          : '${((s.todayOrders / s.totalUsers) * 100).toStringAsFixed(1)}%',
                      icon: Icons.trending_up_rounded,
                      color: AppColors.primaryDark,
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, c) {
              final wide = c.maxWidth > 1100;
              if (wide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 7, child: _RevenueBarCard(revenue: revenue)),
                    const SizedBox(width: 20),
                    Expanded(flex: 5, child: _CategoriesCard(categories: categories)),
                  ],
                );
              }
              return Column(
                children: [
                  _RevenueBarCard(revenue: revenue),
                  const SizedBox(height: 20),
                  _CategoriesCard(categories: categories),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          _TopProductsCard(products: topProducts),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Future<void> _exportCsv(BuildContext context, List<AppOrder> orders) async {
    final intlLoc = Formatters.intlLocaleForLang(context.locale.languageCode);
    final rows = <List<dynamic>>[
      [
        'analytics.csv_order_id'.tr(),
        'analytics.csv_order_number'.tr(),
        'analytics.csv_customer'.tr(),
        'analytics.csv_email'.tr(),
        'analytics.csv_phone'.tr(),
        'analytics.csv_items'.tr(),
        'analytics.csv_total'.tr(),
        'analytics.csv_status'.tr(),
        'analytics.csv_created'.tr(),
      ],
      ...orders.map((o) => [
            o.id,
            o.orderNumber,
            o.customerName,
            o.customerEmail,
            o.customerPhone,
            o.itemCount,
            Formatters.money(o.total, localeCode: context.locale.languageCode),
            o.status.labelEn,
            DateFormat('yyyy-MM-dd HH:mm', intlLoc)
                .format(o.createdAt ?? DateTime.now()),
          ]),
    ];
    final csv = const ListToCsvConverter().convert(rows);
    await Clipboard.setData(ClipboardData(text: csv));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('analytics.csv_copied'.tr())),
      );
    }
    // ignore: unused_local_variable
    final unused = utf8; // keeps import resolved for future server export.
  }
}

class _RevenueBarCard extends StatelessWidget {
  const _RevenueBarCard({required this.revenue});

  final AsyncValue<List<DailyPoint>> revenue;

  @override
  Widget build(BuildContext context) {
    final intlLoc = Formatters.intlLocaleForLang(context.locale.languageCode);
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'analytics.daily_revenue'.tr(),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'analytics.daily_revenue_sub'.tr(),
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
          ),
          const SizedBox(height: 16),
          revenue.when(
            loading: () => const SizedBox(
              height: 260,
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) =>
                SizedBox(height: 260, child: Center(child: ErrorCard(error: e, compact: true))),
            data: (points) {
              if (points.isEmpty) {
                return SizedBox(
                  height: 260,
                  child: Center(
                    child: Text(
                      'analytics.no_data'.tr(),
                      style: const TextStyle(color: AppColors.textMuted),
                    ),
                  ),
                );
              }
              final maxY = points.fold<double>(0, (a, b) => a > b.value ? a : b.value);
              final niceMax = maxY <= 0 ? 100.0 : (maxY * 1.25).ceilToDouble();
              return AspectRatio(
                aspectRatio: 2.1,
                child: BarChart(
                  BarChartData(
                    maxY: niceMax,
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: niceMax / 4,
                      getDrawingHorizontalLine: (_) => FlLine(
                        color: AppColors.divider.withValues(alpha: .6),
                        strokeWidth: 1,
                        dashArray: [4, 6],
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 44,
                          interval: niceMax / 4,
                          getTitlesWidget: (v, _) {
                            if (v == 0) return const SizedBox.shrink();
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: Text(
                                Formatters.moneyCompact(v),
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  color: AppColors.textMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 30,
                          getTitlesWidget: (v, _) {
                            final i = v.toInt();
                            if (i < 0 || i >= points.length) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                DateFormat('E', intlLoc).format(points[i].date),
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                    ),
                    barGroups: [
                      for (int i = 0; i < points.length; i++)
                        BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              toY: points[i].value,
                              width: 18,
                              borderRadius: BorderRadius.circular(8),
                              gradient: AppColors.primaryGradient,
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CategoriesCard extends StatelessWidget {
  const _CategoriesCard({required this.categories});

  final AsyncValue<List<CategoryShare>> categories;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'analytics.top_cat'.tr(),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'analytics.top_cat_sub'.tr(),
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 260,
            child: categories.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: ErrorCard(error: e, compact: true)),
              data: (s) => CategoryDonut(shares: s),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopProductsCard extends StatelessWidget {
  const _TopProductsCard({required this.products});

  final AsyncValue<List<ProductSales>> products;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'analytics.best_sellers'.tr(),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'analytics.best_sellers_sub'.tr(),
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
          ),
          const SizedBox(height: 18),
          products.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(4),
              child: ErrorCard(error: e, compact: true),
            ),
            data: (list) {
              if (list.isEmpty) {
                return EmptyState(
                  icon: Icons.local_fire_department_rounded,
                  title: 'analytics.no_sales'.tr(),
                  message: 'analytics.no_sales_sub'.tr(),
                );
              }
              return Column(
                children: [
                  for (int i = 0; i < list.length; i++) ...[
                    _TopRow(rank: i + 1, sale: list[i]),
                    if (i < list.length - 1)
                      const Divider(height: 1, color: AppColors.divider),
                  ]
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TopRow extends StatelessWidget {
  const _TopRow({required this.rank, required this.sale});

  final int rank;
  final ProductSales sale;

  @override
  Widget build(BuildContext context) {
    final lc = context.locale.languageCode;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              gradient: rank <= 3 ? AppColors.primaryGradient : null,
              color: rank > 3 ? AppColors.creamDeep : null,
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Text(
              '$rank',
              style: TextStyle(
                color: rank <= 3 ? Colors.white : AppColors.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 44,
              height: 44,
              child: FoodImage(
                productId: sale.product.id,
                imagePath: sale.product.displayImagePath,
                imageUrl: sale.product.displayImageUrl,
                image: sale.product.image,
                fit: BoxFit.cover,
                iconSize: 18,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sale.product.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  'analytics.units_sold'.tr(namedArgs: {'n': '${sale.units}'}),
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Text(
            Formatters.money(sale.revenue, localeCode: lc),
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.primaryDark,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
