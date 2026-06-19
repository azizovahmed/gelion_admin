import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/services/storage_service.dart';
import '../theme/app_colors.dart';
import '../utils/product_image_debug.dart';
import '../utils/product_image_resolver.dart';

/// Shows product image: imageUrl → image → imagePath (Storage getDownloadURL).
class FoodImage extends ConsumerWidget {
  const FoodImage({
    super.key,
    this.productId,
    this.imagePath,
    this.imageUrl,
    this.image,
    this.previewUrl,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.iconSize = 50,
  });

  final String? productId;
  final String? imagePath;
  final String? imageUrl;
  final String? image;
  final String? previewUrl;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final double iconSize;

  static bool hasPath(String? path) => path != null && path.trim().isNotEmpty;

  static bool hasUrl(String? url) {
    final v = url?.trim() ?? '';
    return v.startsWith('http://') || v.startsWith('https://');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preview = previewUrl?.trim() ?? '';
    if (hasUrl(preview)) {
      return _wrap(
        _ResolvedNetworkImage(
          productId: productId,
          url: preview,
          fit: fit,
          iconSize: iconSize,
        ),
      );
    }

    final fields = ProductImageFields(
      productId: productId,
      imageUrl: imageUrl,
      image: image,
      imagePath: imagePath,
    );

    return _wrap(
      _ProductImageResolver(
        fields: fields,
        fit: fit,
        iconSize: iconSize,
      ),
    );
  }

  Widget _wrap(Widget child) {
    if (borderRadius != null) {
      child = ClipRRect(borderRadius: borderRadius!, child: child);
    }
    return SizedBox.expand(child: child);
  }

  static Widget foodPlaceholder(double iconSize) {
    return ColoredBox(
      color: AppColors.primaryGlow,
      child: Center(
        child: Icon(
          Icons.fastfood_rounded,
          size: iconSize,
          color: AppColors.primaryDark,
        ),
      ),
    );
  }

  static Widget loadingLayer() {
    return ColoredBox(
      color: AppColors.primaryGlow,
      child: const Center(
        child: SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }
}

class _ProductImageResolver extends ConsumerWidget {
  const _ProductImageResolver({
    required this.fields,
    required this.fit,
    required this.iconSize,
  });

  final ProductImageFields fields;
  final BoxFit fit;
  final double iconSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cacheKey =
        '${fields.productId ?? ''}::${fields.imageUrl ?? ''}::${fields.image ?? ''}::${fields.imagePath ?? ''}';
    final resolved = ref.watch(_productImageUrlProvider(cacheKey));

    return resolved.when(
      loading: () => FoodImage.loadingLayer(),
      error: (e, _) {
        ProductImageDebug.resolveFailed(
          productId: fields.productId ?? '',
          imagePath: fields.imagePath ?? '',
          error: e,
        );
        return FoodImage.foodPlaceholder(iconSize);
      },
      data: (result) {
        if (result == null || !result.hasUrl) {
          return FoodImage.foodPlaceholder(iconSize);
        }
        return _ResolvedNetworkImage(
          productId: fields.productId,
          url: result.url!,
          fit: fit,
          iconSize: iconSize,
        );
      },
    );
  }
}

final _productImageUrlProvider =
    FutureProvider.autoDispose.family<ProductImageResolveResult?, String>(
  (ref, cacheKey) async {
    // Keep provider alive briefly to avoid re-resolve flicker on rebuild.
    ref.keepAlive();
    final parts = cacheKey.split('::');
    if (parts.length < 4) return null;

    final fields = ProductImageFields(
      productId: parts[0].isEmpty ? null : parts[0],
      imageUrl: parts[1].isEmpty ? null : parts[1],
      image: parts[2].isEmpty ? null : parts[2],
      imagePath: parts[3].isEmpty ? null : parts[3],
    );

    return resolveProductImageUrl(
      ref.read(storageServiceProvider),
      fields,
    );
  },
);

/// Renders final HTTPS URL via Image.network (web) or CachedNetworkImage (native).
class _ResolvedNetworkImage extends StatefulWidget {
  const _ResolvedNetworkImage({
    this.productId,
    required this.url,
    required this.fit,
    required this.iconSize,
  });

  final String? productId;
  final String url;
  final BoxFit fit;
  final double iconSize;

  static const _maxAttempts = 2;

  @override
  State<_ResolvedNetworkImage> createState() => _ResolvedNetworkImageState();
}

class _ResolvedNetworkImageState extends State<_ResolvedNetworkImage> {
  int _attempt = 0;
  Key _imageKey = UniqueKey();

  void _onError(Object error) {
    ProductImageDebug.renderError(
      productId: widget.productId ?? '',
      url: widget.url,
      error: error,
      attempt: _attempt + 1,
    );
    if (_attempt + 1 >= _ResolvedNetworkImage._maxAttempts) return;
    setState(() {
      _attempt++;
      _imageKey = UniqueKey();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_attempt >= _ResolvedNetworkImage._maxAttempts) {
      return FoodImage.foodPlaceholder(widget.iconSize);
    }

    final url = widget.url.trim();

    if (kIsWeb) {
      return Image.network(
        url,
        key: _imageKey,
        fit: widget.fit,
        width: double.infinity,
        height: double.infinity,
        webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return FoodImage.loadingLayer();
        },
        errorBuilder: (context, error, stackTrace) {
          _onError(error);
          if (_attempt >= _ResolvedNetworkImage._maxAttempts) {
            return FoodImage.foodPlaceholder(widget.iconSize);
          }
          return FoodImage.loadingLayer();
        },
      );
    }

    return CachedNetworkImage(
      key: _imageKey,
      imageUrl: url,
      fit: widget.fit,
      width: double.infinity,
      height: double.infinity,
      fadeInDuration: const Duration(milliseconds: 200),
      httpHeaders: const {'Accept': 'image/*'},
      progressIndicatorBuilder: (_, __, progress) => ColoredBox(
        color: AppColors.primaryGlow,
        child: Center(
          child: CircularProgressIndicator(
            value: progress.progress,
            strokeWidth: 2.5,
            color: AppColors.primary,
          ),
        ),
      ),
      errorWidget: (_, __, error) {
        _onError(error);
        return FoodImage.foodPlaceholder(widget.iconSize);
      },
    );
  }
}
