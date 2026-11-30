import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

import '../../../shared/style/workspace_palette.dart';
import '../../../shared/utils/responsive_util.dart';
import '../../../shared/widgets/premium_app_bar.dart';
import '../../../shared/widgets/premium_bottom_bar.dart';
import '../../../shared/widgets/product_card_widgets.dart';
import '../../../storefront/store_api.dart';
import '../controller/wishlist_controller.dart';

class WishlistView extends GetView<WishlistController> {
  const WishlistView({super.key});

  Future<void> _move(BuildContext context, Json item) async {
    int? variantId;
    final variants = records(item['variants']);
    if (variants.isNotEmpty) {
      variantId = await showDialog<int>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('Choose an option'),
          children: [
            for (final variant in variants)
              ListTile(
                title: Text(field(variant, 'variantName')),
                subtitle: integer(variant['stock']) <= 0
                    ? const Text('Out of stock')
                    : null,
                enabled: integer(variant['stock']) > 0,
                onTap: integer(variant['stock']) > 0
                    ? () => Navigator.pop(context, integer(variant['id']))
                    : null,
              ),
          ],
        ),
      );
      if (variantId == null || !context.mounted) return;
    }
    await controller.moveToCart(item, variantId: variantId);
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 700;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor:
          WorkspacePalette.canvas(context, const Color(0xFFF7F8FA)),
      appBar: PremiumAppBar(
        title: 'Wishlist',
        showBackButton: true,
        showSearchField: wide,
        showSearchIconButton: true,
        showCartButton: true,
        showCartItemCount: true,
      ),
      bottomNavigationBar: wide
          ? null
          : PremiumBottomBar(
              selectedIndex: 2,
              onTap: (index) {
                if (index == 0) Get.offAllNamed('/home');
                if (index == 1) Get.offAllNamed('/cart');
              },
              items: [
                BottomBarItem(icon: Icons.home_outlined, label: 'Home'),
                BottomBarItem(
                    icon: Icons.shopping_cart_outlined, label: 'Cart'),
                BottomBarItem(icon: Icons.favorite_outline, label: 'Wishlist'),
              ],
            ),
      body: ResponsiveContent(
        addHorizontalPadding: true,
        child: Obx(() {
          final items = controller.wishlistItems.toList(growable: false);
          final loading = controller.loading.value;
          final error = controller.loadError.value;
          if (items.isEmpty && loading) {
            return const Center(child: CircularProgressIndicator());
          }

          return RefreshIndicator(
            onRefresh: controller.load,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Your wishlist',
                            style: theme.textTheme.headlineMedium),
                        if (items.isNotEmpty)
                          Text(
                              '${items.length} saved ${items.length == 1 ? 'item' : 'items'}'),
                      ],
                    ),
                  ),
                ),
                if (error != null || items.isEmpty)
                  SliverToBoxAdapter(
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: WorkspacePalette.panel(context, radius: 20),
                      child: Column(
                        children: [
                          const Icon(Icons.favorite_border_rounded, size: 38),
                          const SizedBox(height: 12),
                          Text(error ?? 'Your wishlist is empty.',
                              textAlign: TextAlign.center),
                          const SizedBox(height: 8),
                          OutlinedButton(
                            onPressed: error == null
                                ? () => Get.toNamed('/search',
                                    arguments: {'browseAll': true})
                                : controller.load,
                            child: Text(error == null
                                ? 'Browse products'
                                : 'Try again'),
                          ),
                        ],
                      ),
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.only(top: 8, bottom: 20),
                  sliver: SliverMasonryGrid.extent(
                    maxCrossAxisExtent: wide ? 320 : 260,
                    childCount: items.length,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final id = field(item, 'id');
                      return Obx(() {
                        final busy = controller.busy.contains(id);
                        return _WishlistItem(
                          item: item,
                          busy: busy,
                          onOpen: () => Get.toNamed('/productDetails',
                              parameters: {'id': id}),
                          onRemove: () => controller.removeFromWishlist(id),
                          onMove: () => _move(context, item),
                        );
                      });
                    },
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _WishlistItem extends StatelessWidget {
  const _WishlistItem({
    required this.item,
    required this.busy,
    required this.onOpen,
    required this.onRemove,
    required this.onMove,
  });

  final Json item;
  final bool busy;
  final VoidCallback onOpen;
  final VoidCallback onRemove;
  final VoidCallback onMove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final price = item['price'] as num?;
    final inStock = item['inStock'] == true;
    return Container(
      decoration: WorkspacePalette.panel(context, radius: 18),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                InkWell(
                  onTap: onOpen,
                  child: AspectRatio(
                    aspectRatio: 1.1,
                    child: LayoutBuilder(
                      builder: (context, constraints) => ProductCardImage(
                        image: field(item, 'image'),
                        width: constraints.maxWidth,
                        height: constraints.maxHeight,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: IconButton.filledTonal(
                    tooltip: 'Remove from wishlist',
                    onPressed: busy ? null : onRemove,
                    icon: Icon(Icons.favorite_rounded,
                        color: theme.colorScheme.error),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  InkWell(
                    onTap: onOpen,
                    child: Text(field(item, 'name'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall),
                  ),
                  if (price != null) ...[
                    const SizedBox(height: 4),
                    Text('₹${price.toStringAsFixed(2)}',
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800)),
                  ],
                  if (!inStock)
                    Text(price == null ? 'Unavailable' : 'Out of stock',
                        style: theme.textTheme.bodySmall),
                  const SizedBox(height: 10),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 8),
                    ),
                    onPressed: busy || !inStock ? null : onMove,
                    child: Text(busy ? 'Please wait…' : 'Move to cart',
                        textAlign: TextAlign.center),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
