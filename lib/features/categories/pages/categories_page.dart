import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_card.dart';
import '../../../core/widgets/gradient_button.dart';
import '../../../core/widgets/image_picker_field.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/soft_card.dart';
import '../../../data/models/category.dart';
import '../../../data/services/category_service.dart';
import '../../../data/services/storage_service.dart';

const _iconChoices = <String, IconData>{
  'fastfood': Icons.fastfood_rounded,
  'local_pizza': Icons.local_pizza_rounded,
  'local_cafe': Icons.local_cafe_rounded,
  'icecream': Icons.icecream_rounded,
  'lunch_dining': Icons.lunch_dining_rounded,
  'restaurant': Icons.restaurant_rounded,
  'cake': Icons.cake_rounded,
  'liquor': Icons.liquor_rounded,
  'rice_bowl': Icons.rice_bowl_rounded,
};

class CategoriesPage extends ConsumerWidget {
  const CategoriesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesStreamProvider);
    final isMobile = Responsive.isMobile(context);

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeader(
            title: 'categories.title'.tr(),
            subtitle: 'categories.subtitle'.tr(),
            actions: [
              GradientButton(
                label: 'categories.new'.tr(),
                icon: Icons.add_rounded,
                onPressed: () => _showForm(context),
              ),
            ],
          ),
          const SizedBox(height: 20),
          categories.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 80),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => ErrorCard(error: e),
            data: (list) {
              if (list.isEmpty) {
                return SoftCard(
                  child: EmptyState(
                    icon: Icons.category_rounded,
                    title: 'categories.empty_title'.tr(),
                    message: 'categories.empty_sub'.tr(),
                    action: GradientButton(
                      label: 'categories.new'.tr(),
                      icon: Icons.add_rounded,
                      onPressed: () => _showForm(context),
                    ),
                  ),
                );
              }
              return LayoutBuilder(
                builder: (context, c) {
                  final w = c.maxWidth;
                  final cols = w > 1300
                      ? 4
                      : w > 950
                          ? 3
                          : w > 620
                              ? 2
                              : 1;
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: list.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: cols,
                      crossAxisSpacing: 20,
                      mainAxisSpacing: 20,
                      childAspectRatio: 1.35,
                    ),
                    itemBuilder: (_, i) => _CategoryCard(category: list[i]),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  void _showForm(BuildContext context, {Category? category}) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: .35),
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(24),
        child: _CategoryForm(category: category),
      ),
    );
  }
}

class _CategoryCard extends ConsumerWidget {
  const _CategoryCard({required this.category});

  final Category category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final icon = _iconChoices[category.iconName] ?? Icons.fastfood_rounded;

    return SoftCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(16),
                  image: category.imageUrl.isEmpty
                      ? null
                      : DecorationImage(
                          image: CachedNetworkImageProvider(category.imageUrl),
                          fit: BoxFit.cover,
                        ),
                ),
                alignment: Alignment.center,
                child: category.imageUrl.isEmpty
                    ? Icon(icon, color: Colors.white, size: 26)
                    : null,
              ),
              const Spacer(),
              IconButton(
                tooltip: 'common.edit'.tr(),
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => Dialog(
                    backgroundColor: Colors.transparent,
                    insetPadding: const EdgeInsets.all(24),
                    child: _CategoryForm(category: category),
                  ),
                ),
                icon: const Icon(Icons.edit_rounded),
              ),
              IconButton(
                tooltip: 'common.delete'.tr(),
                onPressed: () => _delete(context, ref),
                icon: const Icon(Icons.delete_outline_rounded),
                color: AppColors.danger,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            category.name.isEmpty ? 'common.untitled'.tr() : category.name,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          Text(
            category.description.isEmpty
                ? 'common.no_description'.tr()
                : category.description,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 12.5,
              height: 1.4,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const Spacer(),
          Row(
            children: [
              _statusDot(category.isActive),
              const SizedBox(width: 8),
              Text(
                category.isActive ? 'common.active'.tr() : 'common.hidden'.tr(),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: category.isActive
                      ? AppColors.success
                      : AppColors.textMuted,
                ),
              ),
              const Spacer(),
              Text(
                'categories.card_order'.tr(namedArgs: {'n': '${category.order}'}),
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statusDot(bool active) => Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: active ? AppColors.success : AppColors.textMuted,
          shape: BoxShape.circle,
        ),
      );

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('categories.delete_title'.tr()),
        content: Text(
          'categories.delete_body'.tr(namedArgs: {'name': category.name}),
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
    if (ok == true) {
      try {
        await ref.read(categoryServiceProvider).deleteCategory(category.id);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('categories.deleted_ok'.tr())),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'categories.save_failed'.tr(namedArgs: {'error': '$e'}),
              ),
              backgroundColor: AppColors.danger,
            ),
          );
        }
      }
    }
  }
}

int? _parseOrderInput(String raw) {
  final normalized = raw.replaceAll(RegExp(r'[\s,]'), '');
  if (normalized.isEmpty) return 0;
  return int.tryParse(normalized);
}

class _CategoryForm extends ConsumerStatefulWidget {
  const _CategoryForm({this.category});

  final Category? category;

  @override
  ConsumerState<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends ConsumerState<_CategoryForm> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _name;
  late TextEditingController _description;
  late TextEditingController _order;
  Uint8List? _imageBytes;
  String? _imageFilename;
  String? _imageUrl;
  String _iconName = 'fastfood';
  bool _isActive = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final c = widget.category ?? Category.empty();
    _name = TextEditingController(text: c.name);
    _description = TextEditingController(text: c.description);
    _order = TextEditingController(text: c.order == 0 ? '' : c.order.toString());
    _imageUrl = c.imageUrl.isEmpty ? null : c.imageUrl;
    _iconName = c.iconName.isEmpty ? 'fastfood' : c.iconName;
    _isActive = c.isActive;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _order.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      String imageUrl = _imageUrl ?? '';
      if (_imageBytes != null) {
        imageUrl = (await ref.read(storageServiceProvider).uploadBytes(
              bytes: _imageBytes!,
              folder: 'categories',
              filename: _imageFilename ?? 'category.png',
            ))
            .downloadUrl;
      }

      final order = _parseOrderInput(_order.text.trim());
      if (order == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('categories.val_order'.tr()),
              backgroundColor: AppColors.danger,
            ),
          );
        }
        return;
      }

      final svc = ref.read(categoryServiceProvider);
      final existing = widget.category;
      final updated = (existing ?? Category.empty()).copyWith(
        name: _name.text.trim(),
        description: _description.text.trim(),
        imageUrl: imageUrl,
        iconName: _iconName,
        order: order,
        isActive: _isActive,
      );

      if (existing == null) {
        await svc.createCategory(updated);
      } else {
        await svc.updateCategory(Category(
          id: existing.id,
          name: updated.name,
          description: updated.description,
          imageUrl: updated.imageUrl,
          iconName: updated.iconName,
          color: existing.color,
          order: updated.order,
          isActive: updated.isActive,
          createdAt: existing.createdAt,
        ));
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('categories.saved_ok'.tr())),
      );
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'categories.save_failed'.tr(namedArgs: {'error': '$e'}),
            ),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.category != null;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 620, maxHeight: 720),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(24, 22, 16, 16),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.divider)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primaryGlow,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.category_rounded,
                        color: AppColors.primaryDark),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      isEdit
                          ? 'categories.dialog_edit'.tr()
                          : 'categories.dialog_new'.tr(),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ImagePickerField(
                        label: 'products.image_label'.tr(),
                        imageUrl: _imageUrl,
                        bytes: _imageBytes,
                        onChanged: (bytes, filename) => setState(() {
                          _imageBytes = bytes;
                          _imageFilename = filename;
                          if (bytes == null) _imageUrl = null;
                        }),
                      ),
                      const SizedBox(height: 16),
                      _label('categories.name'.tr()),
                      TextFormField(
                        controller: _name,
                        decoration: InputDecoration(
                          hintText: 'categories.name_hint'.tr(),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'common.required'.tr()
                            : null,
                      ),
                      const SizedBox(height: 16),
                      _label('categories.description'.tr()),
                      TextFormField(
                        controller: _description,
                        maxLines: 3,
                        decoration: InputDecoration(
                          hintText: 'categories.desc_hint'.tr(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _label('categories.icon'.tr()),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: _iconChoices.entries.map((e) {
                          final selected = _iconName == e.key;
                          return InkWell(
                            onTap: () => setState(() => _iconName = e.key),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                gradient:
                                    selected ? context.accentGradient : null,
                                color: selected ? null : AppColors.creamDeep,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                e.value,
                                color: selected
                                    ? Colors.white
                                    : AppColors.textPrimary,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _label('categories.display_order'.tr()),
                                TextFormField(
                                  controller: _order,
                                  keyboardType: TextInputType.number,
                                  decoration: InputDecoration(
                                    hintText: 'products.stock_hint'.tr(),
                                  ),
                                  validator: (v) =>
                                      _parseOrderInput(v ?? '') == null
                                          ? 'categories.val_order'.tr()
                                          : null,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _label('categories.status'.tr()),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.creamDeep,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      Text(
                                        'common.active'.tr(),
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const Spacer(),
                                      Switch(
                                        value: _isActive,
                                        activeThumbColor: Colors.white,
                                        activeTrackColor: AppColors.primary,
                                        onChanged: (v) =>
                                            setState(() => _isActive = v),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 18),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.divider)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed:
                          _saving ? null : () => Navigator.pop(context),
                      child: Text('common.cancel'.tr()),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: GradientButton(
                      label: isEdit
                          ? 'categories.save_changes'.tr()
                          : 'categories.create'.tr(),
                      icon: Icons.check_rounded,
                      loading: _saving,
                      expanded: true,
                      onPressed: _save,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: AppColors.textSecondary,
            letterSpacing: .3,
          ),
        ),
      );
}
