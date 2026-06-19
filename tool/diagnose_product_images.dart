// Run: dart run tool/diagnose_product_images.dart
// ignore_for_file: avoid_print

import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../lib/core/utils/firestore_product_payload.dart';
import '../lib/firebase_options.dart';

Future<void> main() async {
  print('=== Gelion Product Image Diagnostics ===');
  print('Project: ${DefaultFirebaseOptions.web.projectId}');
  print('Storage bucket: ${DefaultFirebaseOptions.web.storageBucket}');
  print('');

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final db = FirebaseFirestore.instance;
  final storage = FirebaseStorage.instance;

  final snap = await db.collection('foods').limit(20).get();
  print('Firestore foods count (sample): ${snap.docs.length}');
  print('');

  if (snap.docs.isEmpty) {
    print('No products in Firestore foods collection.');
    exit(0);
  }

  for (final doc in snap.docs) {
    final data = doc.data();
    final name = data['name']?.toString() ?? '(no name)';
    final rawImagePath = data['imagePath']?.toString() ?? '';
    final rawImage = data['image']?.toString() ?? '';
    final rawImageUrl = data['imageUrl']?.toString() ?? '';
    final resolvedPath = readProductImagePath(data);
    final resolvedUrl = readProductImageUrl(data);

    print('--- Product: $name (${doc.id}) ---');
    print('  Firestore imagePath: "$rawImagePath"');
    print('  Firestore image: "$rawImage"');
    print('  Firestore imageUrl: "${rawImageUrl.length > 80 ? '${rawImageUrl.substring(0, 80)}...' : rawImageUrl}"');
    print('  Resolved displayImagePath: "$resolvedPath"');
    print('  Resolved displayImageUrl: "${resolvedUrl.isNotEmpty ? 'YES (${resolvedUrl.length} chars)' : 'EMPTY'}"');

    if (resolvedPath.isEmpty && resolvedUrl.isEmpty) {
      print('  storage file exists: SKIPPED (no path)');
      print('  downloadURL result: SKIPPED');
      print('  render result: PLACEHOLDER (no image data)');
      print('');
      continue;
    }

    if (resolvedPath.isNotEmpty) {
      final ref = storage.ref().child(resolvedPath);
      try {
        await ref.getMetadata();
        print('  storage file exists: YES');
      } on FirebaseException catch (e) {
        print('  storage file exists: NO (${e.code}: ${e.message})');
      }

      try {
        final url = await ref.getDownloadURL();
        print('  downloadURL result: OK (${url.length} chars)');
        print('  downloadURL prefix: ${url.substring(0, url.length.clamp(0, 100))}...');
      } on FirebaseException catch (e) {
        print('  downloadURL result: FAIL (${e.code}: ${e.message})');
      }

      try {
        final bytes = await ref.getData(10 * 1024 * 1024);
        print('  getData result: ${bytes != null && bytes.isNotEmpty ? 'OK (${bytes.length} bytes)' : 'EMPTY'}');
      } on FirebaseException catch (e) {
        print('  getData result: FAIL (${e.code}: ${e.message})');
      }
    } else if (resolvedUrl.isNotEmpty) {
      print('  storage file exists: N/A (URL-only legacy)');
      print('  downloadURL result: using Firestore imageUrl');
      try {
        final ref = storage.refFromURL(resolvedUrl);
        await ref.getMetadata();
        print('  refFromURL metadata: OK (path=${ref.fullPath})');
      } on FirebaseException catch (e) {
        print('  refFromURL metadata: FAIL (${e.code}: ${e.message})');
      }
    }

    final render = resolvedPath.isNotEmpty || resolvedUrl.isNotEmpty
        ? 'SHOULD RENDER IMAGE'
        : 'PLACEHOLDER';
    print('  render result: $render');
    print('');
  }

  print('=== Done ===');
  exit(0);
}
