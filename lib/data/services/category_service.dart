import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/category.dart';
import 'auth_service.dart';

final categoryServiceProvider = Provider<CategoryService>(
  (ref) => CategoryService(ref.watch(firestoreProvider)),
);

final categoriesStreamProvider = StreamProvider<List<Category>>(
  (ref) => ref.watch(categoryServiceProvider).watchCategories(),
);

/// Active categories only — same query the Gelion mobile app uses.
final activeCategoriesStreamProvider = StreamProvider<List<Category>>(
  (ref) => ref.watch(categoryServiceProvider).watchActiveCategories(),
);

class CategoryService {
  CategoryService(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _ref =>
      _db.collection('categories');

  Stream<List<Category>> _mapOrdered(Query<Map<String, dynamic>> query) {
    return query.snapshots().map((snap) {
      final list = snap.docs.map(Category.fromDoc).toList();
      list.sort((a, b) {
        final o = a.order.compareTo(b.order);
        if (o != 0) return o;
        return a.name.compareTo(b.name);
      });
      return list;
    });
  }

  /// Admin panel — all categories (active + hidden).
  Stream<List<Category>> watchCategories() =>
      _mapOrdered(_ref.orderBy('order'));

  /// Gelion mobile — only `isActive == true`, sorted by `order`.
  Stream<List<Category>> watchActiveCategories() {
    return _mapOrdered(_ref.orderBy('order')).map(
      (list) => list.where((c) => c.isActive).toList(),
    );
  }

  Future<List<Category>> getCategories() async {
    final snap = await _ref.orderBy('order').get();
    final list = snap.docs.map(Category.fromDoc).toList();
    list.sort((a, b) => a.order.compareTo(b.order));
    return list;
  }

  Future<String> createCategory(Category category) async {
    final docRef = _ref.doc();
    final payload = Category(
      id: docRef.id,
      name: category.name,
      description: category.description,
      imageUrl: category.imageUrl,
      iconName: category.iconName,
      color: category.color,
      order: category.order,
      isActive: category.isActive,
      createdAt: category.createdAt,
    );
    await docRef.set(payload.toMap(isCreate: true));
    return docRef.id;
  }

  Future<void> updateCategory(Category category) =>
      _ref.doc(category.id).set(category.toMap(), SetOptions(merge: true));

  Future<void> deleteCategory(String id) => _ref.doc(id).delete();
}
