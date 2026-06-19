import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

/// Max picked image size (10 MB).
const int kMaxImageBytes = 10 * 1024 * 1024;

const Set<String> kAllowedImageExtensions = {
  'jpg',
  'jpeg',
  'png',
  'webp',
};

class ImageReadException implements Exception {
  ImageReadException(this.code, {this.details});

  /// `empty` | `too_large` | `unsupported` | `read_failed`
  final String code;
  final String? details;

  @override
  String toString() => 'ImageReadException($code, $details)';
}

class PickedImageData {
  const PickedImageData({
    required this.bytes,
    required this.filename,
    required this.mimeType,
    required this.originalSize,
  });

  final Uint8List bytes;
  final String filename;
  final String mimeType;
  final int originalSize;
}

String? extensionFromFilename(String name) {
  final dot = name.lastIndexOf('.');
  if (dot < 0 || dot == name.length - 1) return null;
  return name.substring(dot + 1).toLowerCase();
}

String mimeFromExtension(String? ext) {
  switch (ext) {
    case 'jpg':
    case 'jpeg':
      return 'image/jpeg';
    case 'png':
      return 'image/png';
    case 'webp':
      return 'image/webp';
    default:
      return 'application/octet-stream';
  }
}

String? detectMimeFromBytes(Uint8List bytes) {
  if (bytes.length >= 3 &&
      bytes[0] == 0xFF &&
      bytes[1] == 0xD8 &&
      bytes[2] == 0xFF) {
    return 'image/jpeg';
  }
  if (bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47) {
    return 'image/png';
  }
  if (bytes.length >= 12 &&
      bytes[0] == 0x52 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46 &&
      bytes[3] == 0x46 &&
      bytes[8] == 0x57 &&
      bytes[9] == 0x45 &&
      bytes[10] == 0x42 &&
      bytes[11] == 0x50) {
    return 'image/webp';
  }
  return null;
}

/// Validates extension before reading bytes.
void validateImageFilename(String filename) {
  final ext = extensionFromFilename(filename);
  if (ext == null || !kAllowedImageExtensions.contains(ext)) {
    throw ImageReadException('unsupported', details: ext ?? 'no extension');
  }
}

void validateImageSize(int size) {
  if (size <= 0) {
    throw ImageReadException('empty');
  }
  if (size > kMaxImageBytes) {
    throw ImageReadException('too_large', details: '$size');
  }
}

/// Reads [PlatformFile] into memory — Web-safe (`withData: true` + stream fallback).
Future<Uint8List> readPlatformFileBytes(PlatformFile file) async {
  final reportedSize = file.size ?? file.bytes?.length ?? 0;
  debugPrint(
    '[ImageRead] start name=${file.name} size=$reportedSize '
    'hasBytes=${file.bytes != null} hasStream=${file.readStream != null} kIsWeb=$kIsWeb',
  );

  if (file.bytes != null && file.bytes!.isNotEmpty) {
    validateImageSize(file.bytes!.length);
    debugPrint('[ImageRead] from file.bytes len=${file.bytes!.length}');
    return file.bytes!;
  }

  final stream = file.readStream;
  if (stream != null) {
    final builder = BytesBuilder(copy: false);
    var total = 0;
    await for (final chunk in stream) {
      total += chunk.length;
      if (total > kMaxImageBytes) {
        throw ImageReadException('too_large', details: '$total');
      }
      builder.add(chunk);
    }
    final data = builder.takeBytes();
    if (data.isEmpty) {
      throw ImageReadException('empty');
    }
    debugPrint('[ImageRead] from stream len=${data.length}');
    return data;
  }

  throw ImageReadException('read_failed', details: 'bytes and stream unavailable');
}

Future<PickedImageData> processPickedPlatformFile(PlatformFile file) async {
  validateImageFilename(file.name);
  final sizeHint = file.size ?? 0;
  if (sizeHint > kMaxImageBytes) {
    throw ImageReadException('too_large', details: '$sizeHint');
  }

  final raw = await readPlatformFileBytes(file);
  validateImageSize(raw.length);

  final ext = extensionFromFilename(file.name)!;
  var mime = mimeFromExtension(ext);
  final sniffed = detectMimeFromBytes(raw);
  if (sniffed != null) {
    mime = sniffed;
    debugPrint('[ImageRead] sniffed mimeType=$mime');
  } else {
    debugPrint('[ImageRead] mimeType from extension=$mime');
  }

  return PickedImageData(
    bytes: raw,
    filename: file.name,
    mimeType: mime,
    originalSize: raw.length,
  );
}
