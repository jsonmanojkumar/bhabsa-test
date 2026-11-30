import 'package:flutter/material.dart';

import '../style/app_colors.dart';

/// Rounds thumbnail widths so similar layouts can share decoded images.
int? thumbnailCacheWidth(BuildContext context, double width) {
  if (!width.isFinite || width <= 0) return null;
  final pixels = width * MediaQuery.devicePixelRatioOf(context);
  return ((pixels / 64).ceil() * 64).clamp(64, 1536);
}

class ProductCardImage extends StatelessWidget {
  const ProductCardImage({
    super.key,
    required this.image,
    required this.width,
    required this.height,
    this.fit = BoxFit.cover,
  });

  final String image;
  final double width;
  final double height;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final hasNetworkImage =
        image.trim().isNotEmpty && Uri.tryParse(image)?.isAbsolute == true;

    if (hasNetworkImage) {
      return Image.network(
        image,
        cacheWidth: thumbnailCacheWidth(context, width),
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => _fallback(),
      );
    }

    if (image.trim().isNotEmpty) {
      return Image.asset(
        image,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => _fallback(),
      );
    }

    return _fallback();
  }

  Widget _fallback() {
    return Container(
      width: width,
      height: height,
      color: AppColors.white1,
      alignment: Alignment.center,
      child: const Icon(Icons.image_outlined,
          size: 30, color: AppColors.muteIconColor),
    );
  }
}

class ProductAddToCartButton extends StatelessWidget {
  const ProductAddToCartButton({
    super.key,
    required this.onPressed,
    this.compact = false,
  });

  final VoidCallback onPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final buttonChild = compact
        ? const Icon(Icons.shopping_cart_outlined,
            size: 16, color: AppColors.white)
        : const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.shopping_cart_outlined,
                  size: 16, color: AppColors.white),
              SizedBox(width: 6),
              Text('Add to Cart'),
            ],
          );

    return SizedBox(
      height: compact ? 36 : 46,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary1,
          foregroundColor: AppColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppColors.buttonRadius),
          ),
          padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 16),
          minimumSize: const Size(0, 0),
        ),
        child: buttonChild,
      ),
    );
  }
}
