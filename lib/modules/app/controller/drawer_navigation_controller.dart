import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../routes/app_pages.dart';
import '../../../storefront/legacy_api.dart';

typedef DrawerDestination = ({
  String label,
  String route,
  IconData icon,
});

class DrawerNavigationController extends GetxController {
  static DrawerNavigationController ensureInitialized() =>
      Get.isRegistered<DrawerNavigationController>()
          ? Get.find<DrawerNavigationController>()
          : Get.put(DrawerNavigationController(), permanent: true);

  final _routes = AppRoutes();
  late final _registered = AppPages().routes.map((page) => page.name).toSet();

  bool get signedIn => customerApi.userId != 0;

  Map<String, List<DrawerDestination>> get sections {
    DrawerDestination page(String label, String route, IconData icon) =>
        (label: label, route: route, icon: icon);

    final r = _routes;
    final account = signedIn;
    final destinations = {
      'Shop': [
        page('Home', r.home, Icons.home_outlined),
        page('Explore Bhabsa', r.newHome, Icons.storefront_outlined),
        page('Categories', r.categories, Icons.category_outlined),
        page('Subcategories', r.subcategories, Icons.account_tree_outlined),
        page('Search', r.search, Icons.search),
        page('Offers & coupons', r.offers, Icons.local_offer_outlined),
        page('Cart', r.cart, Icons.shopping_bag_outlined),
        if (account && customerApi.cartCount > 0)
          page('Checkout', r.checkout, Icons.shopping_cart_checkout),
      ],
      'Account': [
        if (account) ...[
          page('Profile', r.profile, Icons.person_outline),
          page('Wishlist', r.wishlist, Icons.favorite_border),
          page('Notifications', r.notifications, Icons.notifications_none),
          page('Change password', r.changePassword, Icons.lock_outline),
          page('Refer and earn', r.referAndEarn, Icons.group_add_outlined),
          page('Loyalty points', r.loyaltyPoints, Icons.stars_outlined),
        ] else ...[
          page('Sign in', r.login, Icons.login),
          page('Create account', r.signup, Icons.person_add_outlined),
          page('Forgot password', r.forgotPassword, Icons.lock_reset),
        ],
        page('Settings', r.settings, Icons.settings_outlined),
      ],
      if (account)
        'Orders & payments': [
          page('My orders', r.orders, Icons.receipt_long_outlined),
          page('Returns', r.returns, Icons.assignment_return_outlined),
          page('Refund activity', r.bankDetails, Icons.currency_rupee),
          page('Addresses', r.address, Icons.location_on_outlined),
        ],
      'Help & information': [
        page('Payment methods', r.paymentMethods, Icons.credit_card_outlined),
        page('Help & support', r.support, Icons.support_agent),
        page('About us', r.about, Icons.info_outline),
        page('Privacy policy', r.privacy, Icons.privacy_tip_outlined),
        page('Terms & conditions', r.terms, Icons.description_outlined),
      ],
    };
    return destinations.map((label, items) => MapEntry(label,
        items.where((item) => _registered.contains(item.route)).toList()));
  }

  bool isSelected(String route) =>
      Uri.tryParse(Get.currentRoute)?.path == route;

  void open(BuildContext context, String route) {
    final selected = isSelected(route);
    Navigator.of(context).pop();
    if (!selected) Get.toNamed(route);
  }
}
