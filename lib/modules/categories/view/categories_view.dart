import '../../../shared/style/workspace_palette.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../shared/style/app_colors.dart';
import '../../../shared/utils/responsive_util.dart';
import '../../../shared/widgets/premium_app_bar.dart';
import '../../../storefront/store_api.dart';
import '../controller/categories_controller.dart';

class CategoriesView extends GetView<CategoriesController> {
  const CategoriesView({super.key});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isMobileLayout = screenWidth < 700;
    return Scaffold(
      backgroundColor: WorkspacePalette.canvas(context, AppColors.white),
      appBar: isMobileLayout
          ? const PremiumAppBar(
              title: 'Categories',
              showBackButton: true,
              isSearchPageStyle: false,
              showBrandLogo: true,
              showSearchField: false,
              showSearchIconButton: true,
              showNotificationButton: false,
              showCartButton: false,
              showMenuButton: true,
              showProfileMenu: false,
            )
          : const PremiumAppBar(
              title: 'Categories',
              showBackButton: true,
              isSearchPageStyle: false,
              showBrandLogo: true,
              showSearchField: true,
              showSearchIconButton: true,
              showNotificationButton: true,
              showCartButton: true,
              showMenuButton: true,
              showProfileMenu: true,
            ),
      body: ResponsiveContent(
        addHorizontalPadding: true,
        child: Obx(() {
          if (controller.loading.value) {
            return const Center(child: CircularProgressIndicator());
          }
          if (controller.error.value case final error?) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(error),
                  TextButton(
                      onPressed: controller.load, child: const Text('Retry')),
                ],
              ),
            );
          }
          final categories = controller.categories;
          final selected = categories.firstWhereOrNull(
              (row) => field(row, 'id') == controller.selectedCategoryId.value);
          if (selected == null) {
            return const Center(child: Text('No categories available.'));
          }
          final subcategories = _subcategoryTree(selected['children']).toList();
          return LayoutBuilder(builder: (context, constraints) {
            final wide = constraints.maxWidth >= 720;
            final subcategoryImageSize = isMobileLayout ? 104.0 : 148.0;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: wide ? 240 : 104,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    itemCount: categories.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 7),
                    itemBuilder: (context, index) {
                      final category = categories[index];
                      final active = category['id'] == selected['id'];
                      final name = Text(field(category, 'name'),
                          maxLines: wide ? 2 : 3,
                          overflow: TextOverflow.ellipsis,
                          textAlign: wide ? TextAlign.start : TextAlign.center,
                          style: TextStyle(
                              fontSize: wide ? 14 : 12,
                              fontWeight:
                                  active ? FontWeight.w800 : FontWeight.w600));
                      final image =
                          _CategoryImage(url: field(category, 'image'));
                      return Material(
                        color: active
                            ? WorkspacePalette.surface(
                                context, const Color(0xFFFBE9E8))
                            : WorkspacePalette.surface(context, Colors.white),
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () =>
                              controller.selectCategory(field(category, 'id')),
                          child: Padding(
                            padding: const EdgeInsets.all(9),
                            child: wide
                                ? Row(children: [
                                    image,
                                    const SizedBox(width: 10),
                                    Expanded(child: name)
                                  ])
                                : Column(children: [
                                    image,
                                    const SizedBox(height: 5),
                                    name
                                  ]),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                SizedBox(width: wide ? 20 : 9),
                Expanded(
                  child: CustomScrollView(
                    key: ValueKey(selected['id']),
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                field(selected, 'name'),
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              TextButton(
                                onPressed: () => controller
                                    .viewCategory(field(selected, 'id')),
                                child: const Text('View all products'),
                              ),
                              if (subcategories.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 12),
                                  child: Text(
                                      'No subcategories in this category.'),
                                ),
                            ],
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(2, 4, 2, 12),
                        sliver: SliverGrid.builder(
                          itemCount: subcategories.length,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: isMobileLayout ? 2 : 3,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                            mainAxisExtent: subcategoryImageSize +
                                24 +
                                MediaQuery.textScalerOf(context).scale(40),
                          ),
                          itemBuilder: (context, index) => _SubcategoryCard(
                            category: subcategories[index],
                            onOpen: controller.viewCategory,
                            imageSize: subcategoryImageSize,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          });
        }),
      ),
    );
  }
}

Iterable<Json> _subcategoryTree(Object? value) sync* {
  for (final category in records(value)) {
    yield category;
    yield* _subcategoryTree(category['children']);
  }
}

class _SubcategoryCard extends StatelessWidget {
  const _SubcategoryCard({
    required this.category,
    required this.onOpen,
    required this.imageSize,
  });

  final Json category;
  final ValueChanged<String> onOpen;
  final double imageSize;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: WorkspacePalette.panel(context, radius: 14),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onOpen(field(category, 'id')),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              children: [
                _CategoryImage(
                  url: field(category, 'image'),
                  size: imageSize,
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: Center(
                    child: Text(
                      field(category, 'name'),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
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
}

class _CategoryImage extends StatelessWidget {
  const _CategoryImage({required this.url, this.size = 34});
  final String url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = ColoredBox(
      color: WorkspacePalette.surface(context, Color(0xFFF6F4F4)),
      child: Icon(Icons.category_outlined,
          size: size * 0.55, color: AppColors.primary1),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox.square(
        dimension: size,
        child: url.isEmpty
            ? fallback
            : Image.network(url,
                fit: BoxFit.cover, errorBuilder: (_, __, ___) => fallback),
      ),
    );
  }
}
