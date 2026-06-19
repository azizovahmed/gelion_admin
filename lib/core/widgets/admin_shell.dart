import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/order_service.dart';
import '../theme/app_colors.dart';
import '../theme/theme_controller.dart';
import '../theme/theme_extensions.dart';
import '../utils/responsive.dart';

class _NavItem {
  const _NavItem(this.labelKey, this.icon, this.path);
  final String labelKey;
  final IconData icon;
  final String path;
}

const _navItems = <_NavItem>[
  _NavItem('nav.dashboard', Icons.dashboard_rounded, AppRoutes.dashboard),
  _NavItem('nav.orders', Icons.receipt_long_rounded, AppRoutes.orders),
  _NavItem('nav.products', Icons.inventory_2_rounded, AppRoutes.products),
  _NavItem('nav.categories', Icons.category_rounded, AppRoutes.categories),
  _NavItem('nav.banners', Icons.image_rounded, AppRoutes.banners),
  _NavItem('nav.analytics', Icons.insights_rounded, AppRoutes.analytics),
  _NavItem('nav.settings', Icons.settings_rounded, AppRoutes.settings),
];

class AdminShell extends ConsumerStatefulWidget {
  const AdminShell({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends ConsumerState<AdminShell> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);
    final isTablet = Responsive.isTablet(context);

    return Scaffold(
      key: _scaffoldKey,
      drawer: isMobile ? _Sidebar(onTap: _closeDrawer) : null,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Row(
          children: [
            if (!isMobile)
              _Sidebar(collapsed: isTablet, onTap: _closeDrawer),
            Expanded(
              child: Column(
                children: [
                  _Topbar(onMenu: () => _scaffoldKey.currentState?.openDrawer()),
                  Expanded(child: widget.child),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _closeDrawer() {
    if (Navigator.of(context).canPop()) Navigator.of(context).pop();
  }
}

class _Sidebar extends ConsumerWidget {
  const _Sidebar({this.collapsed = false, required this.onTap});

  final bool collapsed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = collapsed ? 92.0 : 248.0;
    final location = GoRouterState.of(context).matchedLocation;
    final admin = ref.watch(currentAdminProvider).valueOrNull;

    return Container(
      width: width,
      decoration: BoxDecoration(
        gradient: AppColors.sidebarGradient,
        border: Border(right: BorderSide(color: AppColors.divider)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 24),
          _Brand(collapsed: collapsed),
          const SizedBox(height: 28),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _navItems.length,
              separatorBuilder: (_, __) => const SizedBox(height: 4),
              itemBuilder: (context, i) {
                final item = _navItems[i];
                final selected = item.path == AppRoutes.dashboard
                    ? location == '/'
                    : location.startsWith(item.path);
                return _NavTile(
                  item: item,
                  selected: selected,
                  collapsed: collapsed,
                  onTap: () {
                    onTap();
                    context.go(item.path);
                  },
                );
              },
            ),
          ),
          if (!collapsed)
            Padding(
              padding: const EdgeInsets.all(12),
              child: _AdminProfileCard(name: admin?.fullName, email: admin?.email, avatar: admin?.photoUrl),
            )
          else
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _AvatarCircle(name: admin?.fullName, url: admin?.photoUrl),
            ),
        ],
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand({required this.collapsed});

  final bool collapsed;

  @override
  Widget build(BuildContext context) {
    final accent = context.accentColor;
    final logo = Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        gradient: context.accentGradient,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: .35),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: const Text(
        'G',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 22,
        ),
      ),
    );

    if (collapsed) {
      return Center(child: logo);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          logo,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'brand.gelion'.tr(),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'brand.admin_suite'.tr(),
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                    letterSpacing: .4,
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

class _NavTile extends ConsumerWidget {
  const _NavTile({
    required this.item,
    required this.selected,
    required this.collapsed,
    required this.onTap,
  });

  final _NavItem item;
  final bool selected;
  final bool collapsed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accent = context.accentColor;
    final orders = ref.watch(ordersStreamProvider).valueOrNull ?? const [];
    int? badge;
    if (item.path == AppRoutes.orders) {
      badge = orders
          .where((o) =>
              o.status.name == 'pending' || o.status.name == 'preparing')
          .length;
      if (badge == 0) badge = null;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: EdgeInsets.symmetric(
            horizontal: collapsed ? 0 : 14,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            gradient: selected ? context.accentGradient : null,
            borderRadius: BorderRadius.circular(14),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: .35),
                      blurRadius: 14,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : null,
          ),
          child: collapsed
              ? Center(child: _navIcon(selected, badge))
              : Row(
                  children: [
                    _navIcon(selected, badge),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        item.labelKey.tr(),
                        style: TextStyle(
                          color: selected
                              ? Colors.white
                              : AppColors.textPrimary,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    if (badge != null && badge > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: selected
                              ? Colors.white.withValues(alpha: .25)
                              : accent,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$badge',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _navIcon(bool selected, int? badge) {
    final icon = Icon(
      item.icon,
      size: 22,
      color: selected ? Colors.white : AppColors.textSecondary,
    );
    if (badge == null || !collapsed) return icon;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        icon,
        Positioned(
          top: -4,
          right: -6,
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.danger,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '$badge',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AdminProfileCard extends StatelessWidget {
  const _AdminProfileCard({this.name, this.email, this.avatar});

  final String? name;
  final String? email;
  final String? avatar;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.divider.withValues(alpha: .6),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          _AvatarCircle(name: name, url: avatar, size: 38),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  (name?.isNotEmpty == true) ? name! : context.tr('common.admin'),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if ((email ?? '').isNotEmpty)
                  Text(
                    email!,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AvatarCircle extends StatelessWidget {
  const _AvatarCircle({this.name, this.url, this.size = 32});

  final String? name;
  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final initial = (name?.trim().isNotEmpty == true)
        ? name!.trim()[0].toUpperCase()
        : 'A';

    final child = (url?.isNotEmpty == true)
        ? CachedNetworkImage(
            imageUrl: url!,
            width: size,
            height: size,
            fit: BoxFit.cover,
            placeholder: (_, __) =>
                _initialAvatar(context, initial: initial, size: size),
            errorWidget: (_, __, ___) =>
                _initialAvatar(context, initial: initial, size: size),
          )
        : _initialAvatar(context, initial: initial, size: size);

    return ClipOval(child: SizedBox(width: size, height: size, child: child));
  }

  Widget _initialAvatar(
    BuildContext context, {
    required String initial,
    required double size,
  }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: context.accentGradient,
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.42,
        ),
      ),
    );
  }
}

class _Topbar extends ConsumerWidget {
  const _Topbar({required this.onMenu});

  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMobile = Responsive.isMobile(context);
    final orders = ref.watch(ordersStreamProvider).valueOrNull ?? const [];
    final pending =
        orders.where((o) => o.status.name == 'pending').length;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 16 : 28,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(
          bottom: BorderSide(
            color: isDark ? AppColors.darkDivider : AppColors.divider,
          ),
        ),
      ),
      child: Row(
        children: [
          if (isMobile)
            IconButton(
              icon: const Icon(Icons.menu_rounded),
              onPressed: onMenu,
            )
          else
            const SizedBox.shrink(),
          if (!isMobile) const SizedBox(width: 4),
          Expanded(
            child: Text(
              _routeTitle(context, GoRouterState.of(context).matchedLocation),
              style: TextStyle(
                fontSize: isMobile ? 16 : 18,
                fontWeight: FontWeight.w700,
                color: isDark ? AppColors.darkText : AppColors.textPrimary,
              ),
            ),
          ),
          _IconBadge(
            icon: Icons.notifications_none_rounded,
            badge: pending,
            onTap: () => context.go(AppRoutes.orders),
          ),
          const SizedBox(width: 8),
          _IconBtn(
            icon: Theme.of(context).brightness == Brightness.dark
                ? Icons.light_mode_rounded
                : Icons.dark_mode_rounded,
            onTap: () => ref.read(themeModeProvider.notifier).toggle(),
          ),
          const SizedBox(width: 8),
          _IconBtn(
            icon: Icons.logout_rounded,
            onTap: () async {
              await FirebaseAuth.instance.signOut();
            },
          ),
        ],
      ),
    );
  }

  String _routeTitle(BuildContext context, String path) {
    if (path.startsWith(AppRoutes.orders) && path.length > 7) {
      return context.tr('routes.order_details');
    }
    if (path.startsWith(AppRoutes.orders)) return context.tr('routes.orders_mgmt');
    if (path.startsWith(AppRoutes.products)) return context.tr('routes.products');
    if (path.startsWith(AppRoutes.categories)) return context.tr('routes.categories');
    if (path.startsWith(AppRoutes.banners)) return context.tr('routes.banners');
    if (path.startsWith(AppRoutes.analytics)) return context.tr('routes.analytics');
    if (path.startsWith(AppRoutes.settings)) return context.tr('routes.settings');
    return context.tr('routes.dashboard');
  }
}

class _IconBtn extends StatelessWidget {
  const _IconBtn({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? AppColors.darkCard : Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, size: 20),
        ),
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  const _IconBadge({
    required this.icon,
    required this.badge,
    required this.onTap,
  });

  final IconData icon;
  final int badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        _IconBtn(icon: icon, onTap: onTap),
        if (badge > 0)
          Positioned(
            top: -2,
            right: -2,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.danger,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: Text(
                badge > 99 ? '99+' : '$badge',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
