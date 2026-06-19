import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/firestore_product_payload.dart';
import '../../core/utils/product_image_debug.dart';
import '../models/product.dart';
import 'auth_service.dart';
import 'storage_service.dart';

final productServiceProvider = Provider<ProductService>(
  (ref) => ProductService(
    ref.watch(firestoreProvider),
    ref.watch(storageServiceProvider),
  ),
);

final productsStreamProvider = StreamProvider<List<Product>>(
  (ref) => ref.watch(productServiceProvider).watchProducts(),
);

final popularProductsStreamProvider = StreamProvider<List<Product>>(
  (ref) => ref.watch(productServiceProvider).watchPopularProducts(),
);

class ProductService {
  ProductService(this._db, this._storage);

  final FirebaseFirestore _db;
  final StorageService _storage;

  CollectionReference<Map<String, dynamic>> get _ref => _db.collection('foods');

  Stream<List<Product>> watchProducts() {
    return _ref
        .orderBy('createdAt', descending: true)
        .snapshots()
        .asyncMap((s) async {
          final products = s.docs.map(Product.fromDoc).toList();
          return Future.wait(products.map(_ensureImageUrl));
        });
  }

  Stream<List<Product>> watchPopularProducts({int limit = 8}) {
    return _ref
        .where('isPopular', isEqualTo: true)
        .limit(limit)
        .snapshots()
        .asyncMap((s) async {
          final products = s.docs.map(Product.fromDoc).toList();
          return Future.wait(products.map(_ensureImageUrl));
        });
  }

  Stream<List<Product>> getProductsByCategory(String categoryId) {
    return _ref
        .where('categoryId', isEqualTo: categoryId)
        .snapshots()
        .map((s) => s.docs.map(Product.fromDoc).toList());
  }

  Future<List<Product>> getPopularProducts({int limit = 10}) async {
    final snap = await _ref
        .where('isPopular', isEqualTo: true)
        .limit(limit)
        .get();
    return snap.docs.map(Product.fromDoc).toList();
  }

  Future<List<Product>> searchProducts(String query) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];
    final snap = await _ref.get();
    return snap.docs.map(Product.fromDoc).where((p) {
      return p.name.toLowerCase().contains(q) ||
          p.description.toLowerCase().contains(q) ||
          p.categoryName.toLowerCase().contains(q);
    }).toList();
  }

  Future<String> createProduct(Product product) async {
    final docRef = _ref.doc();
    final sanitizedPath = sanitizeProductImagePath(product.imagePath);
    var imageUrl = product.imageUrl.trim();
    if (sanitizedPath.isNotEmpty && !imageUrl.startsWith('http')) {
      imageUrl = (await _storage.getDownloadUrl(sanitizedPath)) ?? '';
    }
    if (sanitizedPath.isNotEmpty && !imageUrl.startsWith('http')) {
      throw StateError('Failed to resolve download URL for image: $sanitizedPath');
    }

    final payload = Product(
      id: docRef.id,
      name: product.name,
      description: product.description,
      price: product.price,
      imagePath: sanitizedPath,
      image: sanitizedPath,
      imageUrl: imageUrl,
      categoryId: product.categoryId,
      categoryName: product.categoryName,
      stock: product.stock,
      isPopular: product.isPopular,
      isAvailable: product.isAvailable,
      rating: product.rating,
      tags: product.tags,
      createdAt: product.createdAt,
      updatedAt: product.updatedAt,
    );
    final data = payload.toFirestoreMap(isCreate: true);

    ProductImageDebug.firestoreSave(
      productId: docRef.id,
      imagePath: sanitizedPath,
      imageUrl: imageUrl,
    );

    await docRef.set(data);

    if (sanitizedPath.isNotEmpty) {
      _storage.cacheDownloadUrl(sanitizedPath, imageUrl);
    }

    return docRef.id;
  }

  Future<void> updateProduct(Product product) async {
    final sanitizedPath = sanitizeProductImagePath(product.imagePath);
    var imageUrl = product.imageUrl.trim();
    if (sanitizedPath.isNotEmpty && !imageUrl.startsWith('http')) {
      imageUrl = (await _storage.getDownloadUrl(sanitizedPath)) ?? '';
    }
    if (sanitizedPath.isNotEmpty && !imageUrl.startsWith('http')) {
      throw StateError('Failed to resolve download URL for image: $sanitizedPath');
    }

    final data = product
        .copyWith(
          imagePath: sanitizedPath,
          image: sanitizedPath,
          imageUrl: imageUrl,
        )
        .toFirestoreMap();
    await _ref.doc(product.id).set(data, SetOptions(merge: true));

    if (sanitizedPath.isNotEmpty && imageUrl.startsWith('http')) {
      _storage.cacheDownloadUrl(sanitizedPath, imageUrl);
    }
  }

  /// Deletes Firestore doc and Storage object at [imagePath].
  Future<void> deleteProduct(String id) async {
    final snap = await _ref.doc(id).get();
    if (snap.exists) {
      final product = Product.fromDoc(snap);
      final path = product.displayImagePath.trim();
      if (path.isNotEmpty) {
        await _storage.deleteByPath(path);
      } else {
        final legacyUrl = product.displayImageUrl;
        if (legacyUrl.startsWith('http')) {
          await _storage.deleteByUrl(legacyUrl);
        }
      }
    }
    await _ref.doc(id).delete();
  }

  Future<void> togglePopular(String id, bool value) =>
      _ref.doc(id).update({'isPopular': value, 'updatedAt': FieldValue.serverTimestamp()});

  Future<void> setAvailable(String id, bool value) =>
      _ref.doc(id).update({'isAvailable': value, 'updatedAt': FieldValue.serverTimestamp()});

  Future<void> updateStock(String id, int stock) =>
      _ref.doc(id).update({'stock': stock, 'updatedAt': FieldValue.serverTimestamp()});

  /// Resolves missing imageUrl from Storage path and backfills Firestore.
  Future<Product> _ensureImageUrl(Product product) async {
    if (product.displayImageUrl.isNotEmpty) return product;

    final path = product.displayImagePath;
    if (path.isEmpty) return product;

    final url = await _storage.getDownloadUrl(path);
    if (url == null || url.isEmpty) return product;

    _backfillImageUrl(product.id, url);
    return product.copyWith(imageUrl: url);
  }

  void _backfillImageUrl(String productId, String imageUrl) {
    if (productId.isEmpty || !imageUrl.startsWith('http')) return;
    _ref.doc(productId).update({'imageUrl': imageUrl}).catchError((Object e) {
      // Non-fatal: display still works with resolved URL in memory.
    });
  }
}
