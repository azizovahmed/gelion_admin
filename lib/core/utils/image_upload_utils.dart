import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

import 'image_file_reader.dart';

/// Decodes, optionally resizes, and re-encodes for upload (JPG/PNG/WebP input).
Future<Uint8List> prepareImageForUpload(
  Uint8List bytes, {
  String? mimeType,
}) async {
  if (bytes.isEmpty) {
    throw ArgumentError('Cannot prepare empty image bytes');
  }

  debugPrint(
    '[ImageUpload] prepare input=${bytes.length} bytes mime=${mimeType ?? 'unknown'}',
  );

  // Small files — skip re-encode unless over ~900KB.
  if (bytes.length <= 900 * 1024) {
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      await codec.getNextFrame();
      debugPrint('[ImageUpload] decode OK, keeping original size');
      return bytes;
    } catch (e) {
      debugPrint('[ImageUpload] decode check failed: $e');
      if (bytes.length <= kMaxImageBytes) return bytes;
      rethrow;
    }
  }

  try {
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: 1600);
    final frame = await codec.getNextFrame();
    final image = frame.image;
    final format = mimeType == 'image/png'
        ? ui.ImageByteFormat.png
        : ui.ImageByteFormat.png;
    final data = await image.toByteData(format: format);
    image.dispose();

    final out = data?.buffer.asUint8List();
    if (out != null && out.isNotEmpty) {
      debugPrint('[ImageUpload] compressed ${bytes.length} → ${out.length}');
      return out;
    }
  } catch (e, st) {
    debugPrint('[ImageUpload] compress failed: $e');
    debugPrint('[ImageUpload] stack: $st');
  }

  if (bytes.length <= kMaxImageBytes) {
    debugPrint('[ImageUpload] fallback to original bytes');
    return bytes;
  }
  throw StateError('Image too large and could not be compressed');
}

/// Called right after pick — ensures preview works and size is reasonable.
Future<Uint8List> normalizePickedImageBytes(
  Uint8List raw, {
  String? mimeType,
}) async {
  try {
    return await prepareImageForUpload(raw, mimeType: mimeType);
  } catch (e) {
    debugPrint('[ImageUpload] normalize failed, using raw: $e');
    if (raw.isNotEmpty && raw.length <= kMaxImageBytes) return raw;
    rethrow;
  }
}
