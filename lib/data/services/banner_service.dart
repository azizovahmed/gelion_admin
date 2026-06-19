import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/banner.dart';
import 'auth_service.dart';

final bannerServiceProvider = Provider<BannerService>(
  (ref) => BannerService(ref.watch(firestoreProvider)),
);

final bannersStreamProvider = StreamProvider<List<AppBanner>>(
  (ref) => ref.watch(bannerServiceProvider).watchBanners(),
);

class BannerService {
  BannerService(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _ref => _db.collection('banners');

  Stream<List<AppBanner>> watchBanners() {
    return _ref
        .orderBy('order')
        .snapshots()
        .map((s) => s.docs.map(AppBanner.fromDoc).toList());
  }

  Future<String> createBanner(AppBanner banner) async {
    final docRef = _ref.doc();
    final data = banner.toMap(isCreate: true);
    data['id'] = docRef.id;
    
    try {
      debugPrint('[BannerService] Attempting to create doc: ${docRef.id}');
      await docRef.set(data);
      debugPrint('[BannerService] Successfully created banner');
      return docRef.id;
    } catch (e) {
      debugPrint('[BannerService] FAILED to create: $e');
      rethrow;
    }
  }

  Future<void> updateBanner(AppBanner banner) async {
    try {
      debugPrint('[BannerService] Updating banner id: ${banner.id}');
      final data = banner.toMap();
      debugPrint('[BannerService] Update data: $data');
      
      await _ref.doc(banner.id).set(data, SetOptions(merge: true));
      debugPrint('[BannerService] Update successful');
    } catch (e) {
      debugPrint('[BannerService] Update FAILED: $e');
      rethrow;
    }
  }

  Future<void> deleteBanner(String id) => _ref.doc(id).delete();

  Future<void> toggleActive(String id, bool value) =>
      _ref.doc(id).update({'isActive': value, 'updatedAt': FieldValue.serverTimestamp()});
}
