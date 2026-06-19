import 'package:cloud_firestore/cloud_firestore.dart';

import 'timestamp_utils.dart';

class Category {
  Category({
    required this.id,
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.iconName,
    required this.color,
    required this.order,
    required this.isActive,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String description;
  final String imageUrl;
  final String iconName;
  final String color;
  final int order;
  final bool isActive;
  final DateTime? createdAt;

  factory Category.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return Category(
      id: doc.id,
      name: readString(data['name']),
      description: readString(data['description']),
      imageUrl: readString(data['imageUrl'] ?? data['image']),
      iconName: readString(data['iconName'] ?? data['icon']),
      color: readString(data['color']),
      order: readInt(data['order']),
      isActive: readBool(data['isActive'] ?? data['active'], true),
      createdAt: readDate(data['createdAt']),
    );
  }

  /// Canonical Firestore shape for Gelion mobile + admin (also writes legacy keys).
  Map<String, dynamic> toMap({bool isCreate = false}) {
    final image = imageUrl.trim();
    final icon = iconName.trim();
    return {
      if (id.isNotEmpty) 'id': id,
      'name': name.trim(),
      'description': description.trim(),
      'image': image,
      'imageUrl': image,
      'icon': icon,
      'iconName': icon,
      if (color.isNotEmpty) 'color': color,
      'order': order,
      'isActive': isActive,
      'createdAt': isCreate || createdAt == null
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt!),
      if (!isCreate) 'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Category copyWith({
    String? name,
    String? description,
    String? imageUrl,
    String? iconName,
    String? color,
    int? order,
    bool? isActive,
  }) {
    return Category(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      iconName: iconName ?? this.iconName,
      color: color ?? this.color,
      order: order ?? this.order,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
    );
  }

  static Category empty() => Category(
        id: '',
        name: '',
        description: '',
        imageUrl: '',
        iconName: 'fastfood',
        color: '#D97706',
        order: 0,
        isActive: true,
        createdAt: null,
      );
}
