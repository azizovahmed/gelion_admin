import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_card.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/soft_card.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../data/models/order.dart';
import '../../../data/services/order_service.dart';

class OrderDetailPage extends ConsumerWidget {
  const OrderDetailPage({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderAsync = ref.watch(orderByIdProvider(orderId));
    final isMobile = Responsive.isMobile(context);

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 28),
      child: orderAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.symmetric(vertical: 80),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (e, _) => ErrorCard(error: e),
        data: (order) {
          if (order == null) {
            return EmptyState(
              icon: Icons.search_off_rounded,
              title: 'orders.not_found'.tr(),
              message: 'orders.not_found_sub'.tr(),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PageHeader(
                title: 'orders.detail_title'.tr(namedArgs: {'id': order.orderNumber}),
                subtitle: 'orders.placed'.tr(namedArgs: {
                  'time': Formatters.dateTime(
                    order.createdAt,
                    localeCode: context.locale.languageCode,
                  ),
                }),
                actions: [
                  OutlinedButton.icon(
                    onPressed: () => context.go(AppRoutes.orders),
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: Text('orders.back_orders'.tr()),
                  ),
                  _UpdateStatusButton(order: order),
                ],
              ),
              const SizedBox(height: 18),
              LayoutBuilder(
                builder: (context, c) {
                  final wide = c.maxWidth > 1000;
                  if (wide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 7, child: _LeftColumn(order: order)),
                        const SizedBox(width: 20),
                        Expanded(flex: 5, child: _RightColumn(order: order)),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      _LeftColumn(order: order),
                      const SizedBox(height: 20),
                      _RightColumn(order: order),
                    ],
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LeftColumn extends StatelessWidget {
  const _LeftColumn({required this.order});

  final AppOrder order;

  @override
  Widget build(BuildContext context) {
    final lc = context.locale.languageCode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'orders.order_items'.tr(),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const Spacer(),
                  StatusChip(
                    label: order.status.trLabel(context),
                    bg: order.status.bg,
                    fg: order.status.fg,
                    icon: order.status.icon,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (order.items.isEmpty)
                Text(
                  'orders.no_items'.tr(),
                  style: const TextStyle(color: AppColors.textMuted),
                )
              else
                for (final item in order.items) ...[
                  _LineItem(item: item),
                  if (item != order.items.last)
                    const Divider(height: 18, color: AppColors.divider),
                ],
              const SizedBox(height: 14),
              const Divider(color: AppColors.divider),
              const SizedBox(height: 10),
              _summaryRow(context, 'orders.subtotal', order.subtotal),
              if (order.deliveryFee > 0)
                _summaryRow(context, 'orders.delivery_fee', order.deliveryFee),
              if (order.tax > 0) _summaryRow(context, 'orders.tax', order.tax),
              if (order.discount > 0)
                _summaryRow(context, 'orders.discount', -order.discount,
                    negative: true),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'common.total'.tr(),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    Formatters.money(order.total, localeCode: lc),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'orders.timeline'.tr(),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              _Timeline(order: order),
            ],
          ),
        ),
      ],
    );
  }

  Widget _summaryRow(
    BuildContext context,
    String labelKey,
    double value, {
    bool negative = false,
  }) {
    final lc = context.locale.languageCode;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              labelKey.tr(),
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ),
          Text(
            Formatters.money(value, localeCode: lc),
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: negative ? AppColors.success : AppColors.textPrimary,
              fontSize: 13.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _LineItem extends StatelessWidget {
  const _LineItem({required this.item});

  final OrderLineItem item;

  @override
  Widget build(BuildContext context) {
    final lc = context.locale.languageCode;
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 56,
            height: 56,
            child: item.imageUrl.isEmpty
                ? Container(
                    color: AppColors.primaryGlow,
                    alignment: Alignment.center,
                    child: const Icon(Icons.fastfood_rounded,
                        color: AppColors.primaryDark),
                  )
                : CachedNetworkImage(
                    imageUrl: item.imageUrl,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(color: AppColors.primaryGlow),
                    errorWidget: (_, __, ___) => Container(
                      color: AppColors.primaryGlow,
                      alignment: Alignment.center,
                      child: const Icon(Icons.broken_image,
                          color: AppColors.primaryDark, size: 18),
                    ),
                  ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.name.isNotEmpty ? item.name : 'orders.item_fallback'.tr(),
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              const SizedBox(height: 2),
              Text(
                '${Formatters.money(item.price, localeCode: lc)} × ${item.quantity}',
                style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
              ),
            ],
          ),
        ),
        Text(
          Formatters.money(item.subtotal, localeCode: lc),
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
        ),
      ],
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.order});

  final AppOrder order;

  @override
  Widget build(BuildContext context) {
    final lc = context.locale.languageCode;
    final events = <_TimelineEvent>[
      _TimelineEvent(
        status: OrderStatus.pending,
        label: 'orders.order_placed'.tr(),
        time: order.createdAt,
        note: 'orders.order_received'.tr(),
      ),
    ];
    for (final t in order.timeline) {
      events.add(_TimelineEvent(
        status: t.status,
        label: t.status.trLabel(context),
        time: t.timestamp,
        note: t.note,
      ));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < events.length; i++) ...[
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: events[i].status.bg,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(events[i].status.icon,
                          size: 14, color: events[i].status.fg),
                    ),
                    if (i < events.length - 1)
                      Expanded(
                        child: Container(
                          width: 2,
                          color: AppColors.divider,
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          events[i].label,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          Formatters.dateTime(events[i].time, localeCode: lc),
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11.5,
                          ),
                        ),
                        if (events[i].note.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            events[i].note,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ]
      ],
    );
  }
}

class _TimelineEvent {
  _TimelineEvent({
    required this.status,
    required this.label,
    required this.time,
    required this.note,
  });

  final OrderStatus status;
  final String label;
  final DateTime? time;
  final String note;
}

class _RightColumn extends StatelessWidget {
  const _RightColumn({required this.order});

  final AppOrder order;

  @override
  Widget build(BuildContext context) {
    final lc = context.locale.languageCode;
    final dash = 'common.emdash'.tr();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'orders.customer'.tr(),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              _kv(context, 'orders.name',
                  order.customerName.isEmpty ? dash : order.customerName),
              _kv(context, 'settings.email',
                  order.customerEmail.isEmpty ? dash : order.customerEmail),
              _kv(context, 'orders.phone',
                  order.customerPhone.isEmpty ? dash : order.customerPhone),
              _kv(context, 'orders.user_id',
                  order.userId.isEmpty ? dash : order.userId),
            ],
          ),
        ),
        const SizedBox(height: 20),
        SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'orders.delivery_address'.tr(),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              _kv(
                context,
                'orders.recipient',
                order.deliveryDisplay.fullName.isEmpty
                    ? dash
                    : order.deliveryDisplay.fullName,
              ),
              _kv(
                context,
                'orders.phone',
                order.deliveryDisplay.phone.isEmpty
                    ? dash
                    : order.deliveryDisplay.phone,
              ),
              _kvAddress(
                context,
                'orders.address',
                order.hasDeliveryAddress
                    ? order.deliveryAddressText
                    : 'orders.no_address'.tr(),
              ),
              if (order.deliveryDisplay.notes.isNotEmpty)
                _kv(context, 'orders.notes', order.deliveryDisplay.notes),
            ],
          ),
        ),
        const SizedBox(height: 20),
        SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'orders.payment'.tr(),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              _kv(
                  context,
                  'orders.method',
                  order.paymentMethod.isEmpty
                      ? 'common.cash'.tr()
                      : order.paymentMethod),
              _kv(context, 'common.total',
                  Formatters.money(order.total, localeCode: lc)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _kv(BuildContext context, String trKey, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 92,
              child: Text(
                trKey.tr(),
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Expanded(
              child: Text(
                v,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _kvAddress(BuildContext context, String trKey, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 92,
              child: Text(
                trKey.tr(),
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Expanded(
              child: Text(
                v,
                softWrap: true,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      );
}

class _UpdateStatusButton extends ConsumerWidget {
  const _UpdateStatusButton({required this.order});

  final AppOrder order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<OrderStatus>(
      tooltip: 'orders.tooltip_update'.tr(),
      onSelected: (status) async {
        await ref.read(orderServiceProvider).updateStatus(
              order.id,
              status,
              note: 'orders.timeline_update_note'.tr(),
            );
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'orders.status_updated'.tr(namedArgs: {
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
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          gradient: context.accentGradient,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: context.accentColor.withValues(alpha: .35),
              blurRadius: 14,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.update_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(
              'orders.update_status'.tr(),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.expand_more_rounded, color: Colors.white, size: 18),
          ],
        ),
      ),
    );
  }
}
