import 'dart:async';
import 'dart:convert';

import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../data/models/cart_model.dart';
import '../../../data/models/product_model.dart';
import '../../../shared/widgets/app_toast.dart';
import '../../../storefront/legacy_api.dart';
import '../../../storefront/store_api.dart';

class CartController extends GetxController {
  static CartController ensureInitialized() =>
      Get.isRegistered<CartController>()
          ? Get.find<CartController>()
          : Get.put(CartController(), permanent: true);

  final cartItems = <CartItem>[].obs;
  final appliedCoupon = Rxn<String>();
  final quote = Rxn<Json>();
  static const _productCacheLimit = 64;
  final _productCache = <int, Json>{};
  static const _guestCartKey = 'bhabsa_guest_cart_v1';
  final _guestCart = <Json>[];
  late final Future<void> _guestReady;
  Worker? _accountWorker;
  Worker? _worker;
  int _revision = 0;
  bool _saving = false;

  @override
  void onInit() {
    super.onInit();
    _guestReady = _restoreGuestCart();
    _accountWorker = ever(customerApi.account, (_) {
      unawaited(_loadItems(customerApi.cart.value));
    });
    _worker = ever(customerApi.cart, _loadItems);
    unawaited(_loadItems(customerApi.cart.value));
  }

  Future<void> _loadItems(Json? cart) async {
    final revision = ++_revision;
    quote.value = null;
    if (customerApi.userId == 0) {
      await _guestReady;
      if (!isClosed && revision == _revision && customerApi.userId == 0) {
        _showGuestCart();
      }
      return;
    }
    if (cart == null) {
      cartItems.clear();
      return;
    }
    final rows = records(cart['items']);
    final items = await Future.wait(rows.map((row) async {
      final id = integer(row['productId']);
      Json product;
      try {
        product = _productCache.remove(id) ??
            catalogProduct(await customerApi.product(id));
        if (!isClosed) {
          _productCache[id] = product;
          if (_productCache.length > _productCacheLimit) {
            _productCache.remove(_productCache.keys.first);
          }
        }
      } on StoreException {
        product = {
          'id': '$id',
          'name': 'Unavailable product',
          'price': row['priceSnapshot']
        };
      }
      final variant = records(product['variants']).firstWhereOrNull(
        (item) => item['id']?.toString() == row['variantId']?.toString(),
      );
      return CartItem(
        id: field(row, 'cartItemId'),
        product: _toProduct(
            {...product, 'price': variant?['price'] ?? product['price']}),
        quantity: integer(row['quantity']),
        selectedSize: variant == null ? '' : field(variant, 'variantName'),
        selectedColor: '',
      );
    }));
    if (!isClosed && revision == _revision) {
      cartItems.assignAll(items);
      update();
    }
  }

  Future<void> _restoreGuestCart() async {
    final preferences = await SharedPreferences.getInstance();
    final value = preferences.getString(_guestCartKey);
    if (value == null) return;
    try {
      _guestCart.addAll(records(jsonDecode(value)));
    } on FormatException {
      await preferences.remove(_guestCartKey);
    }
  }

  Future<void> _saveGuestCart(List<Json> lines) async {
    final preferences = await SharedPreferences.getInstance();
    if (!await preferences.setString(_guestCartKey, jsonEncode(lines))) {
      throw const StoreException('Could not save the local cart.');
    }
    _guestCart
      ..clear()
      ..addAll(lines);
    if (!isClosed && customerApi.userId == 0) _showGuestCart();
  }

  void _showGuestCart() {
    cartItems.assignAll(_guestCart.map((line) => CartItem(
          id: field(line, 'key'),
          product: _toProduct(object(line['product'])),
          quantity: integer(line['quantity']),
          selectedSize: field(line, 'size'),
          selectedColor: field(line, 'color'),
        )));
    update();
  }

  Future<void> _addGuestProduct(Product product, int? variantId, String size,
      String color, int quantity) async {
    await _guestReady;
    final key = jsonEncode([product.id, variantId, size, color]);
    final current = _guestCart.firstWhereOrNull((line) => line['key'] == key);
    await _saveGuestCart([
      ..._guestCart.where((line) => line['key'] != key),
      {
        'key': key,
        'variantId': variantId,
        'size': size,
        'color': color,
        'quantity': integer(current?['quantity']) + quantity,
        'product': {
          'id': product.id,
          'name': product.name,
          'image': product.image,
          'price': product.price,
          'originalPrice': product.originalPrice,
          'stock': product.stock,
        },
      },
    ]);
  }

  Future<void> syncGuestCart() async {
    if (customerApi.userId == 0 || _saving) return;
    _saving = true;
    final account = customerApi.userId;
    try {
      await _guestReady;
      if (_guestCart.isEmpty) return;
      await customerApi.loadCart();
      for (final line in _guestCart.toList()) {
        if (customerApi.userId != account) return;
        final id = integer(object(line['product'])['id']);
        final variant = line['variantId'] as int?;
        await _addToAccount(id, variant, integer(line['quantity']));
        if (customerApi.userId != account) return;
        await _saveGuestCart(_guestCart.where((item) => item != line).toList());
      }
    } finally {
      _saving = false;
    }
  }

  Future<void> _addToAccount(int id, int? variantId, int quantity) async {
    final line = records(customerApi.cart.value?['items']).firstWhereOrNull(
      (row) =>
          integer(row['productId']) == id &&
          (row['variantId'] == null ? null : integer(row['variantId'])) ==
              variantId,
    );
    await customerApi.setQuantity(
        id, variantId, integer(line?['quantity']) + quantity);
  }

  Product _toProduct(Json row) => Product(
        id: field(row, 'id'),
        name: field(row, 'name'),
        description: field(row, 'description'),
        price: amount(row['price']),
        originalPrice: amount(row['originalPrice'] ?? row['price']),
        rating: amount(row['rating']),
        reviewCount: integer(row['reviewCount']),
        image: field(row, 'image'),
        images:
            (row['images'] as List? ?? []).map((value) => '$value').toList(),
        category: field(row, 'category'),
        subCategory: field(row, 'subCategory'),
        stock: integer(row['stock']),
        sizes: const [],
        colors: const [],
      );

  Future<bool> addToCart(Product product,
      {String size = '',
      String color = '',
      int quantity = 1,
      int? variantId}) async {
    if (quantity < 1 || _saving) return false;
    final id = integer(product.id);
    if (id <= 0) return false;
    _saving = true;
    try {
      if (customerApi.userId == 0) {
        await _addGuestProduct(product, variantId, size, color, quantity);
      } else {
        await customerApi.loadCart();
        await _addToAccount(id, variantId, quantity);
      }
      AppToast.successToast('${product.name} added to cart');
      return true;
    } catch (error) {
      AppToast.errorToast(error.toString());
      return false;
    } finally {
      _saving = false;
    }
  }

  Future<void> addMapProductToCart(Json row, {int quantity = 1}) async {
    if (records(row['variants']).isNotEmpty && row['variantId'] == null) {
      Get.toNamed('/productDetails',
          arguments: row, parameters: {'id': field(row, 'id')});
      return;
    }
    await addToCart(_toProduct(row),
        quantity: quantity,
        variantId: row['variantId'] == null ? null : integer(row['variantId']));
  }

  Future<void> removeFromCart(String itemId) => updateQuantity(itemId, 0);

  Future<void> updateQuantity(String itemId, int quantity) async {
    if (_saving) return;
    if (customerApi.userId == 0) {
      _saving = true;
      try {
        await _guestReady;
        await _saveGuestCart([
          for (final line in _guestCart)
            if (line['key'] != itemId)
              line
            else if (quantity > 0)
              {...line, 'quantity': quantity},
        ]);
      } catch (error) {
        AppToast.errorToast(error.toString());
      } finally {
        _saving = false;
      }
      return;
    }
    final row = records(customerApi.cart.value?['items']).firstWhereOrNull(
      (row) => field(row, 'cartItemId') == itemId,
    );
    if (row == null) return;
    _saving = true;
    try {
      await customerApi.setQuantity(
          integer(row['productId']),
          row['variantId'] == null ? null : integer(row['variantId']),
          quantity);
    } catch (error) {
      AppToast.errorToast(error.toString());
    } finally {
      _saving = false;
    }
  }

  void applyCoupon(String code) {
    appliedCoupon.value = code;
    quote.value = null;
    update();
  }

  double get couponDiscount => amount(quote.value?['discountAmount']);
  double get subtotal => quote.value == null
      ? cartItems.fold(0, (sum, item) => sum + item.subtotal)
      : amount(quote.value?['subtotal']);
  double get productSavings => 0;
  double get totalSavings => couponDiscount;
  double get discountedSubtotal => subtotal - couponDiscount;
  double get shippingCharge => amount(quote.value?['shippingCharge']);
  double get tax => amount(quote.value?['taxAmount']);
  double get total =>
      quote.value == null ? subtotal : amount(quote.value?['totalAmount']);
  int get itemCount => cartItems.fold(0, (sum, item) => sum + item.quantity);

  @override
  void onClose() {
    _productCache.clear();
    _worker?.dispose();
    _accountWorker?.dispose();
    super.onClose();
  }
}
