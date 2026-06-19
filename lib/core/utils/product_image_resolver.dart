import '../../data/services/storage_service.dart';
import 'firestore_product_payload.dart';
import 'product_image_debug.dart';

/// Firestore image fields for resolution (imageUrl → image → imagePath).
class ProductImageFields {
  const ProductImageFields({
    this.productId,
    this.imageUrl,
    this.image,
    this.imagePath,
  });

  final String? productId;
  final String? imageUrl;
  final String? image;
  final String? imagePath;

  factory ProductImageFields.fromProduct({
    required String productId,
    required String imageUrl,
    required String image,
    required String imagePath,
  }) {
    return ProductImageFields(
      productId: productId,
      imageUrl: imageUrl,
      image: image,
      imagePath: imagePath,
    );
  }
}

class ProductImageResolveResult {
  const ProductImageResolveResult({
    this.url,
    this.source = 'none',
    this.error,
  });

  final String? url;
  final String source;
  final String? error;

  bool get hasUrl {
    final v = url?.trim() ?? '';
    return v.startsWith('http://') || v.startsWith('https://');
  }
}

bool isHttpsImageUrl(String? value) {
  final v = value?.trim() ?? '';
  return v.startsWith('http://') || v.startsWith('https://');
}

bool isStorageRelativePath(String? value) {
  final v = value?.trim() ?? '';
  return v.isNotEmpty &&
      !v.startsWith('http') &&
      !v.startsWith('data:') &&
      (v.startsWith('foods/') ||
          v.startsWith('products/') ||
          v.startsWith('categories/') ||
          v.startsWith('banners/'));
}

/// Resolves a renderable HTTPS URL: imageUrl → image (https) → imagePath → image (path).
Future<ProductImageResolveResult> resolveProductImageUrl(
  StorageService storage,
  ProductImageFields fields,
) async {
  final productId = fields.productId?.trim() ?? '';
  final imageUrl = fields.imageUrl?.trim() ?? '';
  final image = fields.image?.trim() ?? '';
  final imagePath = fields.imagePath?.trim() ?? '';

  ProductImageDebug.resolveStart(
    productId: productId,
    imagePath: imagePath,
    imageUrl: imageUrl,
    image: image,
  );

  if (isHttpsImageUrl(imageUrl)) {
    ProductImageDebug.resolveSuccess(
      productId: productId,
      source: 'imageUrl',
      url: imageUrl,
    );
    return ProductImageResolveResult(url: imageUrl, source: 'imageUrl');
  }

  if (isHttpsImageUrl(image)) {
    ProductImageDebug.resolveSuccess(
      productId: productId,
      source: 'image',
      url: image,
    );
    return ProductImageResolveResult(url: image, source: 'image');
  }

  final pathCandidates = <String>{
  if (imagePath.isNotEmpty) sanitizeProductImagePath(imagePath),
  if (image.isNotEmpty && !isHttpsImageUrl(image)) sanitizeProductImagePath(image),
  };

  for (final path in pathCandidates) {
    if (path.isEmpty || !isStorageRelativePath(path)) continue;

    try {
      final url = await storage.getDownloadUrl(path);
      if (url != null && isHttpsImageUrl(url)) {
        ProductImageDebug.resolveStorageUrl(
          productId: productId,
          imagePath: path,
          url: url,
        );
        return ProductImageResolveResult(
          url: url,
          source: 'imagePath',
        );
      }
    } catch (e) {
      ProductImageDebug.resolveFailed(
        productId: productId,
        imagePath: path,
        error: e,
      );
    }
  }

  ProductImageDebug.resolveFailed(
    productId: productId,
    imagePath: imagePath,
    error: 'all sources exhausted',
  );
  return const ProductImageResolveResult(
    source: 'none',
    error: 'No image URL resolved',
  );
}
