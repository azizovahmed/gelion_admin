import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_user.dart';

final firebaseAuthProvider = Provider<FirebaseAuth>((_) => FirebaseAuth.instance);
final firestoreProvider = Provider<FirebaseFirestore>((_) => FirebaseFirestore.instance);

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(
    auth: ref.watch(firebaseAuthProvider),
    db: ref.watch(firestoreProvider),
  );
});

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(firebaseAuthProvider).authStateChanges();
});

final currentAdminProvider = StreamProvider<AppUser?>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return Stream.value(null);
  final db = ref.watch(firestoreProvider);
  // Fall back to the authenticated identity if the users/{uid} doc cannot be
  // read (e.g. missing Firestore rules). The shell will still render.
  final fallback = AppUser.fromAuth(
    id: user.uid,
    email: user.email,
    displayName: user.displayName,
    photoUrl: user.photoURL,
  );
  return db
      .collection('users')
      .doc(user.uid)
      .snapshots()
      .map<AppUser?>((snap) => snap.exists ? AppUser.fromDoc(snap) : fallback)
      .handleError((Object _) => fallback)
      .transform(_FallbackOnError<AppUser?>(fallback));
});

class _FallbackOnError<T> extends StreamTransformerBase<T, T> {
  _FallbackOnError(this.fallback);
  final T fallback;

  @override
  Stream<T> bind(Stream<T> stream) {
    final controller = StreamController<T>();
    final sub = stream.listen(
      controller.add,
      onError: (Object _) => controller.add(fallback),
      onDone: controller.close,
    );
    controller.onCancel = sub.cancel;
    return controller.stream;
  }
}

class AuthService {
  AuthService({required this.auth, required this.db});

  final FirebaseAuth auth;
  final FirebaseFirestore db;

  User? get currentUser => auth.currentUser;

  Future<AppUser> signIn({required String email, required String password}) async {
    final cred = await auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final uid = cred.user!.uid;
    final snap = await db.collection('users').doc(uid).get();
    if (snap.exists) {
      return AppUser.fromDoc(snap);
    }
    // First time admin login: persist a profile.
    final user = AppUser.fromAuth(
      id: uid,
      email: cred.user!.email,
      displayName: cred.user!.displayName,
      photoUrl: cred.user!.photoURL,
    );
    await db.collection('users').doc(uid).set(user.toMap(), SetOptions(merge: true));
    return user;
  }

  Future<void> signOut() => auth.signOut();

  Future<void> sendPasswordReset(String email) =>
      auth.sendPasswordResetEmail(email: email.trim());

  Future<void> updatePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = auth.currentUser;
    if (user == null) throw FirebaseAuthException(code: 'no-user');
    final cred = EmailAuthProvider.credential(
      email: user.email ?? '',
      password: currentPassword,
    );
    await user.reauthenticateWithCredential(cred);
    await user.updatePassword(newPassword);
  }

  Future<void> updateProfile({String? displayName, String? photoUrl}) async {
    final user = auth.currentUser;
    if (user == null) return;
    if (displayName != null) await user.updateDisplayName(displayName);
    if (photoUrl != null) await user.updatePhotoURL(photoUrl);
    await db.collection('users').doc(user.uid).set({
      if (displayName != null) 'fullName': displayName,
      if (photoUrl != null) 'photoUrl': photoUrl,
    }, SetOptions(merge: true));
  }
}
