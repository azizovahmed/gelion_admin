import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/services/banner_local_images.dart';
import '../theme/app_colors.dart';

class BannerCardImage extends ConsumerStatefulWidget {
  const BannerCardImage({
    super.key,
    required this.bannerId,
    this.imageUrl,
    this.imagePath,
    this.width,
    this.height,
    this.borderRadius,
    this.fit = BoxFit.cover,
  });

  final String bannerId;
  final String? imageUrl;
  final String? imagePath;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final BoxFit fit;

  @override
  ConsumerState<BannerCardImage> createState() => _BannerCardImageState();
}

class _BannerCardImageState extends ConsumerState<BannerCardImage> {
  String? _resolvedUrl;
  bool _isResolving = false;

  @override
  void initState() {
    super.initState();
    _resolveIfNeeded();
  }

  @override
  void didUpdateWidget(BannerCardImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl ||
        oldWidget.imagePath != widget.imagePath) {
      _resolveIfNeeded();
    }
  }

  Future<void> _resolveIfNeeded() async {
    final url = (widget.imageUrl ?? '').trim();
    final path = (widget.imagePath ?? '').trim();

    debugPrint('[Banner] imageUrl=$url');
    debugPrint('[Banner] imagePath=$path');

    // 1. If already a full URL, just use it
    if (url.startsWith('http')) {
      if (mounted) setState(() => _resolvedUrl = url);
      return;
    }

    // 2. Determine the best storage path to resolve
    String bestPath = '';
    if (path.isNotEmpty) {
      bestPath = path;
    } else if (url.isNotEmpty && !url.startsWith('http')) {
      // Fallback: the imageUrl field might contain a storage path
      bestPath = url;
    }

    if (bestPath.isNotEmpty && !_isResolving) {
      setState(() => _isResolving = true);
      try {
        debugPrint('[Banner] Resolving storage path: $bestPath');
        final downloadUrl =
            await FirebaseStorage.instance.ref(bestPath).getDownloadURL();
        debugPrint('[Banner] Resolved URL: $downloadUrl');

        if (mounted) {
          setState(() {
            _resolvedUrl = downloadUrl;
            _isResolving = false;
          });
        }

        // Auto-save to Firestore to avoid future round-trips
        await FirebaseFirestore.instance
            .collection('banners')
            .doc(widget.bannerId)
            .update({'imageUrl': downloadUrl});
      } catch (e) {
        debugPrint('[Banner] Failed to resolve storage path: $e');
        if (mounted) setState(() => _isResolving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget child;

    final url = (_resolvedUrl ?? widget.imageUrl ?? '').trim();

    if (url.startsWith('http')) {
      child = Image.network(
        url,
        width: widget.width,
        height: widget.height,
        fit: widget.fit,
        // CRITICAL for Web CORS issues with Firebase Storage
        webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
        errorBuilder: (context, error, stackTrace) {
          debugPrint('[Banner] Failed to load network image: $error');
          return _placeholder();
        },
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return _loadingOverlay();
        },
      );
    } else if (_isResolving) {
      child = _loadingOverlay();
    } else {
      final bytes = ref.watch(bannerLocalImageProvider(widget.bannerId));
      if (bytes != null && bytes.isNotEmpty) {
        child = Image.memory(
          bytes,
          width: widget.width,
          height: widget.height,
          fit: widget.fit,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) => _placeholder(),
        );
      } else {
        child = _placeholder();
      }
    }

    if (widget.borderRadius != null) {
      child = ClipRRect(borderRadius: widget.borderRadius!, child: child);
    }
    return child;
  }

  Widget _placeholder() {
    return Container(
      width: widget.width,
      height: widget.height,
      color: AppColors.primaryGlow,
      alignment: Alignment.center,
      child: const Icon(
        Icons.image_rounded,
        color: AppColors.primaryDark,
        size: 28,
      ),
    );
  }

  Widget _loadingOverlay() {
    return Container(
      width: widget.width,
      height: widget.height,
      color: AppColors.primaryGlow,
      child: const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }
}
