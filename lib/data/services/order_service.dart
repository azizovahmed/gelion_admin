import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/order.dart';
import '../models/timestamp_utils.dart';
import 'auth_service.dart';

final orderServiceProvider = Provider<OrderService>(
  (ref) => OrderService(ref.watch(firestoreProvider)),
);

/// Real-time stream of ALL orders. Mirrors mobile app placeOrder() which writes here.
final ordersStreamProvider = StreamProvider<List<AppOrder>>((ref) {
  final service = ref.watch(orderServiceProvider);
  return service.watchOrders().asyncMap((orders) async {
    if (orders.isEmpty) return orders;
    return Future.wait(orders.map(service.enrichWithUserProfile));
  });
});

final recentOrdersStreamProvider = StreamProvider<List<AppOrder>>(
  (ref) => ref.watch(orderServiceProvider).watchOrders(limit: 8),
);

final orderByIdProvider = StreamProvider.family<AppOrder?, String>((ref, id) {
  final service = ref.watch(orderServiceProvider);
  return service.watchOrder(id).asyncMap((order) async {
    if (order == null) return null;
    return service.enrichWithUserProfile(order);
  });
});

class OrderService {
  OrderService(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _ref => _db.collection('orders');

  Stream<List<AppOrder>> watchOrders({int? limit}) {
    Query<Map<String, dynamic>> q = _ref.orderBy('createdAt', descending: true);
    if (limit != null) q = q.limit(limit);
    return q.snapshots().map((s) => s.docs.map(AppOrder.fromDoc).toList());
  }

  Stream<AppOrder?> watchOrder(String id) {
    return _ref.doc(id).snapshots().map((d) => d.exists ? AppOrder.fromDoc(d) : null);
  }

  /// Buyurtmada email/telefon bo‘lmasa `users/{uid}` dan to‘ldiradi.
  Future<AppOrder> enrichWithUserProfile(AppOrder order) async {
    final needsProfile = order.customerEmail.isEmpty ||
        order.customerPhone.isEmpty ||
        order.customerName.isEmpty;
    if (!needsProfile || order.userId.isEmpty) return order;

    try {
      final snap = await _db.collection('users').doc(order.userId).get();
      if (!snap.exists) return order;
      final u = snap.data() ?? {};
      return order.copyWith(
        customerName: order.customerName.isEmpty
            ? readString(u['fullName'] ?? u['name'])
            : order.customerName,
        customerEmail:
            order.customerEmail.isEmpty ? readString(u['email']) : order.customerEmail,
        customerPhone:
            order.customerPhone.isEmpty ? readString(u['phone']) : order.customerPhone,
      );
    } catch (_) {
      return order;
    }
  }

  Future<void> updateStatus(String id, OrderStatus status, {String note = ''}) async {
    final entry = OrderTimelineEntry(
      status: status,
      timestamp: DateTime.now(),
      note: note,
    );
    await _ref.doc(id).update({
      'status': status.key,
      'updatedAt': FieldValue.serverTimestamp(),
      'timeline': FieldValue.arrayUnion([entry.toMap()..['timestamp'] = Timestamp.fromDate(entry.timestamp!)]),
    });
  }

  Future<void> deleteOrder(String id) => _ref.doc(id).delete();
}
