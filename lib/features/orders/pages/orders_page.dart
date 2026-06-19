import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/app_search_field.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_card.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/soft_card.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../data/models/order.dart';
import '../../../data/services/order_service.dart';

final _searchProvider = StateProvider<String>((_) => '');
final _statusFilterProvider = StateProvider<OrderStatus?>((_) => null);

class OrdersPage extends ConsumerStatefulWidget {
  const OrdersPage({super.key});

  @override
  ConsumerState<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends ConsumerState<OrdersPage> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);
    final ordersAsync = ref.watch(ordersStreamProvider);
    final query = ref.watch(_searchProvider).toLowerCase().trim();
    final statusFilter = ref.watch(_statusFilterProvider);

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeader(
            title: 'orders.title'.tr(),
            subtitle: 'orders.subtitle'.tr(),
            actions: [
              AppSearchField(
                controller: _searchCtrl,
                hint: 'orders.search_hint'.tr(),
                width: isMobile ? double.infinity : 380,
                onChanged: (v) => ref.read(_searchProvider.notifier).state = v,
              ),
            ],
          ),
          const SizedBox(height: 18),
          _StatusFilterBar(
            current: statusFilter,
            onChange: (s) => ref.read(_statusFilterProvider.notifier).state = s,
          ),
          const SizedBox(height: 20),
          SoftCard(
            padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 8),
            child: ordersAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 60),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Padding(
                padding: const EdgeInsets.all(20),
                child: ErrorCard(error: e),
              ),
              data: (all) {
                final filtered = all.where((o) {
                  if (statusFilter != null && o.status != statusFilter) {
                    return false;
                  }
                  if (query.isEmpty) return true;
                  return o.orderNumber.toLowerCase().contains(query) ||
                      o.id.toLowerCase().contains(query) ||
                      o.customerName.toLowerCase().contains(query) ||
                      o.customerEmail.toLowerCase().contains(query) ||
                      o.customerPhone.toLowerCase().contains(query);
                }).toList();

                if (filtered.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 60),
                    child: EmptyState(
                      icon: Icons.receipt_long_rounded,
                      title: 'orders.no_match'.tr(),
                      message: 'orders.no_match_sub'.tr(),
                    ),
                  );
                }
                return _OrdersTable(orders: filtered);
              },
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _StatusFilterBar extends StatelessWidget {
  const _StatusFilterBar({required this.current, required this.onChange});

  final OrderStatus? current;
  final ValueChanged<OrderStatus?> onChange;

  @override
  Widget build(BuildContext context) {
    final items = <(_ChipDef, OrderStatus?)>[
      (const _ChipDef('filters.all', Icons.list_alt_rounded), null),
      (const _ChipDef('order_status.pending', Icons.hourglass_bottom_rounded), OrderStatus.pending),
      (const _ChipDef('order_status.preparing', Icons.outdoor_grill_rounded), OrderStatus.preparing),
      (const _ChipDef('order_status.delivering', Icons.delivery_dining_rounded), OrderStatus.delivering),
      (const _ChipDef('order_status.completed', Icons.check_circle_rounded), OrderStatus.completed),
      (const _ChipDef('order_status.cancelled', Icons.cancel_rounded), OrderStatus.cancelled),
    ];

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: items.map((e) {
        final selected = current == e.$2;
        final accent = context.accentColor;
        return InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () => onChange(e.$2),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              gradient: selected ? context.accentGradient : null,
              color: selected ? null : Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected ? Colors.transparent : AppColors.divider,
              ),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: accent.withValues(alpha: .25),
                        blurRadius: 12,
                        offset: const Offset(0, 8),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  e.$1.icon,
                  size: 14,
                  color: selected ? Colors.white : AppColors.textSecondary,
                ),
                const SizedBox(width: 7),
                Text(
                  e.$1.labelKey.tr(),
                  style: TextStyle(
                    color: selected ? Colors.white : AppColors.textPrimary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _ChipDef {
  const _ChipDef(this.labelKey, this.icon);
  final String labelKey;
  final IconData icon;
}

class _OrdersTable extends ConsumerWidget {
  const _OrdersTable({required this.orders});

  final List<AppOrder> orders;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isMobile = Responsive.isMobile(context);

    if (isMobile) {
      return Column(
        children: orders
            .map((o) => _MobileOrderTile(order: o))
            .toList(),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: MediaQuery.sizeOf(context).width - 360),
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(AppColors.creamDeep),
          headingTextStyle: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w800,
            letterSpacing: .4,
          ),
          dataRowMinHeight: 64,
          dataRowMaxHeight: 80,
          columnSpacing: 28,
          horizontalMargin: 24,
          columns: [
            DataColumn(label: Text('orders.column_order'.tr())),
            DataColumn(label: Text('orders.column_customer'.tr())),
            DataColumn(label: Text('orders.column_items'.tr())),
            DataColumn(label: Text('orders.column_total'.tr())),
            DataColumn(label: Text('orders.column_status'.tr())),
            DataColumn(label: Text('orders.column_placed'.tr())),
            DataColumn(label: Text('orders.column_actions'.tr())),
          ],
          rows: orders.map((o) {
            final lc = context.locale.languageCode;
            return DataRow(
              onSelectChanged: (_) =>
                  context.go('${AppRoutes.orders}/${o.id}'),
              cells: [
                DataCell(
                  Text(
                    '#${o.orderNumber}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                DataCell(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        o.customerName.isNotEmpty
                            ? o.customerName
                            : context.tr('common.guest'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      if (o.customerEmail.isNotEmpty)
                        Text(
                          o.customerEmail,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11.5,
                          ),
                        ),
                    ],
                  ),
                ),
                DataCell(Text('${o.itemCount}')),
                DataCell(
                  Text(
                    Formatters.money(o.total, localeCode: lc),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                DataCell(
                  StatusChip(
                    label: o.status.trLabel(context),
                    bg: o.status.bg,
                    fg: o.status.fg,
                    icon: o.status.icon,
                  ),
                ),
                DataCell(
                  Text(
                    Formatters.relative(o.createdAt),
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                DataCell(_RowActions(order: o)),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _RowActions extends ConsumerWidget {
  const _RowActions({required this.order});

  final AppOrder order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<OrderStatus>(
      tooltip: 'orders.tooltip_update'.tr(),
      icon: const Icon(Icons.more_vert_rounded),
      onSelected: (status) async {
        await ref
            .read(orderServiceProvider)
            .updateStatus(order.id, status, note: 'Updated from admin');
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'orders.order_updated'.tr(namedArgs: {
                  'id': order.orderNumber,
                  'status': status.trLabel(context),
                }),
              ),
            ),
          );
        }
      },
      itemBuilder: (ctx) => [
        for (final s in OrderStatus.values)
          PopupMenuItem(
            value: s,
            child: Row(
              children: [
                Icon(s.icon, size: 16, color: s.fg),
                const SizedBox(width: 10),
                Text(
                  'orders.mark_status'.tr(
                    namedArgs: {'status': s.trLabel(ctx)},
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _MobileOrderTile extends ConsumerWidget {
  const _MobileOrderTile({required this.order});

  final AppOrder order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lc = context.locale.languageCode;
    return InkWell(
      onTap: () => context.go('${AppRoutes.orders}/${order.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  '#${order.orderNumber}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                StatusChip(
                  label: order.status.trLabel(context),
                  bg: order.status.bg,
                  fg: order.status.fg,
                  icon: order.status.icon,
                  compact: true,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              order.customerName.isNotEmpty
                  ? order.customerName
                  : context.tr('common.guest'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              '${order.itemCount} ${order.itemCount == 1 ? context.tr('common.item') : context.tr('common.items')} • ${Formatters.relative(order.createdAt)}',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
            const SizedBox(height: 6),
            Text(
              Formatters.money(order.total, localeCode: lc),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryDark,
              ),
            ),
            const Divider(height: 24, color: AppColors.divider),
          ],
        ),
      ),
    );
  }
}
