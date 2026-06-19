import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

/// User-facing message for Firebase / network failures.
String firebaseErrorMessage(Object error) {
  if (error is FirebaseException) {
    switch (error.code) {
      case 'permission-denied':
        return 'errors.permission_denied'.tr();
      case 'unavailable':
      case 'deadline-exceeded':
        return 'errors.network'.tr();
      case 'object-not-found':
        return 'errors.not_found'.tr();
      case 'cancelled':
        return 'errors.cancelled'.tr();
      default:
        return error.message ?? 'errors.generic'.tr();
    }
  }
  if (error is FirebaseAuthException) {
    return error.message ?? 'errors.generic'.tr();
  }
  final text = error.toString().toLowerCase();
  if (text.contains('network') ||
      text.contains('socket') ||
      text.contains('connection') ||
      text.contains('offline')) {
    return 'errors.network'.tr();
  }
  return 'errors.generic'.tr(namedArgs: {'error': '$error'});
}

bool isNetworkError(Object error) {
  if (error is FirebaseException) {
    return error.code == 'unavailable' || error.code == 'deadline-exceeded';
  }
  final text = error.toString().toLowerCase();
  return text.contains('network') ||
      text.contains('socket') ||
      text.contains('connection');
}
