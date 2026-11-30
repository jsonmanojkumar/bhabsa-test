import 'package:get/get.dart';

import '../../cart/controller/cart_controller.dart';
import '../../coupon/controller/coupon_controller.dart';

class SpecialOffersController extends GetxController {
  late final CouponController coupons = CouponController.ensureInitialized();

  @override
  void onInit() {
    super.onInit();
    coupons.refreshOffers();
  }

  void claimOffer(String code) {
    final cart = CartController.ensureInitialized();
    final applied = coupons.applyCoupon(
      code,
      cartSubtotal: cart.subtotal,
      cartCategories:
          cart.cartItems.map((item) => item.product.category).toSet(),
    );
    if (applied) Get.toNamed('/cart');
  }
}
