import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/order.dart';
import '../models/product.dart';
import 'auth_service.dart';
import 'order_service.dart';
import 'product_service.dart';

class DashboardStats {
  DashboardStats({
    required this.totalOrders,
    required this.totalRevenue,
    required this.totalUsers,
    required this.totalProducts,
    required this.todayOrders,
    required this.todayRevenue,
    required this.pendingOrders,
  });

  final int totalOrders;
  final double totalRevenue;
  final int totalUsers;
  final int totalProducts;
  final int todayOrders;
  final double todayRevenue;
  final int pendingOrders;
}

class DailyPoint {
  DailyPoint(this.date, this.value);
  final DateTime date;
  final double value;
}

class CategoryShare {
  CategoryShare(this.label, this.value);
  final String label;
  final double value;
}

class ProductSales {
  ProductSales(this.product, this.units, this.revenue);
  final Product product;
  final int units;
  final double revenue;
}

final dashboardStatsProvider = StreamProvider<DashboardStats>((ref) {
  return ref.watch(analyticsServiceProvider).watchDashboardStats();
});

final last7DaysRevenueProvider = StreamProvider<List<DailyPoint>>((ref) {
  return ref.watch(analyticsServiceProvider).watchLast7DaysRevenue();
});

final topProductsProvider = StreamProvider<List<ProductSales>>((ref) {
  return ref.watch(analyticsServiceProvider).watchTopProducts();
});

final categoryBreakdownProvider = StreamProvider<List<CategoryShare>>((ref) {
  return ref.watch(analyticsServiceProvider).watchCategoryBreakdown();
});

final analyticsServiceProvider = Provider<AnalyticsService>((ref) {
  return AnalyticsService(
    db: ref.watch(firestoreProvider),
    productService: ref.watch(productServiceProvider),
    orderService: ref.watch(orderServiceProvider),
  );
});

class AnalyticsService {
  AnalyticsService({
    required this.db,
    required this.productService,
    required this.orderService,
  });

  final FirebaseFirestore db;
  final ProductService productService;
  final OrderService orderService;

  Stream<DashboardStats> watchDashboardStats() {
    return orderService.watchOrders().asyncMap((orders) async {
      final products = await db.collection('foods').get();
      int users = 0;
      try {
        final usersSnap = await db.collection('users').count().get();
        users = usersSnap.count ?? 0;
      } catch (_) {
        users = (await db.collection('users').get()).size;
      }

      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);

      final activeOrders = orders.where((o) => o.status != OrderStatus.cancelled);

      final totalRevenue =
          activeOrders.fold<double>(0, (sum, o) => sum + o.total);
      final todayList = activeOrders.where(
          (o) => o.createdAt != null && o.createdAt!.isAfter(startOfDay));
      final todayRevenue = todayList.fold<double>(0, (sum, o) => sum + o.total);
      final pending =
          orders.where((o) => o.status == OrderStatus.pending).length;

      return DashboardStats(
        totalOrders: orders.length,
        totalRevenue: totalRevenue,
        totalUsers: users,
        totalProducts: products.size,
        todayOrders: todayList.length,
        todayRevenue: todayRevenue,
        pendingOrders: pending,
      );
    });
  }

  Stream<List<DailyPoint>> watchLast7DaysRevenue() {
    return orderService.watchOrders().map((orders) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final days = List.generate(
        7,
        (i) => today.subtract(Duration(days: 6 - i)),
      );

      return days.map((d) {
        final dayOrders = orders.where((o) {
          if (o.status == OrderStatus.cancelled) return false;
          final c = o.createdAt;
          if (c == null) return false;
          return c.year == d.year && c.month == d.month && c.day == d.day;
        });
        final total = dayOrders.fold<double>(0, (sum, o) => sum + o.total);
        return DailyPoint(d, total);
      }).toList();
    });
  }

  Stream<List<ProductSales>> watchTopProducts({int limit = 6}) {
    return orderService.watchOrders().asyncMap((orders) async {
      final Map<String, int> qty = {};
      final Map<String, double> rev = {};
      for (final o in orders) {
        if (o.status == OrderStatus.cancelled) continue;
        for (final item in o.items) {
          qty[item.productId] = (qty[item.productId] ?? 0) + item.quantity;
          rev[item.productId] =
              (rev[item.productId] ?? 0) + item.price * item.quantity;
        }
      }

      final productsSnap = await db.collection('foods').get();
      final byId = {
        for (final d in productsSnap.docs) d.id: Product.fromDoc(d),
      };

      final entries = qty.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      return entries.take(limit).map((e) {
        final p = byId[e.key];
        return ProductSales(
          p ??
              Product.empty().copyWith(
                name: tr(
                  'orders.deleted_product',
                  namedArgs: {'id': e.key.length >= 4 ? e.key.substring(0, 4) : e.key},
                ),
              ),
          e.value,
          rev[e.key] ?? 0,
        );
      }).toList();
    });
  }

  Stream<List<CategoryShare>> watchCategoryBreakdown() {
    return orderService.watchOrders().asyncMap((orders) async {
      final productsSnap = await db.collection('foods').get();
      final byId = {
        for (final d in productsSnap.docs) d.id: Product.fromDoc(d),
      };

      final Map<String, double> totals = {};
      for (final o in orders) {
        if (o.status == OrderStatus.cancelled) continue;
        for (final item in o.items) {
          final cat = byId[item.productId]?.categoryName.trim();
          final key = (cat == null || cat.isEmpty) ? 'Other' : cat;
          totals[key] = (totals[key] ?? 0) + (item.price * item.quantity);
        }
      }

      final list = totals.entries
          .map((e) => CategoryShare(e.key, e.value))
          .toList();
      list.sort((a, b) => b.value.compareTo(a.value));
      return list.take(6).toList();
    });
  }
}
