import 'product_card_widgets.dart' show thumbnailCacheWidth;
import '../../shared/style/workspace_palette.dart';
import 'package:flutter/material.dart';

import '../style/app_colors.dart';

class PremiumCategoryCard extends StatelessWidget {
  final String name;
  final String image;
  final String icon;
  final VoidCallback onTap;

  const PremiumCategoryCard({
    super.key,
    required this.name,
    required this.image,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = ColoredBox(
      color: WorkspacePalette.field(context, AppColors.white1),
      child: const Icon(
        Icons.category_rounded,
        size: 28,
        color: AppColors.primary1,
      ),
    );
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.primary1.withValues(alpha: 0.2),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary1.withValues(alpha: 0.12),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipOval(
              child: image.trim().isEmpty
                  ? fallback
                  : Image.network(
                      image,
                      cacheWidth: thumbnailCacheWidth(context, 72),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => fallback,
                    ),
            ),
          ),
          const SizedBox(height: 8),
          Flexible(
              child: Text(
            name,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: WorkspacePalette.text(context, AppColors.black1),
              height: 1.3,
            ),
          )),
        ],
      ),
    );
  }
}
