import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Session-only banner images (Image.memory). Not stored in Firestore.
class BannerLocalImagesNotifier extends StateNotifier<Map<String, Uint8List>> {
  BannerLocalImagesNotifier() : super({});

  Uint8List? imageFor(String bannerId) => state[bannerId];

  void setImage(String bannerId, Uint8List bytes) {
    if (bannerId.isEmpty || bytes.isEmpty) return;
    debugPrint('[BannerLocalImage] set id=$bannerId bytes=${bytes.length}');
    state = {...state, bannerId: bytes};
  }

  void removeImage(String bannerId) {
    if (!state.containsKey(bannerId)) return;
    final next = Map<String, Uint8List>.from(state)..remove(bannerId);
    state = next;
  }
}

final bannerLocalImagesProvider =
    StateNotifierProvider<BannerLocalImagesNotifier, Map<String, Uint8List>>(
  (ref) => BannerLocalImagesNotifier(),
);

final bannerLocalImageProvider = Provider.family<Uint8List?, String>(
  (ref, bannerId) => ref.watch(bannerLocalImagesProvider)[bannerId],
);
