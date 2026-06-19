import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/food_image.dart';
import '../../../core/widgets/error_card.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/soft_card.dart';
import '../../../core/widgets/stat_card.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../data/models/order.dart';
import '../../../data/services/analytics_service.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/order_service.dart';
import '../../../data/services/product_service.dart';
import '../widgets/category_donut.dart';
import '../widgets/revenue_chart.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(dashboardStatsProvider);
    final revenue = ref.watch(last7DaysRevenueProvider);
    final categories = ref.watch(categoryBreakdownProvider);
    final recent = ref.watch(recentOrdersStreamProvider);
    final popular = ref.watch(popularProductsStreamProvider);
    final admin = ref.watch(currentAdminProvider).valueOrNull;

    final isMobile = Responsive.isMobile(context);

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeader(
            title: 'dashboard.welcome'.tr(namedArgs: {
              'name': admin?.fullName.split(' ').first ?? context.tr('common.admin'),
            }),
            subtitle: 'dashboard.subtitle'.tr(),
            actions: [
              OutlinedButton.icon(
                onPressed: () => context.go(AppRoutes.analytics),
                icon: const Icon(Icons.insights_rounded, size: 18),
                label: Text('dashboard.view_analytics'.tr()),
              ),
              ElevatedButton.icon(
                onPressed: () => context.go(AppRoutes.orders),
                icon: const Icon(Icons.receipt_long_rounded, size: 18),
                label: Text('dashboard.all_orders'.tr()),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _StatsGrid(stats: stats),
          const SizedBox(height: 24),
          LayoutBuilder(
            builder: (context, c) {
              final wide = c.maxWidth > 1100;
              if (wide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 7,
                      child: _RevenueCard(revenue: revenue),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      flex: 5,
                      child: _CategoriesCard(categories: categories),
                    ),
                  ],
                );
              }
              return Column(
                children: [
                  _RevenueCard(revenue: revenue),
                  const SizedBox(height: 20),
                  _CategoriesCard(categories: categories),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          LayoutBuilder(
            builder: (context, c) {
              final wide = c.maxWidth > 1100;
              if (wide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 7, child: _RecentOrdersCard(orders: recent)),
                    const SizedBox(width: 20),
                    Expanded(flex: 5, child: _PopularProductsCard(products: popular)),
                  ],
                );
              }
              return Column(
                children: [
                  _RecentOrdersCard(orders: recent),
                  const SizedBox(height: 20),
                  _PopularProductsCard(products: popular),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.stats});

  final AsyncValue<DashboardStats> stats;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final cols = w > 1280
            ? 4
            : w > 900
                ? 3
                : w > 560
                    ? 2
                    : 1;
        return stats.when(
          loading: () => _grid(cols, List.generate(4, (_) => const SkeletonStatCard())),
          error: (e, _) => ErrorCard(error: e),
          data: (s) {
            final lc = context.locale.languageCode;
            return _grid(cols, [
            StatCard(
              label: 'dashboard.total_revenue'.tr(),
              value: Formatters.money(s.totalRevenue, localeCode: lc),
              icon: Icons.payments_rounded,
              gradient: AppColors.cardHighlight,
              delta: s.todayRevenue > 0
                  ? 'dashboard.today_plus'.tr(namedArgs: {
                      'amount': Formatters.money(s.todayRevenue, localeCode: lc),
                    })
                  : null,
            ),
            StatCard(
              label: 'dashboard.total_orders'.tr(),
              value: '${s.totalOrders}',
              icon: Icons.shopping_bag_rounded,
              color: AppColors.primaryDark,
              delta: s.todayOrders > 0
                  ? 'dashboard.today_orders_delta'.tr(
                      namedArgs: {'n': '${s.todayOrders}'},
                    )
                  : null,
            ),
            StatCard(
              label: 'dashboard.pending_orders'.tr(),
              value: '${s.pendingOrders}',
              icon: Icons.hourglass_top_rounded,
              color: AppColors.primary,
            ),
            StatCard(
              label: 'dashboard.total_customers'.tr(),
              value: '${s.totalUsers}',
              icon: Icons.people_alt_rounded,
              color: AppColors.primaryDark,
            ),
            StatCard(
              label: 'dashboard.products'.tr(),
              value: '${s.totalProducts}',
              icon: Icons.inventory_rounded,
              color: AppColors.primary,
            ),
          ]);
          },
        );
      },
    );
  }

  Widget _grid(int cols, List<Widget> items) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: cols,
        crossAxisSpacing: 20,
        mainAxisSpacing: 20,
        childAspectRatio: 1.55,
      ),
      itemBuilder: (_, i) => items[i],
    );
  }
}

class _RevenueCard extends StatelessWidget {
  const _RevenueCard({required this.revenue});

  final AsyncValue<List<DailyPoint>> revenue;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'dashboard.revenue_7d'.tr(),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'dashboard.revenue_7d_sub'.tr(),
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primaryGlow,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.circle, size: 8, color: AppColors.primary),
                    const SizedBox(width: 6),
                    Text(
                      'common.live'.tr(),
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          revenue.when(
            loading: () => const SizedBox(
              height: 240,
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => ErrorCard(error: e, compact: true),
            data: (data) => RevenueChart(points: data),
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
            'dashboard.top_categories'.tr(),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'dashboard.top_categories_sub'.tr(),
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 230,
            child: categories.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: ErrorCard(error: e, compact: true)),
              data: (data) => CategoryDonut(shares: data),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentOrdersCard extends StatelessWidget {
  const _RecentOrdersCard({required this.orders});

  final AsyncValue<List<AppOrder>> orders;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'dashboard.recent_orders'.tr(),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'dashboard.recent_orders_sub'.tr(),
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => context.go(AppRoutes.orders),
                child: Text(
                  'common.view_all'.tr(),
                  style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          orders.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 60),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(4),
              child: ErrorCard(error: e, compact: true),
            ),
            data: (list) {
              if (list.isEmpty) {
                return EmptyState(
                  icon: Icons.inbox_rounded,
                  title: 'dashboard.no_orders'.tr(),
                  message: 'dashboard.no_orders_sub'.tr(),
                );
              }
              return Column(
                children: [
                  for (final o in list) ...[
                    _OrderRow(order: o),
                    if (o != list.last)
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

class _OrderRow extends StatelessWidget {
  const _OrderRow({required this.order});

  final AppOrder order;

  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => context.go('${AppRoutes.orders}/${order.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.primaryGlow,
              child: Text(
                _initials(order.customerName),
                style: const TextStyle(
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.customerName.isNotEmpty
                        ? order.customerName
                        : context.tr('common.guest'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '#${order.orderNumber}',
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            if (!isMobile) ...[
              const SizedBox(width: 8),
              Expanded(
                flex: 3,
                child: StatusChip(
                  label: order.status.trLabel(context),
                  bg: order.status.bg,
                  fg: order.status.fg,
                  icon: order.status.icon,
                  compact: true,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: Text(
                  Formatters.relative(order.createdAt),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const SizedBox(width: 8),
            Text(
              Formatters.money(order.total, localeCode: context.locale.languageCode),
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted, size: 20),
          ],
        ),
      ),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(' ').where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'G';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}

class _PopularProductsCard extends StatelessWidget {
  const _PopularProductsCard({required this.products});

  final AsyncValue<List<dynamic>> products;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'dashboard.popular'.tr(),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'dashboard.popular_sub'.tr(),
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => context.go(AppRoutes.products),
                child: Text(
                  'common.manage'.tr(),
                  style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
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
                  title: 'dashboard.no_popular'.tr(),
                  message: 'dashboard.no_popular_sub'.tr(),
                );
              }
              return Column(
                children: list
                    .take(6)
                    .map((p) => _PopularRow(
                          productId: p.id,
                          imagePath: p.displayImagePath,
                          imageUrl: p.displayImageUrl,
                          image: p.image,
                          name: p.name,
                          price: p.price,
                        ))
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _PopularRow extends StatelessWidget {
  const _PopularRow({
    required this.productId,
    required this.imagePath,
    required this.imageUrl,
    required this.image,
    required this.name,
    required this.price,
  });

  final String productId;
  final String imagePath;
  final String imageUrl;
  final String image;
  final String name;
  final double price;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 44,
              height: 44,
              child: FoodImage(
                productId: productId,
                imagePath: imagePath,
                imageUrl: imageUrl,
                image: image,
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
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  'dashboard.popular_pick'.tr(),
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Text(
            Formatters.money(price, localeCode: context.locale.languageCode),
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.primaryDark,
              fontSize: 13.5,
            ),
          ),
        ],
      ),
    );
  }
}
