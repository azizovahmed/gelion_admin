import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/utils/product_image_debug.dart';
import 'auth_service.dart';

final storageProvider = Provider<FirebaseStorage>((_) => FirebaseStorage.instance);

final storageServiceProvider = Provider<StorageService>(
  (ref) => StorageService(
    ref.watch(storageProvider),
    ref.watch(firebaseAuthProvider),
  ),
);

/// Resolved image for display (bytes preferred, URL fallback).
final storageImageProvider = FutureProvider.autoDispose.family<StorageImageData?, String>(
  (ref, path) async {
    ref.watch(authStateProvider);
    return ref.read(storageServiceProvider).resolveImage(path);
  },
);

class StorageImageData {
  const StorageImageData({this.bytes, this.url});

  final Uint8List? bytes;
  final String? url;

  bool get hasBytes => bytes != null && bytes!.isNotEmpty;
  bool get hasUrl {
    final v = url?.trim() ?? '';
    return v.startsWith('http://') || v.startsWith('https://');
  }
}

class StorageUploadResult {
  const StorageUploadResult({
    required this.path,
    required this.downloadUrl,
  });

  final String path;
  final String downloadUrl;
}

class StorageResolveReport {
  const StorageResolveReport({
    required this.path,
    required this.fileExists,
    this.downloadUrl,
    this.bytesLength,
    this.error,
    required this.renderResult,
    this.data,
  });

  final String path;
  final bool fileExists;
  final String? downloadUrl;
  final int? bytesLength;
  final Object? error;
  final String renderResult;
  final StorageImageData? data;
}

class StorageService {
  StorageService(this._storage, this._auth);

  final FirebaseStorage _storage;
  final FirebaseAuth _auth;
  final _uuid = const Uuid();
  final _urlCache = <String, String>{};
  final _bytesCache = <String, Uint8List>{};

  Future<StorageUploadResult> uploadBytes({
    required Uint8List bytes,
    required String folder,
    required String filename,
    String? contentType,
    void Function(double progress)? onProgress,
  }) async {
    if (bytes.isEmpty) {
      throw StateError('Image bytes are empty');
    }

    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseException(
        plugin: 'firebase_storage',
        code: 'unauthenticated',
        message: 'Sign in required to upload images',
      );
    }

    await user.getIdToken(true);

    final ext = filename.contains('.') ? filename.split('.').last.toLowerCase() : 'jpg';
    final path = '$folder/${_uuid.v4()}.$ext';
    final ref = _storage.ref().child(path);

    final uploadTask = ref.putData(
      bytes,
      SettableMetadata(contentType: contentType ?? _contentTypeForExt(ext)),
    );

    final progressSub = onProgress != null
        ? uploadTask.snapshotEvents.listen((snapshot) {
            final total = snapshot.totalBytes;
            if (total > 0) {
              onProgress(snapshot.bytesTransferred / total);
            }
          })
        : null;

    try {
      final snapshot = await uploadTask;
      final url = await snapshot.ref.getDownloadURL();
      if (url.trim().isEmpty) {
        throw StateError('Download URL is empty after upload');
      }
      _cachePath(path, url: url, bytes: bytes);
      ProductImageDebug.uploadResult(path: path, success: true, downloadUrl: url);
      return StorageUploadResult(path: path, downloadUrl: url);
    } catch (e) {
      ProductImageDebug.uploadResult(path: path, success: false, error: e);
      rethrow;
    } finally {
      await progressSub?.cancel();
    }
  }

  Future<bool> fileExists(String path) async {
    final normalized = _normalizePath(path);
    if (normalized.isEmpty) return false;
    try {
      await _storage.ref().child(normalized).getMetadata();
      return true;
    } on FirebaseException catch (e) {
      if (e.code == 'object-not-found') return false;
      debugPrint('[Storage] fileExists error path=$normalized code=${e.code} msg=${e.message}');
      return false;
    }
  }

  Future<String?> getDownloadUrl(String path) async {
    final normalized = _normalizePath(path);
    if (normalized.isEmpty) return null;

    final cached = _urlCache[normalized];
    if (cached != null && cached.isNotEmpty) return cached;

    try {
      final url = await _storage.ref().child(normalized).getDownloadURL();
      _urlCache[normalized] = url;
      return url;
    } on FirebaseException catch (e) {
      debugPrint('[Storage] getDownloadURL FAIL path=$normalized code=${e.code} msg=${e.message}');
      if (e.code == 'object-not-found') {
        _urlCache.remove(normalized);
        return null;
      }
      return null;
    }
  }

  void cacheDownloadUrl(String path, String url) {
    final normalized = _normalizePath(path);
    if (normalized.isNotEmpty && url.isNotEmpty) {
      _urlCache[normalized] = url;
    }
  }

  void cacheImageBytes(String path, Uint8List bytes) {
    final normalized = _normalizePath(path);
    if (normalized.isNotEmpty && bytes.isNotEmpty) {
      _bytesCache[normalized] = bytes;
    }
  }

  Future<Uint8List?> getImageBytes(String path, {int maxBytes = 10 * 1024 * 1024}) async {
    final normalized = _normalizePath(path);
    if (normalized.isEmpty) return null;
    try {
      final data = await _storage.ref().child(normalized).getData(maxBytes);
      if (data == null || data.isEmpty) return null;
      _bytesCache[normalized] = data;
      return data;
    } on FirebaseException catch (e) {
      debugPrint('[Storage] getData FAIL path=$normalized code=${e.code} msg=${e.message}');
      return null;
    }
  }

  Future<Uint8List?> getBytesFromStorageUrl(String url, {int maxBytes = 10 * 1024 * 1024}) async {
    final trimmed = url.trim();
    if (!_isFirebaseStorageUrl(trimmed)) return null;
    try {
      final data = await _storage.refFromURL(trimmed).getData(maxBytes);
      if (data == null || data.isEmpty) return null;
      return data;
    } on FirebaseException catch (e) {
      debugPrint('[Storage] getDataFromURL FAIL code=${e.code} msg=${e.message}');
      return null;
    }
  }

  Future<StorageImageData?> resolveImage(String path) async {
    final report = await resolveImageReport(path);
    return report.data;
  }

  Future<StorageResolveReport> resolveImageReport(String path) async {
    final normalized = _normalizePath(path);
    if (normalized.isEmpty) {
      ProductImageDebug.storageResolve(
        path: '',
        fileExists: false,
        renderResult: 'PLACEHOLDER (empty path)',
      );
      return const StorageResolveReport(
        path: '',
        fileExists: false,
        renderResult: 'PLACEHOLDER (empty path)',
      );
    }

    final cachedBytes = _bytesCache[normalized];
    final cachedUrl = _urlCache[normalized];
    if (cachedBytes != null && cachedBytes.isNotEmpty) {
      final data = StorageImageData(bytes: cachedBytes, url: cachedUrl);
      ProductImageDebug.storageResolve(
        path: normalized,
        fileExists: true,
        downloadUrl: cachedUrl,
        bytesLength: cachedBytes.length,
        renderResult: 'IMAGE_MEMORY (cache)',
      );
      return StorageResolveReport(
        path: normalized,
        fileExists: true,
        downloadUrl: cachedUrl,
        bytesLength: cachedBytes.length,
        renderResult: 'IMAGE_MEMORY (cache)',
        data: data,
      );
    }

    final exists = await fileExists(normalized);
    Object? error;
    Uint8List? bytes;
    String? url = cachedUrl;

    try {
      bytes = await getImageBytes(normalized);
    } catch (e) {
      error = e;
    }

    if (url == null || url.isEmpty) {
      try {
        url = await getDownloadUrl(normalized);
      } catch (e) {
        error ??= e;
      }
    }

    if ((bytes == null || bytes.isEmpty) && url != null && url.isNotEmpty) {
      try {
        bytes = await getBytesFromStorageUrl(url);
      } catch (e) {
        error ??= e;
      }
    }

    final String renderResult;
    final StorageImageData? data;

    if (bytes != null && bytes.isNotEmpty) {
      renderResult = 'IMAGE_MEMORY';
      data = StorageImageData(bytes: bytes, url: url);
    } else if (url != null && url.isNotEmpty) {
      renderResult = kIsWeb ? 'NETWORK_URL (web)' : 'NETWORK_URL (native)';
      data = StorageImageData(url: url);
    } else {
      renderResult = exists
          ? 'PLACEHOLDER (file exists but bytes/URL unavailable)'
          : 'PLACEHOLDER (file not found)';
      data = null;
    }

    ProductImageDebug.storageResolve(
      path: normalized,
      fileExists: exists,
      downloadUrl: url,
      bytesLength: bytes?.length,
      error: error,
      renderResult: renderResult,
    );

    return StorageResolveReport(
      path: normalized,
      fileExists: exists,
      downloadUrl: url,
      bytesLength: bytes?.length,
      error: error,
      renderResult: renderResult,
      data: data,
    );
  }

  Future<void> deleteByPath(String path) async {
    final normalized = _normalizePath(path);
    if (normalized.isEmpty) return;
    try {
      await _storage.ref().child(normalized).delete();
      _urlCache.remove(normalized);
      _bytesCache.remove(normalized);
    } catch (e) {
      debugPrint('[Storage] delete path ignored: $e');
    }
  }

  Future<void> deleteByUrl(String url) async {
    if (url.isEmpty) return;
    try {
      await _storage.refFromURL(url).delete();
    } catch (e) {
      debugPrint('[Storage] delete url ignored: $e');
    }
  }

  void _cachePath(String path, {String? url, Uint8List? bytes}) {
    final normalized = _normalizePath(path);
    if (normalized.isEmpty) return;
    if (url != null && url.isNotEmpty) _urlCache[normalized] = url;
    if (bytes != null && bytes.isNotEmpty) _bytesCache[normalized] = bytes;
  }

  static bool _isFirebaseStorageUrl(String url) {
    return url.contains('firebasestorage.googleapis.com') ||
        url.contains('storage.googleapis.com');
  }

  static String _normalizePath(String path) {
    return path.trim().replaceFirst(RegExp(r'^/+'), '');
  }

  static String _contentTypeForExt(String ext) {
    switch (ext) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'webp':
        return 'image/webp';
      case 'gif':
        return 'image/gif';
      case 'png':
        return 'image/png';
      default:
        return 'image/jpeg';
    }
  }
}
