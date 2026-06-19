import 'dart:typed_data';

import 'package:flutter/foundation.dart';

const Set<String> kForbiddenProductImageKeys = {
  'bytes',
  'imageBytes',
  'imageData',
  'base64',
  'blob',
  'photo',
  'photoBytes',
  'thumbnail',
  'thumbnailBytes',
};

/// Legacy Firebase download URL → Storage path (`foods/uuid.jpg`).
String? storagePathFromDownloadUrl(String? url) {
  final raw = (url ?? '').trim();
  if (raw.isEmpty || !raw.startsWith('http')) return null;
  try {
    final uri = Uri.parse(raw);
    final segments = uri.pathSegments;
    final oIndex = segments.indexOf('o');
    if (oIndex >= 0 && oIndex + 1 < segments.length) {
      return Uri.decodeComponent(segments[oIndex + 1]);
    }
  } catch (_) {
    return null;
  }
  return null;
}

/// Only Storage paths like `foods/abc.jpg` are persisted — never download URLs.
String sanitizeProductImagePath(String? value) {
  final raw = (value ?? '').trim();
  if (raw.isEmpty) return '';

  if (raw.startsWith('http://') || raw.startsWith('https://')) {
    final fromUrl = storagePathFromDownloadUrl(raw);
    if (fromUrl != null && fromUrl.isNotEmpty) return fromUrl;
    return '';
  }

  if (raw.startsWith('data:image') ||
      raw.startsWith('/9j/') ||
      raw.contains('base64') ||
      raw.length > 512) {
    return '';
  }

  return raw.replaceFirst(RegExp(r'^/+'), '');
}

/// Reads legacy HTTPS URL for direct display (no Storage round-trip).
String readProductImageUrl(Map<String, dynamic> data) {
  for (final key in ['imageUrl', 'image']) {
    final v = readStringField(data[key]);
    if (v.startsWith('http://') || v.startsWith('https://')) return v;
  }
  return '';
}

/// Reads imagePath from Firestore doc (supports legacy URL/path in `image` fields).
String readProductImagePath(Map<String, dynamic> data) {
  final direct = sanitizeProductImagePath(readStringField(data['imagePath']));
  if (direct.isNotEmpty) return direct;

  for (final key in ['image', 'imageUrl']) {
    final v = readStringField(data[key]);
    if (v.isEmpty) continue;
    if (v.startsWith('http://') || v.startsWith('https://')) {
      final fromUrl = storagePathFromDownloadUrl(v);
      if (fromUrl != null && fromUrl.isNotEmpty) return fromUrl;
      continue;
    }
    final asPath = sanitizeProductImagePath(v);
    if (asPath.isNotEmpty) return asPath;
  }
  return '';
}

String readStringField(dynamic value) => value?.toString().trim() ?? '';

Map<String, dynamic> sanitizeProductFirestorePayload(Map<String, dynamic> data) {
  final out = <String, dynamic>{};

  for (final entry in data.entries) {
    if (kForbiddenProductImageKeys.contains(entry.key)) {
      debugPrint('[FirestoreProduct] removed forbidden key: ${entry.key}');
      continue;
    }
    if (entry.key == 'image' || entry.key == 'imageUrl') {
      continue;
    }
    final v = entry.value;
    if (v is Uint8List || v is List<int>) {
      debugPrint('[FirestoreProduct] removed binary key: ${entry.key}');
      continue;
    }
    out[entry.key] = v;
  }

  final path = sanitizeProductImagePath(
    data['imagePath']?.toString() ??
        data['image']?.toString() ??
        data['imageUrl']?.toString(),
  );
  out['imagePath'] = path;
  if (path.isNotEmpty) {
    out['image'] = path;
  } else {
    out['image'] = '';
  }

  final url = readStringField(data['imageUrl']);
  if (url.startsWith('http://') || url.startsWith('https://')) {
    out['imageUrl'] = url;
  } else {
    out['imageUrl'] = '';
  }

  assertPayloadSafeForFirestore(out);
  return out;
}

void assertPayloadSafeForFirestore(Map<String, dynamic> data) {
  for (final entry in data.entries) {
    if (kForbiddenProductImageKeys.contains(entry.key)) {
      throw StateError('Forbidden Firestore field: ${entry.key}');
    }
    if (entry.value is Uint8List || entry.value is List<int>) {
      throw StateError('Binary data must not be saved to Firestore: ${entry.key}');
    }
  }

  final path = data['imagePath'];
  if (path != null && path is! String) {
    throw StateError('imagePath must be String, got ${path.runtimeType}');
  }
  if (path is String &&
      (path.startsWith('http://') || path.startsWith('https://'))) {
    throw StateError('imagePath must be Storage path, not download URL');
  }
}

void logProductFirestorePayload(String operation, Map<String, dynamic> data) {}
