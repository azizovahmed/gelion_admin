import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../../core/utils/firebase_errors.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/app_search_field.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_card.dart';
import '../../../core/utils/product_image_debug.dart';
import '../../../core/widgets/product_card_image.dart';
import '../../../core/widgets/gradient_button.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/soft_card.dart';
import '../../../data/models/product.dart';
import '../../../data/services/product_service.dart';
import 'product_form_dialog.dart';

final _searchProvider = StateProvider<String>((_) => '');
final _categoryFilterProvider = StateProvider<String?>((_) => null);

class ProductsPage extends ConsumerStatefulWidget {
  const ProductsPage({super.key});

  @override
  ConsumerState<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends ConsumerState<ProductsPage> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);
    final productsAsync = ref.watch(productsStreamProvider);
    final query = ref.watch(_searchProvider).toLowerCase().trim();
    final categoryFilter = ref.watch(_categoryFilterProvider);

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeader(
            title: 'products.title'.tr(),
            subtitle: 'products.subtitle'.tr(),
            actions: [
              AppSearchField(
                controller: _searchCtrl,
                hint: 'products.search_hint'.tr(),
                width: isMobile ? double.infinity : 320,
                onChanged: (v) => ref.read(_searchProvider.notifier).state = v,
              ),
              GradientButton(
                label: 'products.add'.tr(),
                icon: Icons.add_rounded,
                onPressed: () => showProductFormDialog(context),
              ),
            ],
          ),
          const SizedBox(height: 18),
          productsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 80),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) =>
                Padding(padding: const EdgeInsets.all(4), child: ErrorCard(error: e)),
            data: (all) {
              final categories = <String>{};
              for (final p in all) {
                if (p.categoryName.isNotEmpty) categories.add(p.categoryName);
              }

              final filtered = all.where((p) {
                if (categoryFilter != null && p.categoryName != categoryFilter) {
                  return false;
                }
                if (query.isEmpty) return true;
                return p.name.toLowerCase().contains(query) ||
                    p.description.toLowerCase().contains(query) ||
                    p.categoryName.toLowerCase().contains(query);
              }).toList();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (categories.isNotEmpty)
                    _CategoryFilterChips(
                      categories: categories.toList()..sort(),
                      current: categoryFilter,
                      onChange: (v) =>
                          ref.read(_categoryFilterProvider.notifier).state = v,
                    ),
                  const SizedBox(height: 16),
                  if (filtered.isEmpty)
                    SoftCard(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 40),
                        child: EmptyState(
                          icon: Icons.inventory_2_rounded,
                          title: 'products.no_products'.tr(),
                          message: 'products.no_products_sub'.tr(),
                        ),
                      ),
                    )
                  else
                    _ProductGrid(products: filtered),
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

class _CategoryFilterChips extends StatelessWidget {
  const _CategoryFilterChips({
    required this.categories,
    required this.current,
    required this.onChange,
  });

  final List<String> categories;
  final String? current;
  final ValueChanged<String?> onChange;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _chip(context, 'filters.all'.tr(), current == null, () => onChange(null)),
          const SizedBox(width: 8),
          ...categories.map(
            (c) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _chip(context, c, current == c, () => onChange(c)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(
    BuildContext context,
    String label,
    bool selected,
    VoidCallback onTap,
  ) {
    final accent = context.accentColor;
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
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
                    blurRadius: 14,
                    offset: const Offset(0, 8),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.textPrimary,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

int _productGridColumns(double width) {
  if (width > 1400) return 4;
  if (width > 1100) return 3;
  if (width > 700) return 2;
  return 1;
}

class _ProductGrid extends StatelessWidget {
  const _ProductGrid({required this.products});

  final List<Product> products;

  static const double _spacing = 20;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = _productGridColumns(constraints.maxWidth);
        final itemWidth = cols == 1
            ? constraints.maxWidth
            : (constraints.maxWidth - _spacing * (cols - 1)) / cols;

        return Wrap(
          spacing: _spacing,
          runSpacing: _spacing,
          alignment: WrapAlignment.start,
          children: [
            for (final product in products)
              SizedBox(
                width: itemWidth,
                child: _ProductCard(
                  product: product,
                  compact: itemWidth < 360,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ProductCard extends ConsumerWidget {
  const _ProductCard({
    required this.product,
    this.compact = false,
  });

  final Product product;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.read(productServiceProvider);
    final lc = context.locale.languageCode;
    final path = product.displayImagePath;
    final url = product.displayImageUrl;

    ProductImageDebug.productCard(
      productId: product.id,
      name: product.name,
      imagePath: product.imagePath,
      imageUrl: product.imageUrl,
      displayPath: path,
      displayUrl: url,
    );

    return SoftCard(
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: compact ? 1.35 : 1.45,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(22),
                  ),
                  child: ProductCardImage(
                    key: ValueKey('${product.id}-${product.imagePath}-${product.imageUrl}-${product.image}'),
                    productId: product.id,
                    imagePath: path.isNotEmpty ? path : null,
                    imageUrl: url.isNotEmpty ? url : null,
                    image: product.image.isNotEmpty ? product.image : null,
                    fit: BoxFit.cover,
                  ),
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (product.isPopular)
                        _Pill(
                            label: 'products.popular_badge'.tr(),
                            color: AppColors.primary),
                      if (!product.isAvailable)
                        _Pill(
                            label: 'products.out_of_stock'.tr(),
                            color: AppColors.danger),
                    ],
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: _RoundIconBtn(
                    icon: Icons.edit_rounded,
                    onTap: () => showProductFormDialog(context, product: product),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              14,
              16,
              compact ? 12 : 14,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final stackToggles = compact || constraints.maxWidth < 300;

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            product.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          Formatters.money(product.price, localeCode: lc),
                          style: const TextStyle(
                            color: AppColors.primaryDark,
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      product.description.isEmpty
                          ? 'common.no_description'.tr()
                          : product.description,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _MetaPill(
                          icon: Icons.category_rounded,
                          label: product.categoryName.isEmpty
                              ? 'products.uncategorized'.tr()
                              : product.categoryName,
                        ),
                        _MetaPill(
                          icon: Icons.inventory_rounded,
                          label: 'products.in_stock'.tr(namedArgs: {
                            'n': '${product.stock}',
                          }),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (stackToggles) ...[
                      _Toggle(
                        label: 'products.available'.tr(),
                        value: product.isAvailable,
                        onChanged: (v) =>
                            service.setAvailable(product.id, v),
                      ),
                      const SizedBox(height: 4),
                      _Toggle(
                        label: 'products.popular_toggle'.tr(),
                        value: product.isPopular,
                        onChanged: (v) =>
                            service.togglePopular(product.id, v),
                      ),
                    ] else
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _Toggle(
                              label: 'products.available'.tr(),
                              value: product.isAvailable,
                              onChanged: (v) =>
                                  service.setAvailable(product.id, v),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _Toggle(
                              label: 'products.popular_toggle'.tr(),
                              value: product.isPopular,
                              onChanged: (v) =>
                                  service.togglePopular(product.id, v),
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 38,
                            child: OutlinedButton.icon(
                              onPressed: () => showProductFormDialog(
                                context,
                                product: product,
                              ),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                              icon: const Icon(Icons.edit_rounded, size: 16),
                              label: Text(
                                'common.edit'.tr(),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: 'common.delete'.tr(),
                          onPressed: () => _confirmDelete(context, ref),
                          style: IconButton.styleFrom(
                            fixedSize: const Size(38, 38),
                            padding: EdgeInsets.zero,
                            backgroundColor: AppColors.dangerSoft,
                            foregroundColor: AppColors.danger,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('products.delete_title'.tr()),
        content: Text(
          'products.delete_body'.tr(namedArgs: {'name': product.name}),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('common.cancel'.tr()),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('common.delete'.tr()),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(productServiceProvider).deleteProduct(product.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('products.deleted_ok'.tr())),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'products.save_failed'.tr(
                namedArgs: {'error': firebaseErrorMessage(e)},
              ),
            ),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: .3,
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.creamDeep,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.textSecondary),
          const SizedBox(width: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Switch(
          value: value,
          onChanged: onChanged,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          activeThumbColor: Colors.white,
          activeTrackColor: AppColors.primary,
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
              height: 1.2,
            ),
          ),
        ),
      ],
    );
  }
}

class _RoundIconBtn extends StatelessWidget {
  const _RoundIconBtn({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Icon(icon, size: 16, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}
