import 'package:get/get.dart';

import '../../../storefront/legacy_api.dart';
import '../../../storefront/store_api.dart';

class WishlistController extends GetxController {
  static WishlistController ensureInitialized() =>
      Get.isRegistered<WishlistController>()
          ? Get.find<WishlistController>()
          : Get.put(WishlistController(), permanent: true);

  final wishlistItems = <Json>[].obs;
  final loading = true.obs;
  final loadError = RxnString();
  final busy = <String>{}.obs;
  int _loadRevision = 0;
  Worker? _worker;

  @override
  void onInit() {
    super.onInit();
    _worker = ever(customerApi.account, (_) {
      wishlistItems.clear();
      load();
    });
    load();
  }

  Future<void> load() async {
    final revision = ++_loadRevision;
    final userId = customerApi.userId;
    loadError.value = null;
    if (userId == 0) {
      wishlistItems.clear();
      loading.value = false;
      return;
    }
    loading.value = true;
    try {
      final saved = records(
          await customerApi.request('/wishlist/mine', authenticated: true));
      final rows = await Future.wait(saved.map((row) async {
        final id = integer(row['productId']);
        try {
          return {
            ...catalogProduct(await customerApi.product(id)),
            'wishlistId': row['id']
          };
        } on StoreException {
          return <String, dynamic>{
            'id': '$id',
            'wishlistId': row['id'],
            'name': 'Unavailable product'
          };
        }
      }));
      if (!isClosed && revision == _loadRevision) {
        wishlistItems.assignAll(rows);
      }
    } catch (_) {
      if (!isClosed && revision == _loadRevision) {
        loadError.value = 'Unable to load wishlist.';
      }
    } finally {
      if (!isClosed && revision == _loadRevision) loading.value = false;
    }
  }

  bool isWishlisted(String productId) =>
      wishlistItems.any((row) => row['id'] == productId);

  Future<void> toggleProduct(Json product) async {
    final id = field(product, 'id');
    if (integer(id) == 0) return;
    if (customerApi.userId == 0) {
      Get.toNamed('/login');
      return;
    }
    if (isWishlisted(id)) {
      await removeFromWishlist(id);
      return;
    }
    try {
      await customerApi.request('/wishlist',
          method: 'POST',
          authenticated: true,
          body: {'userId': customerApi.userId, 'productId': integer(id)});
      await load();
    } catch (error) {
      Get.snackbar('Unable to save wishlist', error.toString());
    }
  }

  Future<void> removeFromWishlist(String productId) async {
    final row = wishlistItems.firstWhereOrNull((row) => row['id'] == productId);
    if (row == null || !busy.add(productId)) return;
    try {
      await customerApi.request('/wishlist/delete/${row['wishlistId']}',
          method: 'POST', authenticated: true);
      await load();
    } catch (error) {
      Get.snackbar('Unable to remove item', error.toString());
    } finally {
      busy.remove(productId);
    }
  }

  Future<void> moveToCart(Json item, {int? variantId}) async {
    final userId = customerApi.userId;
    final productId = field(item, 'id');
    final wishlistId = integer(item['wishlistId']);
    if (userId == 0 || wishlistId <= 0 || !busy.add(productId)) return;
    try {
      await customerApi.moveWishlistItem(wishlistId, variantId);
      if (!isClosed && customerApi.userId == userId) {
        wishlistItems
            .removeWhere((row) => integer(row['wishlistId']) == wishlistId);
        await load();
        if (!isClosed && customerApi.userId == userId) {
          Get.snackbar('Moved to cart', field(item, 'name'));
        }
      }
    } catch (error) {
      if (!isClosed && customerApi.userId == userId) {
        Get.snackbar('Unable to move item', error.toString());
      }
    } finally {
      busy.remove(productId);
    }
  }

  @override
  void onClose() {
    _worker?.dispose();
    super.onClose();
  }
}
