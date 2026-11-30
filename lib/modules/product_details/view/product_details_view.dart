import '../../../shared/style/workspace_palette.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';

import '../../../shared/style/app_colors.dart';
import '../../../shared/utils/responsive_util.dart';
import '../../../shared/widgets/premium_app_bar.dart';
import '../../../shared/widgets/product_card_widgets.dart'
    show thumbnailCacheWidth;
import '../../../storefront/legacy_api.dart' show customerApi;
import '../controller/product_details_controller.dart';
import '../model/product_information.dart';

class ProductDetailsView extends GetView<ProductDetailsController> {
  const ProductDetailsView({super.key});

  @override
  Widget build(BuildContext context) => Obx(() => _buildProduct(context));

  Widget _buildProduct(BuildContext context) {
    final information = controller.information.value;
    final images = (controller.product['images'] as List?) ?? const [];
    final categories = ((controller.product['categories'] as List?) ?? const [])
        .map((category) => category.toString().trim())
        .where((category) =>
            category.isNotEmpty &&
            category != 'General' &&
            int.tryParse(category) == null)
        .toList();
    final sizes = (controller.product['sizes'] as List?) ?? const [];
    final colors = (controller.product['colors'] as List?) ?? const [];
    final features = (controller.product['features'] as List?) ?? const [];
    final sellerCertificates =
        (controller.product['sellerCertificates'] as List?) ?? const [];
    final benefits = (controller.product['benefits'] as List?) ?? const [];
    final howToUse = (controller.product['howToUse'] as List?) ?? const [];
    final ingredients =
        (controller.product['ingredients'] as List?) ?? const [];
    final warnings = (controller.product['warnings'] as List?) ?? const [];
    final relatedProducts =
        (controller.product['relatedProducts'] as List?) ?? const [];
    final reviews = (controller.product['reviews'] as List?) ?? const [];
    final ratingBreakdown =
        (controller.product['ratingBreakdown'] as Map?) ?? const {};

    final productName = controller.product['name']?.toString().trim() ?? '';
    final price = double.tryParse('${controller.selectedVariant?['price']}') ??
        ((controller.product['price'] as num?) ?? 0).toDouble();
    final originalPrice =
        ((controller.product['originalPrice'] as num?) ?? 0).toDouble();
    final rating = ((controller.product['rating'] as num?) ?? 0).toDouble();
    final reviewCount = (controller.product['reviewCount'] as int?) ?? 0;
    final certificationValue = controller.product['sellerCertified'];
    final sellerCertified =
        certificationValue is bool ? certificationValue : null;
    final isBestSeller = controller.product['isBestSeller'] == true;
    final isMobileLayout = MediaQuery.sizeOf(context).width < 900;
    final header = isMobileLayout
        ? const PremiumAppBar(
            title: 'Product details',
            showBackButton: true,
            isSearchPageStyle: false,
            showBrandLogo: true,
            showSearchField: false,
            showSearchIconButton: true,
            showNotificationButton: false,
            showCartButton: true,
            showCartItemCount: true,
            showMenuButton: true,
            showProfileMenu: false,
          )
        : const PremiumAppBar(
            title: 'Product details',
            showBackButton: true,
            isSearchPageStyle: false,
            showBrandLogo: true,
            showSearchField: true,
            showSearchIconButton: true,
            showNotificationButton: true,
            showCartButton: true,
            showCartItemCount: true,
            showMenuButton: true,
            showProfileMenu: true,
          );
    if (productName.isEmpty) {
      final loading = controller.isLoadingDetails.value;
      final error = controller.detailsError.value;
      return Scaffold(
        backgroundColor:
            WorkspacePalette.canvas(context, const Color(0xFFF8F9FB)),
        appBar: header,
        body: Center(
          child: loading
              ? const CircularProgressIndicator()
              : Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.inventory_2_outlined, size: 36),
                      const SizedBox(height: 12),
                      Text(error ?? 'Choose a product to see its details.',
                          textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      if (error != null)
                        FilledButton(
                          onPressed: controller.retryDetails,
                          child: const Text('Retry'),
                        )
                      else
                        FilledButton(
                          onPressed: () => Get.offNamed('/home'),
                          child: const Text('Browse products'),
                        ),
                    ],
                  ),
                ),
        ),
      );
    }
    return Scaffold(
      backgroundColor:
          WorkspacePalette.canvas(context, const Color(0xFFF8F9FB)),
      appBar: header,
      body: SafeArea(
        child: ResponsiveContent(
          addHorizontalPadding: true,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWeb = constraints.maxWidth >= 900;

              return Obx(() {
                final scheme = Theme.of(context).colorScheme;
                final gallery = _ProductGallery(
                  images: images,
                  selectedIndex: controller.selectedImageIndex.value,
                  onPageChanged: (index) =>
                      controller.selectedImageIndex.value = index,
                  onThumbnailTap: controller.selectImage,
                  pageController: controller.imagePageController,
                );
                final purchase = Container(
                  padding: EdgeInsets.all(isWeb ? 24 : 17),
                  decoration: WorkspacePalette.panel(context, radius: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (categories.isNotEmpty) ...[
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final category in categories)
                              _CategoryChip(
                                label: category,
                                isSelected: controller.selectedCategory.value ==
                                    category,
                                onTap: () => controller.selectedCategory.value =
                                    category,
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                      Text(
                        productName,
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  fontSize: isWeb ? 23 : 19,
                                  height: 1.22,
                                  fontWeight: FontWeight.w700,
                                  color: scheme.onSurface,
                                ),
                      ),
                      const SizedBox(height: 10),
                      _ProductIdentity(controller: controller),
                      if (reviewCount > 0) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.star_rounded,
                                color: AppColors.yellowStarColor, size: 18),
                            const SizedBox(width: 5),
                            Text(
                              '${rating.toStringAsFixed(1)} · $reviewCount ${reviewCount == 1 ? 'review' : 'reviews'}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ],
                      if (sizes.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        const _SectionTitle(title: 'Size & options'),
                        const SizedBox(height: 7),
                        Wrap(
                          spacing: 7,
                          runSpacing: 7,
                          children: [
                            for (final size in sizes)
                              _ChoiceChipButton(
                                label: size.toString(),
                                isSelected:
                                    controller.selectedSize.value == size,
                                onTap: () =>
                                    controller.selectedSize.value = size,
                              ),
                          ],
                        ),
                      ],
                      if (colors.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        const _SectionTitle(title: 'Color options'),
                        const SizedBox(height: 7),
                        Wrap(
                          spacing: 7,
                          runSpacing: 7,
                          children: [
                            for (final color in colors)
                              _ChoiceChipButton(
                                label: color.toString(),
                                isSelected:
                                    controller.selectedColor.value == color,
                                onTap: () =>
                                    controller.selectedColor.value = color,
                                swatchColor:
                                    _productColorSwatch(color.toString()),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 18),
                      _PriceStockCard(
                        controller: controller,
                        price: price,
                        originalPrice: originalPrice,
                        inStock: controller.product['inStock'] == true,
                        seller: controller.product['seller']?.toString() ?? '',
                        sellerCertified: sellerCertified,
                        isBestSeller: isBestSeller,
                      ),
                    ],
                  ),
                );

                return SingleChildScrollView(
                  padding: EdgeInsets.only(top: isWeb ? 24 : 14, bottom: 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (isWeb)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 11, child: gallery),
                            const SizedBox(width: 24),
                            Expanded(flex: 10, child: purchase),
                          ],
                        )
                      else ...[
                        gallery,
                        const SizedBox(height: 16),
                        purchase,
                      ],
                      Padding(
                        padding: const EdgeInsets.only(top: 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (controller.isLoadingDetails.value)
                              const LinearProgressIndicator(minHeight: 2),
                            if (controller.detailsError.value case final error?)
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(error),
                                trailing: TextButton(
                                  onPressed: controller.retryDetails,
                                  child: const Text('Retry'),
                                ),
                              ),
                            if (benefits.isNotEmpty) ...[
                              const SizedBox(height: 18),
                              _SectionTitle(title: 'Benefits'),
                              const SizedBox(height: 10),
                              ...benefits.map(
                                (item) => _BulletText(text: item.toString()),
                              ),
                            ],
                            const SizedBox(height: 18),
                            if ((controller.product['description'] as String?)
                                case final description?
                                when description.trim().isNotEmpty)
                              _ExpandableDetailsSection(
                                title: 'Description',
                                initiallyExpanded: true,
                                child: _ProductDescription(
                                  text: description,
                                  overview: information?.overview ?? '',
                                ),
                              ),
                            if (images.isNotEmpty)
                              _ProductPhotos(
                                  images: images
                                      .map((value) => value.toString())
                                      .toList()),
                            if (information != null)
                              for (final section in information.sections(
                                  variant: controller.selectedVariant))
                                _ExpandableDetailsSection(
                                  key: ValueKey(section.title),
                                  title: section.title,
                                  initiallyExpanded: true,
                                  child: _ProductFacts(facts: section.facts),
                                ),
                            if (features.isNotEmpty)
                              _ExpandableDetailsSection(
                                title: 'Highlights',
                                child: Column(
                                  children: features
                                      .map(
                                        (feature) => Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 8),
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              const Padding(
                                                padding:
                                                    EdgeInsets.only(top: 5),
                                                child: Icon(
                                                  Icons.check_circle_rounded,
                                                  size: 16,
                                                  color: AppColors.success,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  feature.toString(),
                                                  style: TextStyle(
                                                    color:
                                                        WorkspacePalette.text(
                                                            context,
                                                            AppColors.black1),
                                                    fontSize: 13,
                                                    height: 1.45,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                              ),
                            if (howToUse.isNotEmpty) ...[
                              const SizedBox(height: 18),
                              _SectionTitle(title: 'How To Use'),
                              const SizedBox(height: 10),
                              ...howToUse.asMap().entries.map(
                                    (entry) => _NumberedText(
                                      number: entry.key + 1,
                                      text: entry.value.toString(),
                                    ),
                                  ),
                            ],
                            if (ingredients.isNotEmpty)
                              _ExpandableDetailsSection(
                                title: 'Ingredients & materials',
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: ingredients
                                      .map(
                                        (item) => Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 7,
                                          ),
                                          decoration: BoxDecoration(
                                            color: WorkspacePalette.field(
                                                context, AppColors.white1),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(
                                                color: AppColors.white2),
                                          ),
                                          child: Text(
                                            item.toString(),
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: WorkspacePalette.text(
                                                  context, AppColors.black1),
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                              ),
                            if (warnings.isNotEmpty) ...[
                              const SizedBox(height: 18),
                              _SectionTitle(title: 'Product Warning'),
                              const SizedBox(height: 10),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: WorkspacePalette.surface(
                                      context, const Color(0xFFFFF8E6)),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                      color: const Color(0xFFFFE3A3)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: warnings
                                      .map(
                                        (item) => _BulletText(
                                          text: item.toString(),
                                          iconColor: AppColors.warning,
                                        ),
                                      )
                                      .toList(),
                                ),
                              ),
                            ],
                            if (relatedProducts.isNotEmpty) ...[
                              const SizedBox(height: 18),
                              _SectionTitle(title: 'Related Products'),
                              const SizedBox(height: 10),
                              SizedBox(
                                height: 208,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: relatedProducts.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(width: 10),
                                  itemBuilder: (context, index) {
                                    final item = relatedProducts[index] as Map;
                                    return _RelatedProductCard(item: item);
                                  },
                                ),
                              ),
                            ],
                            const SizedBox(height: 18),
                            _SectionTitle(title: 'Ratings & Reviews'),
                            const SizedBox(height: 10),
                            _RatingSummaryCard(
                              rating: rating,
                              reviewCount: reviewCount,
                              breakdown: ratingBreakdown,
                            ),
                            if (reviews.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              _SectionTitle(title: 'User Ratings'),
                              const SizedBox(height: 10),
                            ],
                            ...reviews.map(
                              (review) => _ReviewCard(
                                name: review['name']?.toString() ?? 'Customer',
                                rating:
                                    (review['rating'] as num?)?.toDouble() ?? 4,
                                comment: review['comment']?.toString() ?? '',
                                photos: List<String>.from(
                                    review['photos'] as List? ?? const []),
                              ),
                            ),
                            const SizedBox(height: 18),
                            _SellerCertificatesSection(
                              seller:
                                  controller.product['seller']?.toString() ??
                                      'Verified seller',
                              certificates: sellerCertificates,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              });
            },
          ),
        ),
      ),
    );
  }
}

Widget _buildGalleryImage(
  BuildContext context,
  String image, {
  double? thumbnailWidth,
  bool preview = false,
}) {
  final fit = thumbnailWidth == null ? BoxFit.contain : BoxFit.cover;
  if (image.startsWith('http')) {
    return Image.network(
      preview || thumbnailWidth != null
          ? customerApi.previewImage(image)
          : image,
      width: double.infinity,
      cacheWidth: thumbnailWidth == null
          ? null
          : thumbnailCacheWidth(context, thumbnailWidth),
      fit: fit,
      errorBuilder: (_, __, ___) => const Icon(
        Icons.image_not_supported_outlined,
        color: AppColors.black2,
        size: 52,
      ),
    );
  }
  if (image.startsWith('assets/')) {
    return Image.asset(
      image,
      width: double.infinity,
      fit: fit,
      errorBuilder: (_, __, ___) => const Icon(
        Icons.image_not_supported_outlined,
        color: AppColors.black2,
        size: 52,
      ),
    );
  }
  if (image.isNotEmpty) {
    return Center(
      child: Text(
        image,
        style: TextStyle(fontSize: thumbnailWidth == null ? 112 : 28),
      ),
    );
  }
  return const Center(
    child: Icon(
      Icons.image_not_supported_outlined,
      color: AppColors.black2,
      size: 52,
    ),
  );
}

class _ProductPhotos extends StatelessWidget {
  const _ProductPhotos({required this.images});

  final List<String> images;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: _ExpandableDetailsSection(
        title: 'Product photos',
        subtitle: '${images.length} ${images.length == 1 ? 'photo' : 'photos'}',
        icon: Icons.photo_library_outlined,
        initiallyExpanded: true,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 780
                ? 5
                : constraints.maxWidth >= 530
                    ? 4
                    : constraints.maxWidth >= 360
                        ? 3
                        : 2;
            const gap = 10.0;
            final width =
                (constraints.maxWidth - (columns - 1) * gap) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final (index, image) in images.indexed)
                  SizedBox(
                    width: width,
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: Semantics(
                        button: true,
                        label: 'View product photo ${index + 1}',
                        child: Material(
                          color:
                              WorkspacePalette.field(context, AppColors.white1),
                          borderRadius: BorderRadius.circular(12),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => showDialog<void>(
                              context: context,
                              builder: (context) => Dialog(
                                clipBehavior: Clip.antiAlias,
                                child: SizedBox(
                                  width: 720,
                                  height:
                                      MediaQuery.sizeOf(context).height * .7,
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      InteractiveViewer(
                                          child: _buildGalleryImage(
                                              context, image)),
                                      Positioned(
                                        right: 8,
                                        top: 8,
                                        child: IconButton.filledTonal(
                                          tooltip: 'Close image',
                                          onPressed: () =>
                                              Navigator.pop(context),
                                          icon: const Icon(Icons.close),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            child: _buildGalleryImage(context, image),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ProductGallery extends StatelessWidget {
  final List images;
  final int selectedIndex;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int> onThumbnailTap;
  final PageController pageController;

  const _ProductGallery({
    required this.images,
    required this.selectedIndex,
    required this.onPageChanged,
    required this.onThumbnailTap,
    required this.pageController,
  });

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 900;
    return Column(
      children: [
        Container(
          decoration: WorkspacePalette.panel(context, radius: 20),
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            height: isWide ? 480 : 400,
            width: double.infinity,
            child: PageView.builder(
              controller: pageController,
              onPageChanged: onPageChanged,
              itemCount: images.isEmpty ? 1 : images.length,
              itemBuilder: (context, index) {
                final image = images.isEmpty ? '' : images[index].toString();
                return _buildGalleryImage(context, image, preview: true);
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Thumbnail strip re-padded to match column inset
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SizedBox(
            height: 74,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: images.isEmpty ? 1 : images.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final thumb = images.isEmpty
                    ? 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcShJSnrJ5cmEu2ATSO1hEJqhubzMOi0hcut9UxNSKlrOg&s=10'
                    : images[index].toString();
                final isSelected = selectedIndex == index;

                return GestureDetector(
                  onTap: () => onThumbnailTap(index),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    width: 62,
                    height: 70,
                    decoration: BoxDecoration(
                      color: WorkspacePalette.surface(context, AppColors.white),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primary2
                            : WorkspacePalette.surfaceBorder(context),
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: _buildGalleryImage(context, thumb,
                          thumbnailWidth: 62),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _RatingSummaryCard extends StatelessWidget {
  final double rating;
  final int reviewCount;
  final Map breakdown;

  const _RatingSummaryCard({
    required this.rating,
    required this.reviewCount,
    required this.breakdown,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: WorkspacePalette.panel(context, radius: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 104,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      color: AppColors.yellowStarColor,
                      size: 22,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      rating.toStringAsFixed(1),
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: WorkspacePalette.text(context, AppColors.black1),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '$reviewCount ratings',
                  style: TextStyle(
                    fontSize: 12,
                    color: WorkspacePalette.muted(context, AppColors.black2),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              children: [5, 4, 3, 2, 1].map((star) {
                final value = (breakdown['$star'] as num?)?.toDouble() ?? 0;
                final normalized = (value / 100).clamp(0.0, 1.0);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 12,
                        child: Text(
                          '$star',
                          style: TextStyle(
                            fontSize: 11,
                            color: WorkspacePalette.muted(
                                context, AppColors.black2),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.star,
                        size: 12,
                        color: AppColors.yellowStarColor,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          // Animate bar from 0 → value on first build
                          child: TweenAnimationBuilder<double>(
                            key: ValueKey('bar_$star'),
                            duration:
                                Duration(milliseconds: 500 + (5 - star) * 80),
                            tween: Tween<double>(begin: 0, end: normalized),
                            curve: Curves.easeOutCubic,
                            builder: (_, v, __) => LinearProgressIndicator(
                              value: v,
                              minHeight: 7,
                              backgroundColor: const Color(0xFFE5E7EB),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                AppColors.primary2,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${value.toInt()}%',
                        style: TextStyle(
                          fontSize: 11,
                          color:
                              WorkspacePalette.muted(context, AppColors.black2),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _PriceStockCard extends StatelessWidget {
  final ProductDetailsController controller;
  final double price;
  final double originalPrice;
  final bool inStock;
  final String seller;
  final bool? sellerCertified;
  final bool isBestSeller;

  const _PriceStockCard({
    required this.controller,
    required this.price,
    required this.originalPrice,
    required this.inStock,
    required this.seller,
    required this.sellerCertified,
    required this.isBestSeller,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final discountPercent = originalPrice > 0
        ? (((originalPrice - price) / originalPrice) * 100).round()
        : 0;

    return SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '₹${price.toStringAsFixed(price == price.roundToDouble() ? 0 : 2)}',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                ),
              ),
              if (discountPercent > 0)
                Text(
                  '₹${originalPrice.toStringAsFixed(originalPrice == originalPrice.roundToDouble() ? 0 : 2)}',
                  style: TextStyle(
                    fontSize: 14,
                    color: WorkspacePalette.muted(context, AppColors.black2),
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              if (discountPercent > 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$discountPercent% OFF',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.success,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _QuantityStepper(controller: controller),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      inStock ? Icons.check_circle : Icons.cancel,
                      color: inStock ? AppColors.success : AppColors.error,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      inStock ? 'In Stock' : 'Out of Stock',
                      style: TextStyle(
                        color: inStock ? AppColors.success : AppColors.error,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                OutlinedButton.icon(
                  onPressed: () => Get.toNamed('/terms'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: scheme.onSurfaceVariant,
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    side: BorderSide(
                      color: WorkspacePalette.surfaceBorder(context),
                    ),
                  ),
                  icon: const Icon(Icons.info_outline, size: 16),
                  label: Text('Terms & conditions apply'.tr),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Obx(() {
            final address = controller.defaultDeliveryAddress;
            return address == null
                ? _DeliveryCheck(controller: controller)
                : _DefaultDeliveryAddress(address: address);
          }),
          if (seller.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.storefront_outlined,
                    size: 16,
                    color: WorkspacePalette.muted(context, AppColors.black2)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Sold by $seller',
                    style: TextStyle(
                      color: WorkspacePalette.muted(context, AppColors.black2),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              if (sellerCertified != null)
                _SellerTrustBadge(
                  label: sellerCertified == true
                      ? 'Certified seller'
                      : sellerCertified == false
                          ? 'Not certified'
                          : 'Certification status unavailable',
                  icon: sellerCertified == true
                      ? Icons.verified_rounded
                      : sellerCertified == false
                          ? Icons.info_outline_rounded
                          : Icons.help_outline_rounded,
                  color: sellerCertified == true
                      ? AppColors.success
                      : sellerCertified == false
                          ? AppColors.warning
                          : AppColors.black2,
                ),
              if (isBestSeller)
                const _SellerTrustBadge(
                  label: 'Best seller',
                  icon: Icons.emoji_events_outlined,
                  color: AppColors.primary1,
                ),
            ],
          ),
          const SizedBox(height: 12),
          _PurchaseActions(controller: controller, enabled: inStock),
        ],
      ),
    );
  }
}

class _SellerTrustBadge extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;

  const _SellerTrustBadge({
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

Color _productColorSwatch(String color) {
  switch (color.toLowerCase()) {
    case 'black':
      return const Color(0xFF242424);
    case 'silver':
      return const Color(0xFFC5C9CC);
    case 'gold':
      return const Color(0xFFD7AF53);
    default:
      return AppColors.primary1;
  }
}

class _ChoiceChipButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Color? swatchColor;

  const _ChoiceChipButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.swatchColor,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary2
              : WorkspacePalette.surface(context, AppColors.white),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primary2 : const Color(0xFFE5E7EB),
          ),
          boxShadow: [
            if (isSelected)
              BoxShadow(
                color: AppColors.primary2.withValues(alpha: 0.2),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (swatchColor != null) ...[
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: swatchColor,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected ? AppColors.white : AppColors.white2,
                    width: 1.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Text(
              label,
              style: TextStyle(
                color: isSelected
                    ? AppColors.white
                    : WorkspacePalette.text(context, AppColors.black1),
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary2.withValues(alpha: 0.14)
              : WorkspacePalette.surface(context, const Color(0xFFF8F8F8)),
          borderRadius: BorderRadius.circular(50),
          border: Border.all(
            color: isSelected ? AppColors.primary2 : const Color(0xFFE8E8E8),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected
                ? AppColors.primary2
                : WorkspacePalette.muted(context, AppColors.black2),
            fontWeight: FontWeight.w700,
            fontSize: 11,
          ),
        ),
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final String name;
  final double rating;
  final String comment;
  final List<String> photos;

  const _ReviewCard({
    required this.name,
    required this.rating,
    required this.comment,
    required this.photos,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: WorkspacePalette.panel(context, radius: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: AppColors.primary2.withValues(alpha: 0.12),
                child: Text(
                  name.isNotEmpty ? name[0] : 'U',
                  style: const TextStyle(
                    color: AppColors.primary2,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  name,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: WorkspacePalette.text(context, AppColors.black1),
                    fontSize: 13,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.success,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      rating.toStringAsFixed(1),
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.star,
                      size: 12,
                      color: AppColors.white,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (comment.isNotEmpty)
            Text(
              comment,
              style: TextStyle(
                color: WorkspacePalette.muted(context, AppColors.black2),
                fontSize: 12,
                height: 1.45,
              ),
            ),
          if (photos.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final photo in photos)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox.square(
                      dimension: 72,
                      child: Image.network(photo,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              const Icon(Icons.broken_image_outlined)),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ProductDescription extends StatelessWidget {
  const _ProductDescription({required this.text, required this.overview});

  final String text;
  final String overview;

  @override
  Widget build(BuildContext context) {
    // Some catalog descriptions store Markdown headings and bullets on one line.
    final readable = text
        .replaceAll(RegExp(r'(^|\s)#{1,6}[ \t]+', multiLine: true), '\n\n')
        .replaceAll(RegExp(r'(^|\s)-[ \t]+', multiLine: true), '\n• ')
        .replaceAllMapped(RegExp(r'\*\*([^*]+)\*\*'), (match) => match[1]!)
        .trim();
    return SelectableText(
      overview.isEmpty ? readable : '$overview\n\n$readable',
      style: TextStyle(
          fontSize: 14,
          height: 1.6,
          color: WorkspacePalette.muted(context, AppColors.black2)),
    );
  }
}

class _ProductFacts extends StatelessWidget {
  const _ProductFacts({required this.facts});

  final List<ProductFact> facts;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final (index, fact) in facts.indexed) ...[
          if (index > 0)
            Divider(
                height: 1,
                color: WorkspacePalette.outline(context, AppColors.white2)),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: Text(fact.label,
                      style: TextStyle(
                          fontSize: 13,
                          color: WorkspacePalette.muted(
                              context, AppColors.black2))),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 3,
                  child: Text(fact.value,
                      style: TextStyle(
                          fontSize: 13,
                          height: 1.45,
                          color: WorkspacePalette.text(
                              context, AppColors.black1))),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _ExpandableDetailsSection extends StatelessWidget {
  const _ExpandableDetailsSection({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.icon = Icons.subject_outlined,
    this.initiallyExpanded = false,
  });

  final String title;
  final Widget child;
  final String? subtitle;
  final IconData icon;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: WorkspacePalette.surface(context, AppColors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
              color: WorkspacePalette.outline(context, AppColors.white2)),
        ),
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            initiallyExpanded: initiallyExpanded,
            tilePadding: const EdgeInsets.symmetric(horizontal: 14),
            childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            leading: Ink(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.primary2.withValues(alpha: .08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: AppColors.primary2),
            ),
            subtitle: subtitle == null ? null : Text(subtitle!),
            title: Text(
              title,
              style: TextStyle(
                color: WorkspacePalette.text(context, AppColors.black1),
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            children: [Align(alignment: Alignment.centerLeft, child: child)],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        color: WorkspacePalette.text(context, AppColors.black1),
        fontSize: 16,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _SellerCertificatesSection extends StatelessWidget {
  final String seller;
  final List certificates;

  const _SellerCertificatesSection({
    required this.seller,
    required this.certificates,
  });

  @override
  Widget build(BuildContext context) {
    final hasDemoRecords = certificates.any(
      (certificate) => certificate is Map && certificate['isDemo'] == true,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(title: 'Seller certificates'),
        const SizedBox(height: 4),
        Text(
          hasDemoRecords
              ? 'Sample previews only. No seller documents are attached.'
              : 'Documents shared by $seller',
          style: TextStyle(
            color: WorkspacePalette.muted(context, AppColors.black2),
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 12),
        if (certificates.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: WorkspacePalette.field(context, AppColors.white1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.white2),
            ),
            child: Row(
              children: [
                Icon(Icons.description_outlined,
                    color: WorkspacePalette.muted(context, AppColors.black2)),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'The seller has not shared certificate photos for this listing.',
                    style: TextStyle(
                      color: WorkspacePalette.muted(context, AppColors.black2),
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          SizedBox(
            height: 174,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: certificates.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final rawCertificate = certificates[index];
                final certificate = rawCertificate is Map
                    ? rawCertificate
                    : const <String, dynamic>{};
                return _SellerCertificateCard(
                  seller: seller,
                  certificate: certificate,
                );
              },
            ),
          ),
      ],
    );
  }
}

class _SellerCertificateCard extends StatelessWidget {
  final String seller;
  final Map certificate;

  const _SellerCertificateCard({
    required this.seller,
    required this.certificate,
  });

  @override
  Widget build(BuildContext context) {
    final title = (certificate['title'] ??
            certificate['name'] ??
            certificate['type'] ??
            'Seller document')
        .toString();
    final image = (certificate['imageUrl'] ??
            certificate['photo'] ??
            certificate['image'] ??
            '')
        .toString();
    final registrationNumber =
        (certificate['registrationNumber'] ?? certificate['number'] ?? '')
            .toString();
    final isDemo = certificate['isDemo'] == true;
    final status =
        (certificate['status'] ?? (isDemo ? 'Sample' : 'Shared')).toString();

    return InkWell(
      onTap: () => _showCertificatePreview(
        context,
        title: title,
        seller: seller,
        image: image,
        registrationNumber: registrationNumber,
        isDemo: isDemo,
      ),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 204,
        padding: const EdgeInsets.all(10),
        decoration: WorkspacePalette.panel(context, radius: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: double.infinity,
                  child: image.isEmpty
                      ? _CertificatePhotoPlaceholder(isDemo: isDemo)
                      : _certificateImage(
                          image,
                          fit: BoxFit.cover,
                          isDemo: isDemo,
                        ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: WorkspacePalette.text(context, AppColors.black1),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  status,
                  maxLines: 1,
                  style: TextStyle(
                    color: isDemo
                        ? WorkspacePalette.muted(context, AppColors.black2)
                        : AppColors.success,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            if (registrationNumber.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(
                registrationNumber,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: WorkspacePalette.muted(context, AppColors.black2),
                  fontSize: 10,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

void _showCertificatePreview(
  BuildContext context, {
  required String title,
  required String seller,
  required String image,
  required String registrationNumber,
  required bool isDemo,
}) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog(
      backgroundColor: WorkspacePalette.surface(context, AppColors.white),
      insetPadding: const EdgeInsets.all(20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        color: WorkspacePalette.text(context, AppColors.black1),
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close preview',
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              Text(
                'Seller: $seller',
                style: TextStyle(
                    color: WorkspacePalette.muted(context, AppColors.black2),
                    fontSize: 12),
              ),
              if (registrationNumber.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  registrationNumber,
                  style: TextStyle(
                    color: WorkspacePalette.muted(context, AppColors.black2),
                    fontSize: 12,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              SizedBox(
                height: MediaQuery.sizeOf(context).height * 0.55,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: image.isEmpty
                      ? _CertificatePhotoPlaceholder(isDemo: isDemo)
                      : InteractiveViewer(
                          minScale: 1,
                          maxScale: 4,
                          child: Center(
                            child: _certificateImage(
                              image,
                              fit: BoxFit.contain,
                              isDemo: isDemo,
                            ),
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Widget _certificateImage(
  String source, {
  required BoxFit fit,
  required bool isDemo,
}) {
  Widget buildFallback(BuildContext context, Object error, StackTrace? stack) {
    return _CertificatePhotoPlaceholder(isDemo: isDemo);
  }

  if (source.startsWith('http')) {
    return Image.network(
      source,
      fit: fit,
      errorBuilder: buildFallback,
    );
  }
  return Image.asset(
    source,
    fit: fit,
    errorBuilder: buildFallback,
  );
}

class _CertificatePhotoPlaceholder extends StatelessWidget {
  final bool isDemo;

  const _CertificatePhotoPlaceholder({required this.isDemo});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: WorkspacePalette.field(context, AppColors.white1),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isDemo ? Icons.description_outlined : Icons.photo_outlined,
            color: AppColors.primary1,
            size: 26,
          ),
          const SizedBox(height: 5),
          Text(
            isDemo ? 'SAMPLE PREVIEW' : 'PHOTO NOT PROVIDED',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: WorkspacePalette.muted(context, AppColors.black2),
              fontSize: 9,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductIdentity extends StatelessWidget {
  const _ProductIdentity({required this.controller});

  final ProductDetailsController controller;

  @override
  Widget build(BuildContext context) {
    final store = controller.product['brand']?.toString().trim();
    final name = controller.product['name']?.toString() ?? '';
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              const Icon(Icons.storefront_outlined,
                  size: 18, color: AppColors.primary2),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                    'By ${store == null || store.isEmpty ? 'Store' : store}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color:
                            WorkspacePalette.muted(context, AppColors.black2))),
              ),
            ],
          ),
        ),
        IconButton.filledTonal(
          tooltip: 'Share product',
          style: IconButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
            foregroundColor: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          icon: const Icon(Icons.ios_share_outlined, size: 18),
          onPressed: () => SharePlus.instance.share(ShareParams(
            text: kIsWeb ? '$name\n${Uri.base}' : name,
          )),
        ),
        const SizedBox(width: 6),
        Obx(() {
          final saved = controller.isWishlisted.value;
          return IconButton.filledTonal(
            tooltip: saved ? 'Remove from favorites' : 'Save to favorites',
            isSelected: saved,
            style: IconButton.styleFrom(
              backgroundColor:
                  Theme.of(context).colorScheme.surfaceContainerLow,
              foregroundColor: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            selectedIcon: const Icon(Icons.favorite_rounded,
                size: 19, color: AppColors.error),
            icon: const Icon(Icons.favorite_border_rounded, size: 19),
            onPressed: controller.toggleWishlist,
          );
        }),
      ],
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({required this.controller});

  final ProductDetailsController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final buttonStyle = IconButton.styleFrom(
      foregroundColor: colors.onSurface,
      disabledForegroundColor: colors.onSurface.withValues(alpha: 0.35),
      minimumSize: const Size.square(44),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppColors.buttonRadius)),
    );
    return Obx(() {
      final quantity = controller.quantity.value;
      return DecoratedBox(
        decoration: BoxDecoration(
          color: WorkspacePalette.field(context, const Color(0xFFF3F4F6)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Decrease quantity',
              style: buttonStyle,
              onPressed: quantity <= 1 ? null : controller.decreaseQty,
              icon: const Icon(Icons.remove_rounded, size: 19),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 26),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 160),
                child: Text(
                  '$quantity',
                  key: ValueKey(quantity),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Increase quantity',
              style: buttonStyle,
              onPressed: quantity >= controller.quantityLimit
                  ? null
                  : controller.increaseQty,
              icon: const Icon(Icons.add_rounded, size: 19),
            ),
          ],
        ),
      );
    });
  }
}

class _PurchaseActions extends StatelessWidget {
  const _PurchaseActions({required this.controller, required this.enabled});

  final ProductDetailsController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(24)),
    );
    const padding = EdgeInsets.symmetric(horizontal: 14, vertical: 12);
    const minimumSize = Size(0, 48);
    const textStyle = TextStyle(fontWeight: FontWeight.w700);

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilledButton.tonalIcon(
          clipBehavior: Clip.antiAlias,
          onPressed: enabled ? controller.addToCart : null,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.buttonColor,
            foregroundColor: AppColors.white,
            shape: shape,
            padding: padding,
            minimumSize: minimumSize,
            textStyle: textStyle,
          ),
          icon: const Icon(Icons.shopping_bag_outlined, size: 17),
          label: const Text('Add to Cart'),
        ),
        FilledButton.icon(
          clipBehavior: Clip.antiAlias,
          onPressed: enabled ? controller.buyNow : null,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.buttonColor,
            foregroundColor: AppColors.white,
            shape: shape,
            padding: padding,
            minimumSize: minimumSize,
            textStyle: textStyle,
          ),
          icon: const Icon(Icons.arrow_forward_rounded, size: 17),
          label: const Text('Buy Now'),
        ),
      ],
    );
  }
}

class _DefaultDeliveryAddress extends StatelessWidget {
  const _DefaultDeliveryAddress({required this.address});

  final Map<String, dynamic> address;

  @override
  Widget build(BuildContext context) {
    String value(String key) => address[key]?.toString().trim() ?? '';
    String line(List<String> keys) =>
        keys.map(value).where((part) => part.isNotEmpty).join(', ');
    final recipient = value('name');
    final street = line(['street', 'building', 'landmark']);
    final location = line(['city', 'state', 'pincode']);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: WorkspacePalette.field(context, const Color(0xFFF6F7F9)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.local_shipping_outlined,
              color: WorkspacePalette.text(context, AppColors.primary2),
              size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Default delivery address',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                if (recipient.isNotEmpty) Text(recipient),
                if (street.isNotEmpty) Text(street),
                if (location.isNotEmpty) Text(location),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DeliveryCheck extends StatelessWidget {
  const _DeliveryCheck({required this.controller});

  final ProductDetailsController controller;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: WorkspacePalette.field(context, const Color(0xFFF6F7F9)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.local_shipping_outlined,
                  color: WorkspacePalette.text(context, AppColors.primary2),
                  size: 18),
              const SizedBox(width: 8),
              const Expanded(
                  child: Text('Check delivery',
                      style: TextStyle(fontWeight: FontWeight.w700))),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller.pincodeController,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.search,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  decoration: InputDecoration(
                    isDense: true,
                    filled: true,
                    fillColor: WorkspacePalette.surface(context, Colors.white),
                    labelText: 'Pincode',
                    floatingLabelBehavior: FloatingLabelBehavior.never,
                    prefixIcon:
                        const Icon(Icons.location_on_outlined, size: 19),
                    contentPadding: const EdgeInsets.symmetric(vertical: 13),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(11),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: (_) => controller.clearDeliveryResult(),
                  onSubmitted: (_) => controller.checkDelivery(),
                ),
              ),
              const SizedBox(width: 8),
              Obx(() => FilledButton.tonal(
                    onPressed: controller.checkingDelivery.value
                        ? null
                        : controller.checkDelivery,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 46),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppColors.buttonRadius),
                      ),
                    ),
                    child: const Text('Check'),
                  )),
            ],
          ),
          Obx(() {
            if (controller.checkingDelivery.value) {
              return const Padding(
                padding: EdgeInsets.only(top: 10),
                child: LinearProgressIndicator(minHeight: 2),
              );
            }
            final result = controller.deliveryResult.value;
            if (result == null) return const SizedBox.shrink();
            final date = result.date;
            final message = result.error ??
                switch (result.serviceable) {
                  true => date == null
                      ? 'Delivery available for this pincode.'
                      : 'Delivery available · Estimated by ${MaterialLocalizations.of(context).formatMediumDate(date)}',
                  false => 'Delivery is unavailable for this pincode.',
                  null =>
                    'Delivery could not be confirmed for this pincode. Check at checkout.',
                };
            return Padding(
              padding: const EdgeInsets.only(top: 9),
              child: Text(message,
                  style: TextStyle(
                    fontSize: 12,
                    color: result.error != null || result.serviceable == false
                        ? colors.error
                        : colors.onSurfaceVariant,
                  )),
            );
          }),
        ],
      ),
    );
  }
}

class _BulletText extends StatelessWidget {
  final String text;
  final Color iconColor;

  const _BulletText({
    required this.text,
    this.iconColor = AppColors.success,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Icon(Icons.circle, size: 8, color: iconColor),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: WorkspacePalette.text(context, AppColors.black1),
                fontSize: 13,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NumberedText extends StatelessWidget {
  final int number;
  final String text;

  const _NumberedText({
    required this.number,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 20,
            height: 20,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primary2.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$number',
              style: const TextStyle(
                color: AppColors.primary2,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: WorkspacePalette.text(context, AppColors.black1),
                fontSize: 13,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RelatedProductCard extends StatelessWidget {
  final Map item;

  const _RelatedProductCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 150,
      padding: const EdgeInsets.all(10),
      decoration: WorkspacePalette.panel(context, radius: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 104,
            width: double.infinity,
            decoration: BoxDecoration(
              color: WorkspacePalette.field(context, AppColors.white1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                item['image']?.toString() ??
                    'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcQAPf_062JKWOBQr9rKxfyjLtlwzCn6Wwx_fJ6vQDIAgQ&s=10',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Icon(
                  Icons.image,
                  color: WorkspacePalette.muted(context, AppColors.black2),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            item['name']?.toString() ?? 'Related Product',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: WorkspacePalette.text(context, AppColors.black1),
            ),
          ),
          const Spacer(),
          Text(
            'Rs ${(item['price'] ?? 0).toString()}',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.primary2,
            ),
          ),
        ],
      ),
    );
  }
}
