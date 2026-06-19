import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/widgets/admin_shell.dart';
import '../data/services/auth_service.dart';
import '../features/analytics/pages/analytics_page.dart';
import '../features/auth/pages/login_page.dart';
import '../features/banners/pages/banners_page.dart';
import '../features/categories/pages/categories_page.dart';
import '../features/dashboard/pages/dashboard_page.dart';
import '../features/orders/pages/order_detail_page.dart';
import '../features/orders/pages/orders_page.dart';
import '../features/products/pages/products_page.dart';
import '../features/settings/pages/settings_page.dart';

class AppRoutes {
  AppRoutes._();

  static const login = '/login';
  static const dashboard = '/';
  static const orders = '/orders';
  static const orderDetail = '/orders/:id';
  static const products = '/products';
  static const categories = '/categories';
  static const banners = '/banners';
  static const analytics = '/analytics';
  static const settings = '/settings';
}

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = _AuthRouterNotifier(ref);

  return GoRouter(
    initialLocation: AppRoutes.dashboard,
    refreshListenable: notifier,
    redirect: (context, state) {
      final isLoggedIn = ref.read(firebaseAuthProvider).currentUser != null;
      final goingToLogin = state.matchedLocation == AppRoutes.login;

      if (!isLoggedIn && !goingToLogin) return AppRoutes.login;
      if (isLoggedIn && goingToLogin) return AppRoutes.dashboard;
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.login,
        builder: (_, __) => const LoginPage(),
      ),
      ShellRoute(
        builder: (_, __, child) => AdminShell(child: child),
        routes: [
          GoRoute(
            path: AppRoutes.dashboard,
            pageBuilder: (_, __) => const NoTransitionPage(child: DashboardPage()),
          ),
          GoRoute(
            path: AppRoutes.orders,
            pageBuilder: (_, __) => const NoTransitionPage(child: OrdersPage()),
            routes: [
              GoRoute(
                path: ':id',
                pageBuilder: (_, state) => NoTransitionPage(
                  child: OrderDetailPage(orderId: state.pathParameters['id']!),
                ),
              ),
            ],
          ),
          GoRoute(
            path: AppRoutes.products,
            pageBuilder: (_, __) => const NoTransitionPage(child: ProductsPage()),
          ),
          GoRoute(
            path: AppRoutes.categories,
            pageBuilder: (_, __) => const NoTransitionPage(child: CategoriesPage()),
          ),
          GoRoute(
            path: AppRoutes.banners,
            pageBuilder: (_, __) => const NoTransitionPage(child: BannersPage()),
          ),
          GoRoute(
            path: AppRoutes.analytics,
            pageBuilder: (_, __) => const NoTransitionPage(child: AnalyticsPage()),
          ),
          GoRoute(
            path: AppRoutes.settings,
            pageBuilder: (_, __) => const NoTransitionPage(child: SettingsPage()),
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Text(
          'common.page_not_found'.tr(
            namedArgs: {'uri': state.uri.toString()},
          ),
        ),
      ),
    ),
  );
});

class _AuthRouterNotifier extends ChangeNotifier {
  _AuthRouterNotifier(this._ref) {
    _subscription = _ref
        .read(firebaseAuthProvider)
        .authStateChanges()
        .listen((_) => notifyListeners());
  }

  final Ref _ref;
  late final StreamSubscription<User?> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
