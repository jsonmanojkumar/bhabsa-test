import '../../../storefront/legacy_api.dart';
import '../../../storefront/store_api.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../cart/controller/cart_controller.dart';
import '../../wishlist/controller/wishlist_controller.dart';
import '../../../data/models/product_model.dart';
import '../../../shared/widgets/app_toast.dart';
import '../../../shared/demo/demo_account_store.dart';
import '../model/product_information.dart';

class ProductDetailsController extends GetxController {
  final selectedSize = ''.obs;
  final selectedColor = ''.obs;
  final selectedCategory = ''.obs;
  final selectedImageIndex = 0.obs;
  final quantity = 1.obs;
  final isWishlisted = false.obs;
  final PageController imagePageController = PageController();

  final product = <String, dynamic>{}.obs;
  final information = Rxn<ProductInformation>();
  final isLoadingDetails = false.obs;
  final detailsError = RxnString();
  final pincodeController = TextEditingController();
  final checkingDelivery = false.obs;
  final deliveryResult =
      Rxn<({bool? serviceable, DateTime? date, String? error})>();
  int _deliveryRequest = 0;
  Worker? _deliveryAccountWorker;
  int _deliveryAccountId = 0;

  Json? get defaultDeliveryAddress => DemoAccountStore.defaultAddress;

  void _refreshDeliveryAddress() {
    final id = customerApi.userId;
    if (id == _deliveryAccountId) return;
    _deliveryAccountId = id;
    pincodeController.clear();
    clearDeliveryResult();
    if (id != 0) {
      DemoAccountStore.loadAddresses().catchError((Object _) {
        // The manual pincode checker remains available.
      });
    }
  }

  void clearDeliveryResult() {
    _deliveryRequest++;
    checkingDelivery.value = false;
    deliveryResult.value = null;
  }

  Future<void> checkDelivery() async {
    final pincode = pincodeController.text.trim();
    clearDeliveryResult();
    if (!RegExp(r'^\d{6}$').hasMatch(pincode)) {
      deliveryResult.value = (
        serviceable: null,
        date: null,
        error: 'Enter a valid six-digit pincode.'
      );
      return;
    }
    final request = _deliveryRequest;
    checkingDelivery.value = true;
    try {
      final result =
          object(await customerApi.request('/store/delivery/$pincode'));
      if (isClosed || request != _deliveryRequest) return;
      final available = result['serviceable'] as bool?;
      final days = result['deliveryDays'] as int?;
      deliveryResult.value = (
        serviceable: available,
        date: available == true && days != null && days >= 0
            ? _addBusinessDays(DateTime.now(), days)
            : null,
        error: null,
      );
    } catch (_) {
      if (isClosed || request != _deliveryRequest) return;
      deliveryResult.value = (
        serviceable: null,
        date: null,
        error: 'Could not check delivery. Please try again.'
      );
    } finally {
      if (!isClosed && request == _deliveryRequest) {
        checkingDelivery.value = false;
      }
    }
  }

  DateTime _addBusinessDays(DateTime now, int days) {
    if (days == 0) return now;
    final weekend =
        now.weekday > DateTime.friday ? now.weekday - DateTime.friday : 0;
    var offset = days ~/ 5 * 7 - weekend;
    final remainder = days % 5;
    final weekday = now.weekday - weekend;
    offset += remainder + (weekday + remainder > DateTime.friday ? 2 : 0);
    return DateTime(now.year, now.month, now.day + offset);
  }

  int _productId = 0;

  Json? get selectedVariant => records(product['variants']).firstWhereOrNull(
        (row) => row['variantName'] == selectedSize.value,
      );

  @override
  void onInit() {
    super.onInit();
    _deliveryAccountWorker =
        ever(customerApi.account, (_) => _refreshDeliveryAddress());
    _refreshDeliveryAddress();
    final arguments = Get.arguments;
    _productId = integer(Get.parameters['id'] ??
        (arguments is Map ? arguments['id'] : arguments));
    if (_productId > 0 &&
        arguments is Map &&
        integer(arguments['id']) == _productId) {
      if (arguments.containsKey('productName')) {
        _applyApiProduct(object(arguments));
      } else {
        _loadProduct(arguments);
      }
    }
    _fetch(_productId);
  }

  Future<void> retryDetails() => _fetch(_productId);

  Future<void> _fetch(int id) async {
    if (id <= 0 || isLoadingDetails.value) return;
    isLoadingDetails.value = true;
    detailsError.value = null;
    try {
      final response = await customerApi.product(id);
      if (isClosed) return;
      if (integer(response['id']) != id ||
          field(response, 'productName').trim().isEmpty) {
        throw const StoreException('Product details unavailable.');
      }
      _applyApiProduct(response);
      isWishlisted.value =
          WishlistController.ensureInitialized().isWishlisted('$id');
    } catch (_) {
      if (!isClosed) {
        detailsError.value = 'Could not load the latest product details.';
      }
    } finally {
      if (!isClosed) isLoadingDetails.value = false;
    }
  }

  void _applyApiProduct(Json response) {
    final details = ProductInformation(response);
    final row = catalogProduct(response);
    final categories = product['categories'] as List?;
    _loadProduct({
      ...row,
      if (categories != null && categories.isNotEmpty) 'categories': categories,
      'description': details.description,
      'delivery': details.deliverySummary,
      'ratingBreakdown': _reviewBreakdown(row['reviews']),
    });
    information.value = details;
    if (details.maxOrderQuantity > 0 &&
        quantity.value > details.maxOrderQuantity) {
      quantity.value = details.maxOrderQuantity;
    }
    final sizes = row['sizes'] as List;
    if (!sizes.contains(selectedSize.value)) {
      selectedSize.value = sizes.firstOrNull?.toString() ?? '';
    }
    final images = product['images'] as List;
    if (selectedImageIndex.value >= images.length) {
      selectedImageIndex.value = 0;
      if (imagePageController.hasClients) imagePageController.jumpToPage(0);
    }
  }

  Map<String, int> _reviewBreakdown(Object? reviews) {
    final counts = <String, int>{};
    var total = 0;
    for (final review in records(reviews)) {
      final rating = integer(review['rating']);
      if (rating < 1 || rating > 5) continue;
      counts.update('$rating', (count) => count + 1, ifAbsent: () => 1);
      total++;
    }
    return counts
        .map((star, count) => MapEntry(star, (count * 100 / total).round()));
  }

  void _loadProduct(Map arguments) {
    double parsePrice(dynamic value, [double fallback = 0]) {
      if (value is num) return value.toDouble();
      return double.tryParse(
            (value ?? '').toString().replaceAll(RegExp(r'[^0-9.]'), ''),
          ) ??
          fallback;
    }

    List<dynamic> asList(dynamic value) =>
        value is List ? List<dynamic>.from(value) : <dynamic>[];

    final price = parsePrice(arguments['price']);
    final originalPrice =
        parsePrice(arguments['originalPrice'] ?? arguments['oldPrice'], price);
    final image = arguments['image']?.toString() ?? '';
    final rawImages = asList(arguments['images']);
    final images = rawImages.isNotEmpty
        ? rawImages
        : image.isNotEmpty
            ? <dynamic>[image]
            : asList(product['images']);
    final rawCategories = asList(arguments['categories']);
    final categories = rawCategories.isNotEmpty
        ? rawCategories
        : <dynamic>[arguments['category']?.toString() ?? 'General'];
    final stock = arguments['stock'];
    final certificationValue =
        arguments['sellerCertified'] ?? arguments['isSellerCertified'];
    final bestSellerValue =
        arguments['isBestSeller'] ?? arguments['bestSeller'];

    product.addAll({
      'id': (arguments['id'] ?? _productId).toString(),
      'name': arguments['name']?.toString() ?? '',
      'brand': arguments['brand']?.toString() ??
          arguments['seller']?.toString() ??
          product['brand'] ??
          'Store',
      'categories': categories,
      'price': price,
      'originalPrice': originalPrice,
      'rating': parsePrice(arguments['rating']),
      'reviewCount': (arguments['reviewCount'] as num?)?.toInt() ?? 0,
      'ratingBreakdown': arguments['ratingBreakdown'] is Map
          ? arguments['ratingBreakdown']
          : <String, int>{},
      'description': arguments['description']?.toString() ??
          'Product details are available from the seller.',
      'images': images,
      'sizes': asList(arguments['sizes']),
      'variants': asList(arguments['variants']),
      'colors': asList(arguments['colors']),
      'delivery': arguments['delivery']?.toString() ?? '',
      'seller': arguments['seller']?.toString() ?? '',
      'sellerCertified': certificationValue is bool ? certificationValue : null,
      'isBestSeller': bestSellerValue == true,
      'sellerCertificates': asList(
        arguments['sellerCertificates'] ?? product['sellerCertificates'],
      ),
      'stock': integer(stock),
      'inStock':
          arguments['inStock'] as bool? ?? ((stock as num?)?.toInt() ?? 1) > 0,
      'features': asList(arguments['features']),
      'benefits': asList(arguments['benefits']),
      'howToUse': asList(arguments['howToUse']),
      'ingredients': asList(arguments['ingredients']),
      'warnings': asList(arguments['warnings']),
      'relatedProducts': asList(arguments['relatedProducts']),
      'reviews': asList(arguments['reviews']),
    });
  }

  @override
  void onClose() {
    _deliveryAccountWorker?.dispose();
    pincodeController.dispose();
    imagePageController.dispose();
    super.onClose();
  }

  void selectImage(int index) {
    selectedImageIndex.value = index;
    imagePageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    );
  }

  int get quantityLimit {
    final configuredLimit = information.value?.maxOrderQuantity ?? 0;
    return configuredLimit > 0 ? configuredLimit : 10;
  }

  void increaseQty() {
    if (quantity.value < quantityLimit) quantity.value++;
  }

  void decreaseQty() {
    if (quantity.value > 1) quantity.value--;
  }

  Future<bool> addToCart() async {
    final colors = (product['colors'] as List?) ?? const [];
    if (colors.isNotEmpty && selectedColor.isEmpty) {
      AppToast.errorToast('Please select a color');
      return false;
    }

    if (product['inStock'] == false) {
      AppToast.errorToast('This product is out of stock');
      return false;
    }

    final variant = selectedVariant;
    if (records(product['variants']).isNotEmpty && variant == null) {
      AppToast.errorToast('Please select a product option');
      return false;
    }

    final productData = product;
    final price = double.tryParse('${variant?['price']}') ??
        (productData['price'] as num?)?.toDouble() ??
        0;
    final originalPrice =
        (productData['originalPrice'] as num?)?.toDouble() ?? price;

    final cartProduct = Product(
      id: (productData['id'] ?? DateTime.now().toString()).toString(),
      name: (productData['name'] ?? 'Product').toString(),
      description:
          (productData['description'] ?? 'Product description').toString(),
      price: price,
      originalPrice: originalPrice,
      rating: (productData['rating'] as num?)?.toDouble() ?? 4.2,
      reviewCount: (productData['reviewCount'] as num?)?.toInt() ?? 0,
      image: ((productData['images'] as List?)?.isNotEmpty ?? false)
          ? (productData['images'] as List).first.toString()
          : '',
      images: ((productData['images'] as List?) ?? const <dynamic>[])
          .map((e) => e.toString())
          .toList(),
      category: selectedCategory.value,
      subCategory: selectedCategory.value,
      stock: integer(productData['stock']),
      sizes: ((productData['sizes'] as List?) ?? const <dynamic>[])
          .map((e) => e.toString())
          .toList(),
      colors: ((productData['colors'] as List?) ?? const <dynamic>[])
          .map((e) => e.toString())
          .toList(),
    );

    return CartController.ensureInitialized().addToCart(
      cartProduct,
      variantId: int.tryParse('${variant?['id']}'),
      size: selectedSize.value,
      color: selectedColor.value,
      quantity: quantity.value,
    );
  }

  Future<void> toggleWishlist() async {
    final wishlist = WishlistController.ensureInitialized();
    await wishlist.toggleProduct(Map<String, dynamic>.from(product));
    isWishlisted.value = wishlist.isWishlisted(product['id'].toString());
  }

  Future<void> buyNow() async {
    if (!await addToCart()) return;
    if (customerApi.userId == 0) {
      Get.toNamed('/login', arguments: {'continueToCheckout': true});
    } else {
      Get.toNamed('/checkout');
    }
  }
}
