import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/utils/firestore_product_payload.dart';
import 'timestamp_utils.dart';

class Product {
  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.imagePath,
    required this.image,
    required this.imageUrl,
    required this.categoryId,
    required this.categoryName,
    required this.stock,
    required this.isPopular,
    required this.isAvailable,
    required this.rating,
    required this.tags,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String description;
  final double price;

  /// Firebase Storage path — primary field (`imagePath` in Firestore).
  final String imagePath;

  /// Firestore `image` field — same Storage path for Gelion mobile app.
  final String image;

  /// Legacy HTTPS download URL (`imageUrl` field or `image` when URL).
  final String imageUrl;

  /// Resolved Storage path for UI (imagePath → image fallback).
  String get displayImagePath {
    final path = imagePath.trim();
    if (path.isNotEmpty) return path;
    final raw = image.trim();
    if (raw.isNotEmpty && !raw.startsWith('http')) return raw;
    return '';
  }

  /// Resolved HTTPS URL for direct CachedNetworkImage render.
  String get displayImageUrl {
    final url = imageUrl.trim();
    if (url.startsWith('http')) return url;
    final raw = image.trim();
    if (raw.startsWith('http')) return raw;
    return '';
  }

  bool get hasImage =>
      displayImagePath.isNotEmpty || displayImageUrl.isNotEmpty;

  final String categoryId;
  final String categoryName;
  final int stock;
  final bool isPopular;
  final bool isAvailable;
  final double rating;
  final List<String> tags;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory Product.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final rawImage = readStringField(data['image']);
    final imagePath = readProductImagePath(data);
    final imageUrl = readProductImageUrl(data);
    final product = Product(
      id: doc.id,
      name: readString(data['name']),
      description: readString(data['description']),
      price: readDouble(data['price']),
      imagePath: imagePath,
      image: rawImage,
      imageUrl: imageUrl,
      categoryId: readString(data['categoryId']),
      categoryName: readString(data['categoryName'] ?? data['category']),
      stock: readInt(data['stock'], 0),
      isPopular: readBool(data['isPopular'] ?? data['popular']),
      isAvailable: readBool(
        data['isAvailable'] ?? data['isActive'] ?? data['available'],
        true,
      ),
      rating: readDouble(data['rating'], 0),
      tags: (data['tags'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      createdAt: readDate(data['createdAt']),
      updatedAt: readDate(data['updatedAt']),
    );

    return product;
  }

  Map<String, dynamic> toMap({bool isCreate = false}) => toFirestoreMap(isCreate: isCreate);

  Map<String, dynamic> toFirestoreMap({bool isCreate = false}) {
    return sanitizeProductFirestorePayload({
      if (id.isNotEmpty) 'id': id,
      'name': name.trim(),
      'description': description.trim(),
      'price': price.round(),
      'imagePath': sanitizeProductImagePath(imagePath),
      'imageUrl': imageUrl.trim(),
      'categoryId': categoryId,
      'categoryName': categoryName,
      'stock': stock,
      'isPopular': isPopular,
      'isRecommended': false,
      'isActive': isAvailable,
      'isAvailable': isAvailable,
      'rating': rating,
      'tags': tags,
      'createdAt': isCreate || createdAt == null
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt!),
      if (!isCreate) 'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Product copyWith({
    String? name,
    String? description,
    double? price,
    String? imagePath,
    String? image,
    String? imageUrl,
    String? categoryId,
    String? categoryName,
    int? stock,
    bool? isPopular,
    bool? isAvailable,
    double? rating,
    List<String>? tags,
  }) {
    return Product(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      imagePath: imagePath ?? this.imagePath,
      image: image ?? this.image,
      imageUrl: imageUrl ?? this.imageUrl,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      stock: stock ?? this.stock,
      isPopular: isPopular ?? this.isPopular,
      isAvailable: isAvailable ?? this.isAvailable,
      rating: rating ?? this.rating,
      tags: tags ?? this.tags,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  static Product empty() => Product(
        id: '',
        name: '',
        description: '',
        price: 0,
        imagePath: '',
        image: '',
        imageUrl: '',
        categoryId: '',
        categoryName: '',
        stock: 0,
        isPopular: false,
        isAvailable: true,
        rating: 0,
        tags: const [],
        createdAt: null,
        updatedAt: null,
      );
}
