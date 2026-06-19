import 'dart:typed_data';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/firebase_errors.dart';
import '../../../core/utils/image_upload_utils.dart';
import '../../../core/widgets/gradient_button.dart';
import '../../../core/widgets/image_picker_field.dart';
import '../../../data/models/category.dart';
import '../../../data/models/product.dart';
import '../../../data/services/category_service.dart';
import '../../../data/services/product_service.dart';
import '../../../core/utils/product_image_debug.dart';
import '../../../data/services/storage_service.dart';

Future<void> showProductFormDialog(BuildContext context, {Product? product}) async {
  await showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: .35),
    builder: (_) {
      final isMobile = MediaQuery.sizeOf(context).width < 640;
      return Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.all(isMobile ? 12 : 24),
        child: ProductFormDialog(product: product),
      );
    },
  );
}
class ProductFormDialog extends ConsumerStatefulWidget {
  const ProductFormDialog({super.key, this.product});

  final Product? product;

  @override
  ConsumerState<ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends ConsumerState<ProductFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _name;
  late TextEditingController _description;
  late TextEditingController _price;
  late TextEditingController _stock;

  Uint8List? _imageBytes;
  String? _imageFilename;
  String? _imagePath;
  String? _previewUrl;
  bool _imageRemoved = false;

  String _categoryId = '';
  String _categoryName = '';
  bool _isPopular = false;
  bool _isAvailable = true;
  bool _saving = false;
  bool _uploadingImage = false;
  double? _uploadProgress;
  String? _error;
  String? _uploadedPathForRollback;

  @override
  void initState() {
    super.initState();
    final p = widget.product ?? Product.empty();
    _name = TextEditingController(text: p.name);
    _description = TextEditingController(text: p.description);
    _price = TextEditingController(
      text: p.price == 0 ? '' : p.price.round().toString(),
    );
    _stock = TextEditingController(text: p.stock == 0 ? '' : p.stock.toString());
    _categoryId = p.categoryId;
    _categoryName = p.categoryName;
    _isPopular = p.isPopular;
    _isAvailable = p.isAvailable;
    final path = p.displayImagePath;
    _imagePath = path.isEmpty ? null : path;
    final url = p.displayImageUrl;
    _previewUrl = url.isEmpty ? null : url;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _price.dispose();
    _stock.dispose();
    super.dispose();
  }

  void _resolveCategoryFromProvider() {
    if (_categoryId.isNotEmpty) return;
    final cats = ref.read(categoriesStreamProvider).valueOrNull;
    if (cats == null || cats.isEmpty) return;
    _categoryId = cats.first.id;
    _categoryName = cats.first.name;
  }

  Future<void> _onImageChanged(Uint8List? bytes, String? filename) async {
    if (bytes == null || bytes.isEmpty) {
      setState(() {
        _imageBytes = null;
        _imageFilename = null;
        _imageRemoved = true;
        _imagePath = null;
        _previewUrl = null;
      });
      return;
    }

    setState(() {
      _imageBytes = bytes;
      _imageFilename = filename;
      _imageRemoved = false;
      _previewUrl = null;
    });

    await _uploadPickedImage(bytes, filename ?? 'food.jpg');
  }

  Future<void> _uploadPickedImage(Uint8List bytes, String filename) async {
    if (!mounted) return;
    setState(() {
      _uploadingImage = true;
      _uploadProgress = 0;
      _error = null;
    });

    try {
      final prepared = await prepareImageForUpload(bytes);
      final upload = await ref
          .read(storageServiceProvider)
          .uploadBytes(
            bytes: prepared,
            folder: 'foods',
            filename: filename,
            onProgress: (p) {
              if (mounted) setState(() => _uploadProgress = p);
            },
          )
          .timeout(const Duration(seconds: 120));

      final storage = ref.read(storageServiceProvider);
      storage.cacheDownloadUrl(upload.path, upload.downloadUrl);
      storage.cacheImageBytes(upload.path, prepared);
      ref.invalidate(storageImageProvider(upload.path));

      if (!mounted) return;
      setState(() {
        _imagePath = upload.path;
        _previewUrl = upload.downloadUrl;
        _uploadedPathForRollback = upload.path;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'products.image_upload_failed'.tr(
            namedArgs: {'error': firebaseErrorMessage(e)},
          );
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_error!),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _uploadingImage = false;
          _uploadProgress = null;
        });
      }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('products.form_invalid'.tr()),
            backgroundColor: AppColors.danger,
          ),
        );
      }
      return;
    }
    _resolveCategoryFromProvider();
    if (_categoryId.isEmpty) {
      setState(() => _error = 'products.val_category'.tr());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('products.val_category'.tr()),
            backgroundColor: AppColors.danger,
          ),
        );
      }
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
      _uploadProgress = null;
    });

    final existing = widget.product;
    final previousImagePath = existing?.displayImagePath.trim() ?? '';

    try {
      if (_uploadingImage) {
        throw StateError('products.image_still_uploading'.tr());
      }

      var imagePath = _imageRemoved
          ? ''
          : (_imagePath ?? previousImagePath).trim();

      if (_imageBytes != null &&
          _imageBytes!.isNotEmpty &&
          imagePath.isEmpty) {
        await _uploadPickedImage(_imageBytes!, _imageFilename ?? 'food.jpg');
        imagePath = (_imagePath ?? '').trim();
      }

      if (_imageBytes != null &&
          _imageBytes!.isNotEmpty &&
          imagePath.isEmpty) {
        throw StateError('products.image_upload_required'.tr());
      }

      var savedImageUrl = _imageRemoved
          ? ''
          : (_previewUrl?.trim().isNotEmpty == true
              ? _previewUrl!.trim()
              : (existing?.displayImageUrl ?? ''));

      if (!_imageRemoved &&
          imagePath.isNotEmpty &&
          !savedImageUrl.startsWith('http')) {
        final resolved =
            await ref.read(storageServiceProvider).getDownloadUrl(imagePath);
        if (resolved != null && resolved.isNotEmpty) {
          savedImageUrl = resolved;
        }
      }

      if (!_imageRemoved &&
          imagePath.isNotEmpty &&
          !savedImageUrl.startsWith('http')) {
        throw StateError('products.image_upload_required'.tr());
      }

      final svc = ref.read(productServiceProvider);
      final draft = (existing ?? Product.empty()).copyWith(
        name: _name.text.trim(),
        description: _description.text.trim(),
        price: Formatters.parsePrice(_price.text).toDouble(),
        stock: int.tryParse(_stock.text.trim()) ?? 0,
        imagePath: imagePath,
        image: imagePath,
        imageUrl: savedImageUrl,
        categoryId: _categoryId,
        categoryName: _categoryName,
        isPopular: _isPopular,
        isAvailable: _isAvailable,
      );

      if (existing == null) {
        final id = await svc.createProduct(draft);
        ProductImageDebug.firestoreSave(
          productId: id,
          imagePath: imagePath,
          imageUrl: savedImageUrl,
        );
      } else {
        await svc.updateProduct(
          Product(
            id: existing.id,
            name: draft.name,
            description: draft.description,
            price: draft.price,
            imagePath: draft.imagePath,
            image: draft.imagePath,
            imageUrl: draft.imageUrl,
            categoryId: draft.categoryId,
            categoryName: draft.categoryName,
            stock: draft.stock,
            isPopular: draft.isPopular,
            isAvailable: draft.isAvailable,
            rating: existing.rating,
            tags: existing.tags,
            createdAt: existing.createdAt,
            updatedAt: DateTime.now(),
          ),
        );
      }

      if (existing != null &&
          previousImagePath.isNotEmpty &&
          previousImagePath != imagePath) {
        await ref.read(storageServiceProvider).deleteByPath(previousImagePath);
      }

      _uploadedPathForRollback = null;

      if (imagePath.isNotEmpty && _imageBytes != null && _imageBytes!.isNotEmpty) {
        ref.read(storageServiceProvider).cacheImageBytes(imagePath, _imageBytes!);
        ref.invalidate(storageImageProvider(imagePath));
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('products.saved_ok'.tr()),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (existing == null &&
          _uploadedPathForRollback != null &&
          _uploadedPathForRollback!.isNotEmpty) {
        await ref
            .read(storageServiceProvider)
            .deleteByPath(_uploadedPathForRollback!);
      }
      if (mounted) {
        final msg = 'products.save_failed'.tr(
          namedArgs: {'error': firebaseErrorMessage(e)},
        );
        setState(() => _error = msg);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          _uploadingImage = false;
          _uploadProgress = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesStreamProvider);
    final isEdit = widget.product != null;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 760, maxHeight: 720),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(24, 22, 16, 18),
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
                    child: const Icon(Icons.inventory_2_rounded,
                        color: AppColors.primaryDark),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          isEdit
                              ? 'products.dialog_edit'.tr()
                              : 'products.dialog_add'.tr(),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isEdit
                              ? 'products.dialog_edit_sub'.tr()
                              : 'products.dialog_add_sub'.tr(),
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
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
                        imageUrl: _previewUrl ?? widget.product?.displayImageUrl,
                        imagePath: _imagePath,
                        previewUrl: _previewUrl,
                        bytes: _imageBytes,
                        isUploading: _uploadingImage,
                        uploadProgress: _uploadProgress,
                        onChanged: _onImageChanged,
                      ),
                      const SizedBox(height: 20),
                      _label('products.product_name'.tr()),
                      TextFormField(
                        controller: _name,
                        decoration: InputDecoration(
                          hintText: 'products.name_hint'.tr(),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'products.val_name'.tr()
                            : null,
                      ),
                      const SizedBox(height: 16),
                      LayoutBuilder(
                        builder: (context, c) {
                          final stack = c.maxWidth < 420;
                          final children = [
                            Expanded(
                              flex: stack ? 0 : 1,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _label('products.price_uzs'.tr()),
                                  TextFormField(
                                    controller: _price,
                                    keyboardType: TextInputType.number,
                                    decoration: InputDecoration(
                                      hintText: 'products.price_hint'.tr(),
                                      suffixText: Formatters.currencySuffix,
                                    ),
                                    validator: (v) {
                                      final trimmed = v?.trim() ?? '';
                                      if (trimmed.isEmpty) {
                                        return 'products.val_price'.tr();
                                      }
                                      final cleaned = trimmed.replaceAll(
                                        RegExp(r'[\s,\u00A0\u202F]'),
                                        '',
                                      );
                                      if (!RegExp(r'^\d+$').hasMatch(cleaned)) {
                                        return 'products.val_price'.tr();
                                      }
                                      return null;
                                    },
                                  ),
                                ],
                              ),
                            ),
                            if (!stack) const SizedBox(width: 16) else const SizedBox(height: 16),
                            Expanded(
                              flex: stack ? 0 : 1,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _label('products.stock'.tr()),
                                  TextFormField(
                                    controller: _stock,
                                    keyboardType: TextInputType.number,
                                    decoration: InputDecoration(
                                      hintText: 'products.stock_hint'.tr(),
                                    ),
                                    validator: (v) {
                                      final trimmed = v?.trim() ?? '';
                                      if (trimmed.isEmpty) return null;
                                      final value = int.tryParse(trimmed);
                                      if (value == null || value < 0) {
                                        return 'products.val_stock'.tr();
                                      }
                                      return null;
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ];

                          if (stack) {
                            return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: children);
                          }
                          return Row(children: children);
                        },
                      ),
                      const SizedBox(height: 16),
                      _label('products.category'.tr()),
                      categoriesAsync.when(
                        loading: () => const LinearProgressIndicator(),
                        error: (e, _) => Text(
                          'products.categories_load_error'
                              .tr(namedArgs: {'error': '$e'}),
                        ),
                        data: (cats) {
                          if (_categoryId.isEmpty && cats.isNotEmpty) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (!mounted || _categoryId.isNotEmpty) return;
                              setState(() {
                                _categoryId = cats.first.id;
                                _categoryName = cats.first.name;
                              });
                            });
                          }
                          return _CategoryDropdown(
                            categories: cats,
                            selectedId: _categoryId,
                            onChanged: (cat) => setState(() {
                              _categoryId = cat.id;
                              _categoryName = cat.name;
                            }),
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      _label('products.description'.tr()),
                      TextFormField(
                        controller: _description,
                        maxLines: 4,
                        decoration: InputDecoration(
                          hintText: 'products.desc_hint'.tr(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _label('products.visibility'.tr()),
                      Wrap(
                        spacing: 16,
                        runSpacing: 12,
                        children: [
                          _SwitchTile(
                            label: 'products.available_sale'.tr(),
                            value: _isAvailable,
                            onChanged: (v) => setState(() => _isAvailable = v),
                          ),
                          _SwitchTile(
                            label: 'products.mark_popular'.tr(),
                            value: _isPopular,
                            onChanged: (v) => setState(() => _isPopular = v),
                          ),
                        ],
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.dangerSoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _error!,
                            style: const TextStyle(
                              color: AppColors.danger,
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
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
                          _saving ? null : () => Navigator.of(context).pop(),
                      child: Text('common.cancel'.tr()),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: GradientButton(
                      label: isEdit
                          ? 'products.save_changes'.tr()
                          : 'products.create'.tr(),
                      icon: Icons.check_rounded,
                      loading: _saving || _uploadingImage,
                      expanded: true,
                      onPressed: (_saving || _uploadingImage) ? null : _save,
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

class _CategoryDropdown extends StatelessWidget {
  const _CategoryDropdown({
    required this.categories,
    required this.selectedId,
    required this.onChanged,
  });

  final List<Category> categories;
  final String selectedId;
  final ValueChanged<Category> onChanged;

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.warningSoft,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          'products.no_categories'.tr(),
          style: const TextStyle(
              fontWeight: FontWeight.w700, color: AppColors.warning),
        ),
      );
    }

    final ids = categories.map((c) => c.id).toSet();
    final current = ids.contains(selectedId) ? selectedId : null;

    return DropdownButtonFormField<String>(
      value: current,
      isExpanded: true,
      hint: Text('products.category_hint'.tr()),
      items: categories
          .map(
            (c) => DropdownMenuItem(
              value: c.id,
              child: Text(c.name),
            ),
          )
          .toList(),
      onChanged: (id) {
        final cat = categories.firstWhere((c) => c.id == id);
        onChanged(cat);
      },
      validator: (v) =>
          v == null ? 'products.val_category'.tr() : null,
    );
  }
}

class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.creamDeep,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(width: 8),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: Colors.white,
            activeTrackColor: AppColors.primary,
          ),
        ],
      ),
    );
  }
}
