import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../cart/controller/cart_controller.dart';
import '../../wishlist/controller/wishlist_controller.dart';
import '../../../storefront/legacy_api.dart';
import '../../../storefront/store_api.dart';
import '../../../shared/widgets/app_toast.dart';

class HomeController extends GetxController {
  final selectedCategoryIndex = 0.obs;
  final searchQuery = ''.obs;
  final currentBannerIndex = 0.obs;
  final isDrawerOpen = false.obs;
  late PageController bannerPageController;
  Timer? _bannerTimer;
  Future<void>? _catalogRefresh;
  final dealEndsAt = DateTime.now().add(const Duration(hours: 8, minutes: 30));

  @override
  void onInit() {
    super.onInit();
    bannerPageController = PageController(viewportFraction: 1);
    _startBannerAutoSlide();
    unawaited(refreshCatalog());
  }

  void _startBannerAutoSlide() {
    _bannerTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      final lifecycle = WidgetsBinding.instance.lifecycleState;
      if ((lifecycle != null && lifecycle != AppLifecycleState.resumed) ||
          Get.currentRoute != '/home' ||
          !bannerPageController.hasClients ||
          bannerPageController.position.isScrollingNotifier.value) {
        return;
      }
      if (banners.length < 2) return;
      final next = (currentBannerIndex.value + 1) % banners.length;
      bannerPageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void onClose() {
    _bannerTimer?.cancel();
    bannerPageController.dispose();
    super.onClose();
  }

  final categories = <Json>[].obs;
  final banners = <Json>[].obs;

  Future<void> refreshCatalog() => _catalogRefresh ??=
      _refreshCatalog().whenComplete(() => _catalogRefresh = null);

  Future<void> _refreshCatalog() async {
    await Future.wait([
      _loadSection(() async {
        final rows = await customerCategories();
        if (!isClosed) categories.assignAll(rows);
      }),
      _loadSection(() async {
        final rows = await customerProducts();
        if (!isClosed) featuredProducts.assignAll(rows);
      }),
      _loadSection(() async {
        final rows =
            records(await customerApi.request('/sliders/getAllSliders'));
        if (isClosed) return;
        banners.assignAll(rows.map((row) => {
              ...row,
              'image': customerApi.previewImage(row['image']),
              'color1': const Color(0xFFD884A7),
              'color2': const Color(0xFFC66D98),
            }));
      }),
      _loadSection(() async {
        final rows = records(await customerApi.request('/offers'));
        if (isClosed) return;
        offers.assignAll(rows.map((row) => {
              ...row,
              'subtitle': field(row, 'code'),
              'discount': field(row, 'discountValue'),
              'icon': Icons.local_offer_outlined,
              'colors': [const Color(0xFFFF6B35), const Color(0xFFE8395A)],
              'route': '/offers',
            }));
      }),
    ]);
  }

  Future<void> _loadSection(Future<void> Function() load) async {
    try {
      await load();
    } catch (error) {
      if (!isClosed) AppToast.errorToast(error.toString());
    }
  }

  void openDrawer() {
    isDrawerOpen.value = true;
  }

  void closeDrawer() {
    isDrawerOpen.value = false;
  }

  final featuredProducts = <Json>[].obs;
  final offers = <Json>[].obs;
  final promos = <Json>[].obs;
  final emergencyMessage = ''.obs;
  final showEmergencyBanner = false.obs;

  List<Map<String, dynamic>> get topProducts =>
      featuredProducts.take(4).toList();

  List<Map<String, dynamic>> get recentViewedProducts =>
      featuredProducts.reversed.take(4).toList();

  List<Map<String, dynamic>> get topRatedProducts {
    final items = List<Map<String, dynamic>>.from(featuredProducts);
    items.sort(
      (a, b) =>
          ((b['rating'] as num?) ?? 0).compareTo((a['rating'] as num?) ?? 0),
    );
    return items.take(4).toList();
  }

  void selectCategory(int index) {
    selectedCategoryIndex.value = index;
    if (index < categories.length) {
      Get.toNamed('/subcategories', arguments: categories[index]['id']);
    }
  }

  Future<void> toggleWishlist(int index) async {
    final product = featuredProducts[index];
    final wishlist = WishlistController.ensureInitialized();
    await wishlist.toggleProduct(product);
    product['isWishlisted'] = wishlist.isWishlisted(field(product, 'id'));
    featuredProducts.refresh();
  }

  void onProductTap(String productId) {
    Get.toNamed('/productDetails', parameters: {'id': productId});
  }

  void onAddToCart(String productId) {
    final productMap = featuredProducts.firstWhereOrNull(
      (item) => item['id'].toString() == productId,
    );

    if (productMap == null) {
      AppToast.errorToast('Product not found');
      return;
    }

    CartController.ensureInitialized().addMapProductToCart(productMap);
    final name = (productMap['name'] ?? 'Product').toString();
    AppToast.successToast('$name added in cart');
  }
}
