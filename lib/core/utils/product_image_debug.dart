import 'package:flutter/foundation.dart';

/// Structured console logs for product image pipeline diagnosis.
class ProductImageDebug {
  static void uploadResult({
    required String path,
    required bool success,
    String? downloadUrl,
    Object? error,
  }) {
    debugPrint('[ProductImage] upload result success=$success path="$path"');
    if (downloadUrl != null && downloadUrl.isNotEmpty) {
      debugPrint('[ProductImage] upload downloadURL length=${downloadUrl.length}');
    }
    if (error != null) {
      debugPrint('[ProductImage] upload error: $error');
    }
  }

  static void firestoreSave({
    required String productId,
    required String imagePath,
    required String imageUrl,
  }) {
    debugPrint('[ProductImage] firestore save id=$productId imagePath="$imagePath"');
    debugPrint(
      '[ProductImage] firestore imageUrl=${imageUrl.isEmpty ? "EMPTY" : "SET (${imageUrl.length} chars)"}',
    );
  }

  static void productCard({
    required String productId,
    required String name,
    required String imagePath,
    required String imageUrl,
    required String displayPath,
    required String displayUrl,
  }) {
    debugPrint('[ProductImage] card id=$productId name="$name"');
    debugPrint('[ProductImage]   imagePath="$imagePath"');
    debugPrint('[ProductImage]   imageUrl=${imageUrl.isEmpty ? "EMPTY" : "SET"}');
    debugPrint('[ProductImage]   displayPath="$displayPath"');
    debugPrint('[ProductImage]   displayUrl=${displayUrl.isEmpty ? "EMPTY" : "SET"}');
  }

  static void resolveStart({
    required String productId,
    required String imagePath,
    required String imageUrl,
    String image = '',
  }) {
    debugPrint('[ProductImage] productId=$productId');
    debugPrint('[ProductImage] imagePath=$imagePath');
    debugPrint('[ProductImage] imageUrl=${imageUrl.isEmpty ? "(empty)" : imageUrl}');
    if (image.isNotEmpty) {
      debugPrint('[ProductImage] image=$image');
    }
  }

  static void resolveStorageUrl({
    required String productId,
    required String imagePath,
    required String url,
  }) {
    debugPrint('[ProductImage] productId=$productId');
    debugPrint('[ProductImage] imagePath=$imagePath');
    debugPrint('[ProductImage] resolved via Storage download URL');
    debugPrint('[ProductImage] render status=success');
  }

  static void resolveSuccess({
    required String productId,
    required String source,
    required String url,
  }) {
    debugPrint('[ProductImage] productId=$productId');
    debugPrint('[ProductImage] resolved via $source');
    debugPrint('[ProductImage] render status=success');
  }

  static void resolveFailed({
    required String productId,
    required String imagePath,
    Object? error,
  }) {
    debugPrint('[ProductImage] productId=$productId');
    debugPrint('[ProductImage] imagePath=$imagePath');
    debugPrint('[ProductImage] render status=placeholder');
    if (error != null) {
      debugPrint('[ProductImage] error=$error');
    }
  }

  static void renderError({
    required String productId,
    required String url,
    Object? error,
    required int attempt,
  }) {
    debugPrint('[ProductImage] productId=$productId');
    debugPrint('[ProductImage] render status=error attempt=$attempt');
    debugPrint('[ProductImage] url=${url.length > 80 ? "${url.substring(0, 80)}..." : url}');
    if (error != null) debugPrint('[ProductImage] error=$error');
  }

  static void storageResolve({
    required String path,
    required bool fileExists,
    String? downloadUrl,
    int? bytesLength,
    Object? error,
    required String renderResult,
  }) {
    debugPrint('[ProductImage] resolve path="$path"');
    debugPrint('[ProductImage]   storage file exists: $fileExists');
    if (downloadUrl != null) {
      debugPrint(
        '[ProductImage]   downloadURL result: ${downloadUrl.isEmpty ? "EMPTY" : "OK (${downloadUrl.length} chars)"}',
      );
    }
    if (bytesLength != null) {
      debugPrint('[ProductImage]   getData bytes: $bytesLength');
    }
    if (error != null) {
      debugPrint('[ProductImage]   error: $error');
    }
    debugPrint('[ProductImage]   render result: $renderResult');
  }
}
