import '../../../storefront/legacy_api.dart';
import '../../../storefront/store_api.dart';
import 'package:get/get.dart';

import '../../../shared/style/app_colors.dart';
import '../../../shared/widgets/app_toast.dart';

class CouponController extends GetxController {
  static CouponController ensureInitialized() {
    if (Get.isRegistered<CouponController>()) {
      return Get.find<CouponController>();
    }
    return Get.put(CouponController());
  }

  final RxString appliedCouponCode = ''.obs;

  final coupons = <Json>[].obs;
  final loadingOffers = false.obs;
  final offersError = RxnString();
  Future<void>? _pendingLoad;

  @override
  void onInit() {
    super.onInit();
    refreshOffers();
  }

  Future<void> refreshOffers() =>
      _pendingLoad ??= _load().whenComplete(() => _pendingLoad = null);

  Future<void> _load() async {
    loadingOffers.value = true;
    offersError.value = null;
    try {
      final rows = records(await customerApi.request('/offers'));
      if (isClosed) return;
      coupons.assignAll(rows.map((row) {
        final minimum = amount(row['minimumOrder']);
        final pct =
            field(row, 'discountType').toLowerCase().contains('percent');
        return {
          ...row,
          'code': field(row, 'code').toUpperCase(),
          'discount': pct
              ? "${row['discountValue']}% OFF"
              : "₹${row['discountValue']} OFF",
          'description': field(row, 'title'),
          'unlock': minimum > 0 ? 'Minimum order ₹$minimum' : '',
          'minimumSubtotal': minimum,
          'categories': <String>[],
          'expiryDate': DateTime.tryParse(field(row, 'expiresAt')),
          'terms': 'T&Cs Apply',
          'gradientColors': [AppColors.gradientStart, AppColors.gradientEnd],
        };
      }));
    } catch (_) {
      if (!isClosed) offersError.value = 'Could not load offers.';
    } finally {
      if (!isClosed) loadingOffers.value = false;
    }
  }

  bool isExpired(Map<String, dynamic> coupon) {
    final date = coupon['expiryDate'];
    if (date is DateTime) return date.isBefore(DateTime.now());
    return false;
  }

  String expiryLabel(Map<String, dynamic> coupon) {
    final date = coupon['expiryDate'];
    if (date is! DateTime) return '';
    final now = DateTime.now();
    if (date.isBefore(now)) return 'Expired';
    final diff = date.difference(now);
    if (diff.inDays == 0) return 'Expires today';
    if (diff.inDays == 1) return 'Expires tomorrow';
    return 'Expires in ${diff.inDays} days';
  }

  bool applyCoupon(
    String code, {
    double cartSubtotal = 0,
    Iterable<String> cartCategories = const <String>[],
  }) {
    final normalizedCode = code.trim().toUpperCase();
    final coupon = coupons.firstWhereOrNull(
      (item) => item['code'] == normalizedCode,
    );
    if (coupon == null) {
      AppToast.errorToast('That coupon code is not valid.');
      return false;
    }
    if (isExpired(coupon)) {
      AppToast.errorToast('This coupon has expired.');
      return false;
    }
    final minimumSubtotal =
        (coupon['minimumSubtotal'] as num?)?.toDouble() ?? 0;
    if (cartSubtotal < minimumSubtotal) {
      AppToast.errorToast(
        'Add items worth ₹${minimumSubtotal.toStringAsFixed(0)} to use this coupon.',
      );
      return false;
    }
    final requiredCategories =
        (coupon['categories'] as List?)?.cast<String>() ?? const <String>[];
    if (requiredCategories.isNotEmpty &&
        !cartCategories.any(
          (category) => requiredCategories.any(
            (required) => required.toLowerCase() == category.toLowerCase(),
          ),
        )) {
      AppToast.errorToast(
        'This coupon is not valid for the products in your cart.',
      );
      return false;
    }
    appliedCouponCode.value = normalizedCode;
    AppToast.successToast('Coupon "$normalizedCode" applied successfully!');
    return true;
  }

  Map<String, dynamic>? detailsFor(String code) => coupons.firstWhereOrNull(
        (coupon) => coupon['code'] == code,
      );

  void removeCoupon() {
    final code = appliedCouponCode.value;
    appliedCouponCode.value = '';
    AppToast.successToast('Coupon "$code" removed.');
  }

  String getTerms(String code) {
    return '• Coupon "$code" is valid for a limited period only.\n'
        '• Applicable on select products only.\n'
        '• Cannot be combined with any other offer.\n'
        '• Minimum cart value may be required.\n'
        '• Discount excludes taxes and delivery charges.\n'
        '• Non-transferable and non-refundable.\n'
        '• Management reserves the right to modify or withdraw the offer at any time.\n'
        '• For queries, contact customer support.';
  }
}
