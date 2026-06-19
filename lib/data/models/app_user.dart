import 'package:cloud_firestore/cloud_firestore.dart';

import 'timestamp_utils.dart';

class AppUser {
  AppUser({
    required this.id,
    required this.email,
    required this.fullName,
    required this.photoUrl,
    required this.role,
    required this.phone,
    required this.createdAt,
  });

  final String id;
  final String email;
  final String fullName;
  final String photoUrl;
  final String role;
  final String phone;
  final DateTime? createdAt;

  bool get isAdmin =>
      role.toLowerCase() == 'admin' || role.toLowerCase() == 'super_admin';

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return AppUser(
      id: doc.id,
      email: readString(data['email']),
      fullName: readString(data['fullName'] ?? data['name']),
      photoUrl: readString(data['photoUrl'] ?? data['avatar']),
      role: readString(data['role'], 'customer'),
      phone: readString(data['phone']),
      createdAt: readDate(data['createdAt']),
    );
  }

  factory AppUser.fromAuth({
    required String id,
    required String? email,
    required String? displayName,
    required String? photoUrl,
  }) =>
      AppUser(
        id: id,
        email: email ?? '',
        fullName: displayName ?? (email?.split('@').first ?? 'Admin'),
        photoUrl: photoUrl ?? '',
        role: 'admin',
        phone: '',
        createdAt: DateTime.now(),
      );

  Map<String, dynamic> toMap() => {
        'email': email,
        'fullName': fullName,
        'photoUrl': photoUrl,
        'role': role,
        'phone': phone,
        'createdAt': createdAt == null
            ? FieldValue.serverTimestamp()
            : Timestamp.fromDate(createdAt!),
      };
}
