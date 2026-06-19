import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'timestamp_utils.dart';

enum OrderStatus { pending, preparing, delivering, completed, cancelled }

extension OrderStatusX on OrderStatus {
  /// Localized label for UI (uses easy_localization).
  String trLabel(BuildContext context) {
    switch (this) {
      case OrderStatus.pending:
        return context.tr('order_status.pending');
      case OrderStatus.preparing:
        return context.tr('order_status.preparing');
      case OrderStatus.delivering:
        return context.tr('order_status.delivering');
      case OrderStatus.completed:
        return context.tr('order_status.completed');
      case OrderStatus.cancelled:
        return context.tr('order_status.cancelled');
    }
  }

  /// English label for exports / logs (stable machine-readable display).
  String get labelEn {
    switch (this) {
      case OrderStatus.pending:
        return 'Pending';
      case OrderStatus.preparing:
        return 'Preparing';
      case OrderStatus.delivering:
        return 'Delivering';
      case OrderStatus.completed:
        return 'Completed';
      case OrderStatus.cancelled:
        return 'Cancelled';
    }
  }

  String get key => name;

  Color get bg {
    switch (this) {
      case OrderStatus.pending:
        return AppColors.warningSoft;
      case OrderStatus.preparing:
        return AppColors.infoSoft;
      case OrderStatus.delivering:
        return AppColors.infoSoft;
      case OrderStatus.completed:
        return AppColors.successSoft;
      case OrderStatus.cancelled:
        return AppColors.dangerSoft;
    }
  }

  Color get fg {
    switch (this) {
      case OrderStatus.pending:
        return AppColors.warning;
      case OrderStatus.preparing:
        return AppColors.info;
      case OrderStatus.delivering:
        return AppColors.info;
      case OrderStatus.completed:
        return AppColors.success;
      case OrderStatus.cancelled:
        return AppColors.danger;
    }
  }

  IconData get icon {
    switch (this) {
      case OrderStatus.pending:
        return Icons.hourglass_bottom_rounded;
      case OrderStatus.preparing:
        return Icons.outdoor_grill_rounded;
      case OrderStatus.delivering:
        return Icons.delivery_dining_rounded;
      case OrderStatus.completed:
        return Icons.check_circle_rounded;
      case OrderStatus.cancelled:
        return Icons.cancel_rounded;
    }
  }
}

OrderStatus parseOrderStatus(dynamic value) {
  final str = value?.toString().toLowerCase().trim() ?? '';
  switch (str) {
    case 'pending':
    case 'new':
    case 'placed':
    case 'received':
      return OrderStatus.pending;
    case 'preparing':
    case 'cooking':
    case 'accepted':
    case 'processing':
      return OrderStatus.preparing;
    case 'delivering':
    case 'on_the_way':
    case 'shipping':
    case 'out_for_delivery':
      return OrderStatus.delivering;
    case 'completed':
    case 'delivered':
    case 'done':
      return OrderStatus.completed;
    case 'cancelled':
    case 'canceled':
    case 'refunded':
      return OrderStatus.cancelled;
    default:
      return OrderStatus.pending;
  }
}

class OrderLineItem {
  OrderLineItem({
    required this.productId,
    required this.name,
    required this.price,
    required this.quantity,
    required this.imageUrl,
  });

  final String productId;
  final String name;
  final double price;
  final int quantity;
  final String imageUrl;

  double get subtotal => price * quantity;

  factory OrderLineItem.fromMap(Map<String, dynamic> data) => OrderLineItem(
        productId: readString(data['productId'] ?? data['id']),
        name: readString(data['name'] ?? data['title']),
        price: readDouble(data['price']),
        quantity: readInt(data['quantity'] ?? data['qty'], 1),
        imageUrl: readString(data['imageUrl'] ?? data['image']),
      );

  Map<String, dynamic> toMap() => {
        'productId': productId,
        'name': name,
        'price': price.round(),
        'quantity': quantity,
        'imageUrl': imageUrl,
      };
}

class DeliveryAddress {
  DeliveryAddress({
    required this.fullName,
    required this.phone,
    required this.line1,
    required this.line2,
    required this.city,
    required this.notes,
  });

  final String fullName;
  final String phone;
  final String line1;
  final String line2;
  final String city;
  final String notes;

  String get formatted {
    final parts = [line1, line2, city].where((e) => e.trim().isNotEmpty);
    return parts.join(', ');
  }

  factory DeliveryAddress.fromMap(Map<String, dynamic>? data) {
    final m = data ?? {};
    return DeliveryAddress(
      fullName: readString(m['fullName'] ?? m['name'] ?? m['recipient']),
      phone: readString(m['phone'] ?? m['phoneNumber'] ?? m['mobile']),
      line1: readString(m['line1'] ?? m['address'] ?? m['street']),
      line2: readString(m['line2'] ?? m['apartment']),
      city: readString(m['city']),
      notes: readString(m['notes'] ?? m['comment']),
    );
  }

  /// Firestore: `address` string yoki `{ line1, ... }` map.
  factory DeliveryAddress.fromFirestore(
    dynamic value, {
    String fallbackName = '',
    String fallbackPhone = '',
  }) {
    if (value is String) {
      final text = value.trim();
      if (text.isNotEmpty) {
        return DeliveryAddress(
          fullName: fallbackName,
          phone: fallbackPhone,
          line1: text,
          line2: '',
          city: '',
          notes: '',
        );
      }
    }
    final map = value is Map<String, dynamic>
        ? value
        : value is Map
            ? value.cast<String, dynamic>()
            : null;
    if (map != null && map.isNotEmpty) {
      return DeliveryAddress.fromMap(map);
    }
    return DeliveryAddress(
      fullName: fallbackName,
      phone: fallbackPhone,
      line1: '',
      line2: '',
      city: '',
      notes: '',
    );
  }

  /// Yetkazish bo‘limi uchun — mijoz ma’lumotlaridan fallback.
  DeliveryAddress withCustomerFallback({
    required String customerName,
    required String customerPhone,
  }) =>
      DeliveryAddress(
        fullName: fullName.isNotEmpty ? fullName : customerName,
        phone: phone.isNotEmpty ? phone : customerPhone,
        line1: line1,
        line2: line2,
        city: city,
        notes: notes,
      );
}

class AppOrder {
  AppOrder({
    required this.id,
    required this.orderNumber,
    required this.userId,
    required this.customerName,
    required this.customerEmail,
    required this.customerPhone,
    required this.items,
    required this.subtotal,
    required this.deliveryFee,
    required this.tax,
    required this.discount,
    required this.total,
    required this.status,
    required this.paymentMethod,
    required this.address,
    required this.createdAt,
    required this.updatedAt,
    required this.timeline,
  });

  final String id;
  final String orderNumber;
  final String userId;
  final String customerName;
  final String customerEmail;
  final String customerPhone;
  final List<OrderLineItem> items;
  final double subtotal;
  final double deliveryFee;
  final double tax;
  final double discount;
  final double total;
  final OrderStatus status;
  final String paymentMethod;
  final DeliveryAddress address;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final List<OrderTimelineEntry> timeline;

  int get itemCount => items.fold(0, (a, b) => a + b.quantity);

  /// Yetkazish kartochkasi — manzil bo‘sh bo‘lsa mijoz ismi/telefoni.
  DeliveryAddress get deliveryDisplay =>
      address.withCustomerFallback(
        customerName: customerName,
        customerPhone: customerPhone,
      );

  /// Savatda kiritilgan yetkazish manzili (string yoki map `line1`).
  String get deliveryAddressText {
    final line = address.line1.trim();
    if (line.isNotEmpty) return line;
    final formatted = deliveryDisplay.formatted.trim();
    return formatted;
  }

  bool get hasDeliveryAddress => deliveryAddressText.isNotEmpty;

  AppOrder copyWith({
    String? customerName,
    String? customerEmail,
    String? customerPhone,
    DeliveryAddress? address,
  }) =>
      AppOrder(
        id: id,
        orderNumber: orderNumber,
        userId: userId,
        customerName: customerName ?? this.customerName,
        customerEmail: customerEmail ?? this.customerEmail,
        customerPhone: customerPhone ?? this.customerPhone,
        items: items,
        subtotal: subtotal,
        deliveryFee: deliveryFee,
        tax: tax,
        discount: discount,
        total: total,
        status: status,
        paymentMethod: paymentMethod,
        address: address ?? this.address,
        createdAt: createdAt,
        updatedAt: updatedAt,
        timeline: timeline,
      );

  factory AppOrder.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final customerMap = _nestedMap(data['customer']);

    final rawItems = (data['items'] ?? data['products']) as List? ?? [];
    final items = rawItems
        .whereType<Map>()
        .map((m) => OrderLineItem.fromMap(m.cast<String, dynamic>()))
        .toList();

    final rawTimeline = (data['timeline'] as List?) ?? const [];
    final timeline = rawTimeline
        .whereType<Map>()
        .map((m) => OrderTimelineEntry.fromMap(m.cast<String, dynamic>()))
        .toList();

    final fallbackId = doc.id.length >= 6
        ? doc.id.substring(0, 6).toUpperCase()
        : doc.id.toUpperCase();

    final customerName = _firstNonEmptyString([
      data['customerName'],
      data['userName'],
      data['name'],
      data['fullName'],
      customerMap?['name'],
      customerMap?['fullName'],
    ]);

    final customerEmail = _firstNonEmptyString([
      data['customerEmail'],
      data['userEmail'],
      data['email'],
      customerMap?['email'],
    ]);

    final customerPhone = _firstNonEmptyString([
      data['customerPhone'],
      data['userPhone'],
      data['phone'],
      data['phoneNumber'],
      customerMap?['phone'],
    ]);

    return AppOrder(
      id: doc.id,
      orderNumber: _firstNonEmptyString([
        data['orderNumber'],
        data['orderNo'],
      ], fallback: fallbackId),
      userId: readString(data['userId'] ?? data['uid']),
      customerName: customerName,
      customerEmail: customerEmail,
      customerPhone: customerPhone,
      items: items,
      subtotal: readDouble(data['subtotal']),
      deliveryFee: readDouble(
        data['deliveryFee'] ??
            data['deliveryPrice'] ??
            data['delivery'] ??
            data['shipping'],
      ),
      tax: readDouble(data['tax']),
      discount: readDouble(data['discount']),
      total: readDouble(
        data['total'] ?? data['totalPrice'] ?? data['amount'],
      ),
      status: parseOrderStatus(data['status']),
      paymentMethod: readString(data['paymentMethod'] ?? data['payment'], 'Cash'),
      address: DeliveryAddress.fromFirestore(
        data['address'] ?? data['deliveryAddress'],
        fallbackName: customerName,
        fallbackPhone: customerPhone,
      ),
      createdAt: readDate(data['createdAt'] ?? data['timestamp']),
      updatedAt: readDate(data['updatedAt']),
      timeline: timeline,
    );
  }
}

Map<String, dynamic>? _nestedMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return value.cast<String, dynamic>();
  return null;
}

String _firstNonEmptyString(List<dynamic> values, {String fallback = ''}) {
  for (final v in values) {
    final s = readString(v);
    if (s.isNotEmpty) return s;
  }
  return fallback;
}

class OrderTimelineEntry {
  OrderTimelineEntry({required this.status, required this.timestamp, required this.note});

  final OrderStatus status;
  final DateTime? timestamp;
  final String note;

  factory OrderTimelineEntry.fromMap(Map<String, dynamic> data) =>
      OrderTimelineEntry(
        status: parseOrderStatus(data['status']),
        timestamp: readDate(data['timestamp']),
        note: readString(data['note']),
      );

  Map<String, dynamic> toMap() => {
        'status': status.key,
        'timestamp': timestamp == null
            ? FieldValue.serverTimestamp()
            : Timestamp.fromDate(timestamp!),
        'note': note,
      };
}
