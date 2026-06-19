import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_colors.dart';
import 'food_image.dart';

/// Product card image from Firestore fields (imageUrl → image → imagePath).
class ProductCardImage extends ConsumerWidget {
  const ProductCardImage({
    super.key,
    this.productId,
    this.imagePath,
    this.imageUrl,
    this.image,
    this.fit = BoxFit.cover,
    this.iconSize = 50,
  });

  final String? productId;
  final String? imagePath;
  final String? imageUrl;
  final String? image;
  final BoxFit fit;
  final double iconSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FoodImage(
      productId: productId,
      imagePath: imagePath,
      imageUrl: imageUrl,
      image: image,
      fit: fit,
      iconSize: iconSize,
    );
  }
}

/// Direct bytes (e.g. form preview) without provider.
class ProductMemoryImage extends StatelessWidget {
  const ProductMemoryImage({
    super.key,
    required this.bytes,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.iconSize = 50,
  });

  final Uint8List? bytes;
  final BoxFit fit;
  final double? width;
  final double? height;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    if (bytes != null && bytes!.isNotEmpty) {
      return Image.memory(
        bytes!,
        fit: fit,
        width: width,
        height: height,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() {
    return Container(
      width: width,
      height: height,
      color: AppColors.primaryGlow,
      alignment: Alignment.center,
      child: Icon(
        Icons.fastfood_rounded,
        size: iconSize,
        color: AppColors.primaryDark,
      ),
    );
  }
}
