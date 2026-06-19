import 'dart:typed_data';

import 'package:easy_localization/easy_localization.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../utils/image_file_reader.dart';

/// Banner upload area — Web-safe pick + [Image.memory] preview (height 220).
class BannerImagePicker extends StatefulWidget {
  const BannerImagePicker({
    super.key,
    required this.bytes,
    required this.onChanged,
    this.initialUrl,
    this.height = 220,
  });

  final Uint8List? bytes;
  final ValueChanged<Uint8List?> onChanged;
  final String? initialUrl;
  final double height;

  @override
  State<BannerImagePicker> createState() => _BannerImagePickerState();
}

class _BannerImagePickerState extends State<BannerImagePicker> {
  String? _filename;
  String? _errorKey;

  Future<void> _pick() async {
    setState(() => _errorKey = null);

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: kAllowedImageExtensions.toList(),
      withData: true,
      allowMultiple: false,
    );

    if (result == null || result.files.isEmpty) return;

    final file = result.files.first;
    debugPrint('[BannerImage] pick name=${file.name} size=${file.size}');

    try {
      final picked = await processPickedPlatformFile(file);
      debugPrint('[BannerImage] bytes=${picked.bytes.length}');

      if (!mounted) return;
      setState(() => _filename = picked.filename);
      widget.onChanged(picked.bytes);
    } on ImageReadException catch (e) {
      debugPrint('[BannerImage] read error: ${e.code} ${e.details}');
      if (!mounted) return;
      setState(() => _errorKey = e.code);
      _showError(_messageFor(e));
    } catch (e, st) {
      debugPrint('[BannerImage] unexpected: $e\n$st');
      if (!mounted) return;
      setState(() => _errorKey = 'read_failed');
      _showError('image_picker.read_failed'.tr());
    }
  }

  String _messageFor(ImageReadException e) {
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

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: AppColors.danger,
        action: SnackBarAction(
          label: 'image_picker.retry'.tr(),
          textColor: Colors.white,
          onPressed: _pick,
        ),
      ),
    );
  }

  void _clear() {
    setState(() {
      _filename = null;
      _errorKey = null;
    });
    widget.onChanged(null);
  }

  @override
  Widget build(BuildContext context) {
    final hasBytes = widget.bytes != null && widget.bytes!.isNotEmpty;
    final hasUrl = widget.initialUrl != null && widget.initialUrl!.isNotEmpty;
    final hasImage = hasBytes || hasUrl;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _pick,
            borderRadius: BorderRadius.circular(16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                height: widget.height,
                width: double.infinity,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.primaryGlow,
                    border: Border.all(
                      color: _errorKey != null
                          ? AppColors.danger
                          : AppColors.divider,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (hasBytes)
                        Image.memory(
                          widget.bytes!,
                          width: double.infinity,
                          height: widget.height,
                          fit: BoxFit.cover,
                          gaplessPlayback: true,
                          errorBuilder: (_, e, __) {
                            debugPrint('[BannerImage] preview error: $e');
                            return _placeholder();
                          },
                        )
                      else if (hasUrl)
                        Image.network(
                          widget.initialUrl!,
                          width: double.infinity,
                          height: widget.height,
                          fit: BoxFit.cover,
                          // Use HTML element strategy on Web to bypass CORS for simple display
                          webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
                          errorBuilder: (_, e, __) {
                            debugPrint('[BannerImage] preview network error: $e');
                            return _placeholder();
                          },
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          },
                        )
                      else
                        _placeholder(),
                      if (hasImage)
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _iconBtn(Icons.edit_rounded, _pick),
                              const SizedBox(width: 6),
                              _iconBtn(Icons.close_rounded, _clear),
                            ],
                          ),
                        ),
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
      ],
    );
  }

  Widget _placeholder() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_upload_outlined,
              color: AppColors.primary, size: 36),
          const SizedBox(height: 8),
          Text(
            'image_picker.upload_title'.tr(),
            style: const TextStyle(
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
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.white,
      elevation: 2,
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
