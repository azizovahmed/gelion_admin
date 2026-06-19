import 'dart:typed_data';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/firebase_errors.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/banner_card_image.dart';
import '../../../core/widgets/banner_image_picker.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_card.dart';
import '../../../core/widgets/gradient_button.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/soft_card.dart';
import '../../../data/models/banner.dart';
import '../../../data/services/banner_local_images.dart';
import '../../../data/services/banner_service.dart';
import '../../../data/services/storage_service.dart';

class BannersPage extends ConsumerWidget {
  const BannersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final banners = ref.watch(bannersStreamProvider);
    final isMobile = Responsive.isMobile(context);

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeader(
            title: 'banners.title'.tr(),
            subtitle: 'banners.subtitle'.tr(),
            actions: [
              GradientButton(
                label: 'banners.new'.tr(),
                icon: Icons.add_rounded,
                onPressed: () => _showForm(context),
              ),
            ],
          ),
          const SizedBox(height: 20),
          banners.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 80),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => ErrorCard(error: e),
            data: (list) {
              if (list.isEmpty) {
                return SoftCard(
                  child: EmptyState(
                    icon: Icons.image_rounded,
                    title: 'banners.empty_title'.tr(),
                    message: 'banners.empty_sub'.tr(),
                    action: GradientButton(
                      label: 'banners.new'.tr(),
                      icon: Icons.add_rounded,
                      onPressed: () => _showForm(context),
                    ),
                  ),
                );
              }
              return Column(
                children: list
                    .map((b) => Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: _BannerRow(banner: b),
                        ))
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  void _showForm(BuildContext context, {AppBanner? banner}) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: .35),
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(24),
        child: _BannerForm(banner: banner),
      ),
    );
  }
}

class _BannerRow extends ConsumerWidget {
  const _BannerRow({required this.banner});

  final AppBanner banner;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SoftCard(
      padding: const EdgeInsets.all(16),
      child: LayoutBuilder(
        builder: (context, c) {
          final isNarrow = c.maxWidth < 720;
          final image = BannerCardImage(
            bannerId: banner.id,
            imageUrl: banner.imageUrl,
            imagePath: banner.imagePath,
            width: isNarrow ? double.infinity : 220,
            height: isNarrow ? 160 : 120,
            borderRadius: BorderRadius.circular(16),
            fit: BoxFit.cover,
          );

          final info = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      banner.title.isEmpty ? 'banners.untitled'.tr() : banner.title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (banner.discount.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        banner.discount,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Switch(
                    value: banner.isActive,
                    activeThumbColor: Colors.white,
                    activeTrackColor: AppColors.primary,
                    onChanged: (v) =>
                        ref.read(bannerServiceProvider).toggleActive(banner.id, v),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              if (banner.subtitle.isNotEmpty)
                Text(
                  banner.subtitle,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              const SizedBox(height: 10),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (banner.actionText.isNotEmpty)
                    _Tag(
                        label: 'banners.cta'
                            .tr(namedArgs: {'text': banner.actionText})),
                  if (banner.actionTarget.isNotEmpty)
                    _Tag(
                        label: 'banners.target'
                            .tr(namedArgs: {'target': banner.actionTarget})),
                  _Tag(
                      label: 'banners.order_num'
                          .tr(namedArgs: {'n': '${banner.order}'})),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (_) => Dialog(
                        backgroundColor: Colors.transparent,
                        insetPadding: const EdgeInsets.all(24),
                        child: _BannerForm(banner: banner),
                      ),
                    ),
                    icon: const Icon(Icons.edit_rounded, size: 16),
                    label: Text('common.edit'.tr()),
                  ),
                  IconButton(
                    onPressed: () => _delete(context, ref),
                    icon: const Icon(Icons.delete_outline_rounded),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.dangerSoft,
                      foregroundColor: AppColors.danger,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );

          if (isNarrow) {
            return Column(
              children: [image, const SizedBox(height: 14), info],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              image,
              const SizedBox(width: 18),
              Expanded(child: info),
            ],
          );
        },
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('banners.delete_title'.tr()),
        content: Text('banners.delete_body'.tr()),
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
      await ref.read(bannerServiceProvider).deleteBanner(banner.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('banners.deleted_ok'.tr())),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'banners.save_failed'.tr(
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

class _Tag extends StatelessWidget {
  const _Tag({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.creamDeep,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _BannerForm extends ConsumerStatefulWidget {
  const _BannerForm({this.banner});

  final AppBanner? banner;

  @override
  ConsumerState<_BannerForm> createState() => _BannerFormState();
}

class _BannerFormState extends ConsumerState<_BannerForm> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _title;
  late TextEditingController _subtitle;
  late TextEditingController _actionText;
  late TextEditingController _actionTarget;
  late TextEditingController _discount;
  late TextEditingController _order;
  Uint8List? _bannerImageBytes;
  bool _isActive = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final b = widget.banner ?? AppBanner.empty();
    _title = TextEditingController(text: b.title);
    _subtitle = TextEditingController(text: b.subtitle);
    _actionText = TextEditingController(text: b.actionText);
    _actionTarget = TextEditingController(text: b.actionTarget);
    _discount = TextEditingController(text: b.discount);
    _order = TextEditingController(text: b.order == 0 ? '' : b.order.toString());
    _isActive = b.isActive;
  }

  @override
  void dispose() {
    _title.dispose();
    _subtitle.dispose();
    _actionText.dispose();
    _actionTarget.dispose();
    _discount.dispose();
    _order.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    debugPrint('[BannerForm] _save called');
    if (!_formKey.currentState!.validate()) {
      debugPrint('[BannerForm] Validation failed');
      return;
    }
    debugPrint('[BannerForm] Validation passed, starting save...');
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final svc = ref.read(bannerServiceProvider);
      final storage = ref.read(storageServiceProvider);
      final existing = widget.banner;

      String finalImageUrl = existing?.imageUrl ?? '';
      String finalImagePath = existing?.imagePath ?? '';

      // 1. Upload new image if selected
      if (_bannerImageBytes != null && _bannerImageBytes!.isNotEmpty) {
        try {
          debugPrint('[BannerForm] Uploading image...');
          final result = await storage.uploadBytes(
            bytes: _bannerImageBytes!,
            folder: 'banners',
            filename: 'banner_${DateTime.now().millisecondsSinceEpoch}.jpg',
          );
          finalImageUrl = result.downloadUrl;
          finalImagePath = result.path;
          debugPrint('[BannerForm] Upload successful: $finalImageUrl');
        } catch (uploadError) {
          debugPrint('[BannerForm] Upload FAILED: $uploadError');
          throw Exception('Image upload failed: $uploadError');
        }
      }

      final updated = (existing ?? AppBanner.empty()).copyWith(
        title: _title.text.trim(),
        subtitle: _subtitle.text.trim(),
        imageUrl: finalImageUrl,
        imagePath: finalImagePath,
        actionText: _actionText.text.trim(),
        actionTarget: _actionTarget.text.trim(),
        discount: _discount.text.trim(),
        isActive: _isActive,
        order: int.tryParse(_order.text.trim()) ?? 0,
      );

      debugPrint('[BannerForm] Saving to Firestore...');
      if (existing == null) {
        await svc.createBanner(updated);
      } else {
        await svc.updateBanner(updated);
      }
      debugPrint('[BannerForm] Save successful');

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('banners.saved_ok'.tr())),
      );
      Navigator.pop(context);
    } catch (e) {
      debugPrint('[BannerForm] GLOBAL SAVE ERROR: $e');
      if (mounted) {
        setState(() {
          _error = 'banners.save_failed'.tr(
            namedArgs: {'error': firebaseErrorMessage(e)},
          );
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.banner != null;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640, maxHeight: 760),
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
                    child: const Icon(Icons.image_rounded,
                        color: AppColors.primaryDark),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      isEdit
                          ? 'banners.dialog_edit'.tr()
                          : 'banners.dialog_new'.tr(),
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
                      Text(
                        'products.image_label'.tr(),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textSecondary,
                          letterSpacing: .3,
                        ),
                      ),
                      const SizedBox(height: 8),
                      BannerImagePicker(
                        bytes: _bannerImageBytes,
                        initialUrl: isEdit ? widget.banner!.imageUrl : null,
                        height: 220,
                        onChanged: (bytes) => setState(() {
                          _bannerImageBytes = bytes;
                          debugPrint('[Banner] selected image bytes=${bytes?.length}');
                        }),
                      ),
                      const SizedBox(height: 16),
                      _label('banners.title_field'.tr()),
                      TextFormField(
                        controller: _title,
                        decoration: InputDecoration(
                          hintText: 'banners.title_hint'.tr(),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'common.required'.tr()
                            : null,
                      ),
                      const SizedBox(height: 16),
                      _label('banners.subtitle_field'.tr()),
                      TextFormField(
                        controller: _subtitle,
                        maxLines: 2,
                        decoration: InputDecoration(
                          hintText: 'banners.subtitle_hint'.tr(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      LayoutBuilder(
                        builder: (context, c) {
                          final stack = c.maxWidth < 400;
                          final children = [
                            Expanded(
                              flex: stack ? 0 : 1,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _label('banners.discount_badge'.tr()),
                                  TextFormField(
                                    controller: _discount,
                                    decoration: InputDecoration(
                                      hintText: 'banners.discount_hint'.tr(),
                                    ),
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
                                  _label('banners.order'.tr()),
                                  TextFormField(
                                    controller: _order,
                                    keyboardType: TextInputType.number,
                                    decoration: InputDecoration(
                                      hintText: 'products.stock_hint'.tr(),
                                    ),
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
                      LayoutBuilder(
                        builder: (context, c) {
                          final stack = c.maxWidth < 400;
                          final children = [
                            Expanded(
                              flex: stack ? 0 : 1,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _label('banners.action_text'.tr()),
                                  TextFormField(
                                    controller: _actionText,
                                    decoration: InputDecoration(
                                      hintText: 'banners.action_hint'.tr(),
                                    ),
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
                                  _label('banners.action_target'.tr()),
                                  TextFormField(
                                    controller: _actionTarget,
                                    decoration: InputDecoration(
                                      hintText: 'banners.target_hint'.tr(),
                                    ),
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
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            const Spacer(),
                            Switch(
                              value: _isActive,
                              activeThumbColor: Colors.white,
                              activeTrackColor: AppColors.primary,
                              onChanged: (v) => setState(() => _isActive = v),
                            ),
                          ],
                        ),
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
                      if (_saving) ...[
                        const SizedBox(height: 16),
                        const Center(
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2),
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
                          _saving ? null : () => Navigator.pop(context),
                      child: Text('common.cancel'.tr()),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: GradientButton(
                      label: isEdit
                          ? 'banners.save_changes'.tr()
                          : 'banners.create'.tr(),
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
