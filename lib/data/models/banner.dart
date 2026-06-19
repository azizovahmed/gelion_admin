import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';

import 'timestamp_utils.dart';

class AppBanner {
  AppBanner({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    required this.imagePath,
    required this.actionText,
    required this.actionTarget,
    required this.discount,
    required this.isActive,
    required this.order,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String subtitle;
  final String imageUrl;
  final String imagePath;
  final String actionText;
  final String actionTarget;
  final String discount;
  final bool isActive;
  final int order;
  final DateTime? createdAt;

  factory AppBanner.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    try {
      final data = doc.data() ?? {};
      return AppBanner(
        id: doc.id,
        title: readString(data['title']),
        subtitle: readString(data['subtitle']),
        imageUrl: readString(data['imageUrl'] ?? data['image']),
        imagePath: readString(data['imagePath'] ?? data['path']),
        actionText: readString(data['actionText'] ?? data['buttonText']),
        actionTarget: readString(data['actionTarget']),
        discount: readString(data['discount']),
        isActive: readBool(data['isActive'], true),
        order: readInt(data['order']),
        createdAt: readDate(data['createdAt']),
      );
    } catch (e) {
      debugPrint('[AppBanner] Error parsing doc ${doc.id}: $e');
      return AppBanner.empty().copyWith(id: doc.id, title: 'Error loading data');
    }
  }

  Map<String, dynamic> toMap({bool isCreate = false}) {
    final data = {
      'title': title.trim(),
      'subtitle': subtitle.trim(),
      'imageUrl': imageUrl.trim(),
      'image': imageUrl.trim(), // fallback key
      'imagePath': imagePath.trim(),
      'path': imagePath.trim(), // fallback key
      'actionText': actionText.trim(),
      'buttonText': actionText.trim(), // fallback key
      'actionTarget': actionTarget.trim(),
      'discount': discount.trim(),
      'isActive': isActive,
      'order': order,
    };

    if (isCreate || createdAt == null) {
      data['createdAt'] = FieldValue.serverTimestamp();
    } else {
      data['createdAt'] = Timestamp.fromDate(createdAt!);
    }

    if (!isCreate) {
      data['updatedAt'] = FieldValue.serverTimestamp();
    }

    return data;
  }

  AppBanner copyWith({
    String? id,
    String? title,
    String? subtitle,
    String? imageUrl,
    String? imagePath,
    String? actionText,
    String? actionTarget,
    String? discount,
    bool? isActive,
    int? order,
  }) =>
      AppBanner(
        id: id ?? this.id,
        title: title ?? this.title,
        subtitle: subtitle ?? this.subtitle,
        imageUrl: imageUrl ?? this.imageUrl,
        imagePath: imagePath ?? this.imagePath,
        actionText: actionText ?? this.actionText,
        actionTarget: actionTarget ?? this.actionTarget,
        discount: discount ?? this.discount,
        isActive: isActive ?? this.isActive,
        order: order ?? this.order,
        createdAt: createdAt,
      );

  static AppBanner empty() => AppBanner(
        id: '',
        title: '',
        subtitle: '',
        imageUrl: '',
        imagePath: '',
        actionText: 'Order now',
        actionTarget: '',
        discount: '',
        isActive: true,
        order: 0,
        createdAt: null,
      );
}
