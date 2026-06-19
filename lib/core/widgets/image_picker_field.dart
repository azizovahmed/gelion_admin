import 'dart:typed_data';

import 'package:easy_localization/easy_localization.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../utils/image_file_reader.dart';
import '../utils/responsive.dart';
import 'food_image.dart';

class ImagePickerField extends StatefulWidget {
  const ImagePickerField({
    super.key,
    this.imageUrl,
    this.imagePath,
    this.previewUrl,
    required this.bytes,
    required this.onChanged,
    this.height,
    this.label = 'Image',
    this.isUploading = false,
    this.uploadProgress,
    this.fit = BoxFit.cover,
  });

  /// Legacy direct URL (categories, avatars).
  final String? imageUrl;

  /// Firebase Storage path (products), e.g. `foods/uuid.jpg`.
  final String? imagePath;

  /// Download URL after upload (also persisted as Firestore imageUrl).
  final String? previewUrl;
  final Uint8List? bytes;
  final void Function(Uint8List? bytes, String? filename) onChanged;
  final double? height;
  final String label;
  final bool isUploading;
  final double? uploadProgress;
  final BoxFit fit;

  @override
  State<ImagePickerField> createState() => _ImagePickerFieldState();
}

class _ImagePickerFieldState extends State<ImagePickerField> {
  String? _filename;
  bool _isReading = false;
  String? _readErrorKey;

  double _previewHeight(BuildContext context) {
    if (widget.height != null) return widget.height!;
    return Responsive.value(
      context,
      mobile: 180,
      tablet: 200,
      desktop: 220,
    );
  }

  String _messageForReadError(ImageReadException e) {
    switch (e.code) {
      case 'too_large':
        return 'image_picker.too_large'.tr();
      case 'unsupported':
        return 'image_picker.unsupported_format'.tr();
      case 'empty':
        return 'image_picker.empty_file'.tr();
      default:
        return 'image_picker.read_failed'.tr();
    }
  }

  Future<void> _pick() async {
    if (widget.isUploading || _isReading) return;

    setState(() {
      _isReading = true;
      _readErrorKey = null;
    });

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: kAllowedImageExtensions.toList(),
        withData: true,
        allowMultiple: false,
      );

      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      debugPrint('[ImagePicker] picked ${file.name} size=${file.size}');

      final picked = await processPickedPlatformFile(file);

      if (!mounted) return;
      setState(() => _filename = picked.filename);
      widget.onChanged(picked.bytes, picked.filename);
    } on ImageReadException catch (e) {
      debugPrint('[ImagePicker] read error: ${e.code} ${e.details}');
      if (!mounted) return;
      setState(() => _readErrorKey = e.code);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_messageForReadError(e)),
          backgroundColor: AppColors.danger,
          action: SnackBarAction(
            label: 'image_picker.retry'.tr(),
            textColor: Colors.white,
            onPressed: _pick,
          ),
        ),
      );
    } catch (e, st) {
      debugPrint('[ImagePicker] unexpected: $e');
      debugPrint('[ImagePicker] stack: $st');
      if (!mounted) return;
      setState(() => _readErrorKey = 'read_failed');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('image_picker.read_failed'.tr()),
          backgroundColor: AppColors.danger,
          action: SnackBarAction(
            label: 'image_picker.retry'.tr(),
            textColor: Colors.white,
            onPressed: _pick,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isReading = false);
    }
  }

  void _clear() {
    if (widget.isUploading || _isReading) return;
    setState(() {
      _filename = null;
      _readErrorKey = null;
    });
    widget.onChanged(null, null);
  }

  @override
  Widget build(BuildContext context) {
    final previewHeight = _previewHeight(context);
    final hasPicked = widget.bytes != null && widget.bytes!.isNotEmpty;
    final hasUrl = (widget.imageUrl ?? '').isNotEmpty;
    final hasPath = FoodImage.hasPath(widget.imagePath) ||
        (widget.previewUrl ?? '').trim().isNotEmpty;
    final hasImage = hasPicked || hasUrl || hasPath;
    final busy = widget.isUploading || _isReading;

    final labelText = widget.label == 'Image'
        ? 'products.image_label'.tr()
        : widget.label;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          labelText,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
            letterSpacing: .3,
          ),
        ),
        const SizedBox(height: 8),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: busy ? null : _pick,
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: previewHeight,
              width: double.infinity,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.primaryGlow,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _readErrorKey != null
                        ? AppColors.danger
                        : AppColors.divider,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _PreviewLayer(
                        bytes: widget.bytes,
                        imageUrl: widget.imageUrl,
                        imagePath: widget.imagePath,
                        previewUrl: widget.previewUrl,
                        fit: widget.fit,
                      ),
                      if (hasImage && !busy)
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _RoundIconBtn(
                                icon: Icons.edit_rounded,
                                onTap: _pick,
                              ),
                              const SizedBox(width: 6),
                              _RoundIconBtn(
                                icon: Icons.close_rounded,
                                onTap: _clear,
                              ),
                            ],
                          ),
                        ),
                      if (_isReading) const _ReadingOverlay(),
                      if (widget.isUploading)
                        _UploadingOverlay(progress: widget.uploadProgress),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (_filename != null) ...[
          const SizedBox(height: 6),
          Text(
            _filename!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textMuted,
            ),
          ),
        ],
        if (_readErrorKey != null && !busy) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  _readErrorKey == 'too_large'
                      ? 'image_picker.too_large'.tr()
                      : _readErrorKey == 'unsupported'
                          ? 'image_picker.unsupported_format'.tr()
                          : 'image_picker.read_failed'.tr(),
                  style: const TextStyle(
                    color: AppColors.danger,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                onPressed: _pick,
                child: Text('image_picker.retry'.tr()),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _ReadingOverlay extends StatelessWidget {
  const _ReadingOverlay();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black38,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 32,
              height: 32,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'image_picker.reading'.tr(),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewLayer extends StatelessWidget {
  const _PreviewLayer({
    required this.bytes,
    required this.imageUrl,
    required this.imagePath,
    required this.previewUrl,
    required this.fit,
  });

  final Uint8List? bytes;
  final String? imageUrl;
  final String? imagePath;
  final String? previewUrl;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    if (bytes != null && bytes!.isNotEmpty) {
      return Image.memory(
        bytes!,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, error, __) {
          debugPrint('[ImagePicker] preview decode error: $error');
          return const _PreviewError();
        },
      );
    }

    final tempUrl = previewUrl?.trim() ?? '';
    if (tempUrl.isNotEmpty) {
      return FoodImage(
        previewUrl: tempUrl,
        fit: fit,
      );
    }

    if (FoodImage.hasPath(imagePath)) {
      return FoodImage(
        imagePath: imagePath,
        imageUrl: imageUrl,
        fit: fit,
      );
    }

    final url = imageUrl?.trim() ?? '';
    if (url.isNotEmpty) {
      return FoodImage(
        imageUrl: url,
        fit: fit,
      );
    }

    return const _PlaceholderUpload();
  }
}

class _PreviewError extends StatelessWidget {
  const _PreviewError();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AppColors.primaryGlow,
      child: Center(
        child: Icon(
          Icons.broken_image_outlined,
          color: AppColors.textMuted,
          size: 40,
        ),
      ),
    );
  }
}

class _UploadingOverlay extends StatelessWidget {
  const _UploadingOverlay({this.progress});

  final double? progress;

  @override
  Widget build(BuildContext context) {
    final pct = progress;
    final hasPct = pct != null && pct > 0;
    return ColoredBox(
      color: Colors.black45,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 40,
                height: 40,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  value: hasPct ? pct.clamp(0.0, 1.0) : null,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                hasPct
                    ? 'image_picker.uploading_pct'.tr(
                        namedArgs: {'pct': '${(pct * 100).round()}'},
                      )
                    : 'image_picker.uploading'.tr(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
              if (hasPct) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: pct.clamp(0.0, 1.0),
                    minHeight: 5,
                    backgroundColor: Colors.white24,
                    color: Colors.white,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PlaceholderUpload extends StatelessWidget {
  const _PlaceholderUpload();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_upload_outlined,
              color: AppColors.primary,
              size: 36,
            ),
            const SizedBox(height: 8),
            Text(
              'image_picker.upload_title'.tr(),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'image_picker.upload_sub'.tr(),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
      ),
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
      elevation: 2,
      shadowColor: Colors.black26,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, size: 16, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}
