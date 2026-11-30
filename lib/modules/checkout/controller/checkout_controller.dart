import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../shared/demo/demo_account_store.dart';
import '../../../storefront/legacy_api.dart';
import '../../../storefront/store_api.dart';
import '../../cart/controller/cart_controller.dart';
import '../../coupon/controller/coupon_controller.dart';
import '../../payment/model/payment_preferences.dart';

class CheckoutController extends GetxController {
  final activeStep = 0.obs;
  final selectedAddressId = ''.obs;
  final selectedBillingAddressId = ''.obs;
  final useDeliveryAddressForBilling = true.obs;
  final selectedPaymentMethod = 'COD'.obs;
  final addresses = DemoAccountStore.addresses;
  final paymentMethods = [
    {'id': 'COD', 'name': 'Cash on delivery', 'icon': 'payment'},
  ].obs;
  final busy = false.obs;
  final razorpayTestMode = false.obs;
  final savedDefault = ''.obs;
  final savedUpiId = ''.obs;
  final savingDefault = false.obs;
  late final String? _requestedMethod;

  bool get paysOnline => selectedPaymentMethod.value != 'COD';

  @override
  void onInit() {
    super.onInit();
    final arguments = Get.arguments;
    final method = arguments is Map ? arguments['paymentMethod'] : null;
    _requestedMethod =
        method is String && cardPaymentMethods.contains(method) ? method : null;
    _loadAddresses();
  }

  Future<void> _loadAddresses() async {
    try {
      if (await DemoAccountStore.restoreSession() == null) {
        Get.toNamed('/login');
        return;
      }
      await DemoAccountStore.loadAddresses();
      await refreshPaymentMethods(
          useDefault: true, requestedMethod: _requestedMethod);
      if (addresses.isEmpty || isClosed) return;
      final address = addresses.firstWhere((row) => row['isDefault'] == true,
          orElse: () => addresses.first);
      selectedAddressId.value = field(address, 'id');
      selectedBillingAddressId.value = selectedAddressId.value;
    } catch (error) {
      Get.snackbar('Unable to load addresses', error.toString());
    }
  }

  Future<void> refreshPaymentMethods({
    bool useDefault = false,
    String? requestedMethod,
  }) async {
    final previousSelection = selectedPaymentMethod.value;
    try {
      final rows = records(await customerApi.request('/orders/payment-methods',
          authenticated: true));
      if (isClosed || rows.isEmpty) return;
      final online = rows.firstWhereOrNull((row) => row['id'] == 'RAZORPAY');
      razorpayTestMode.value = online?['testMode'] == true;
      final options = [
        for (final row in rows)
          if (row['id'] != 'RAZORPAY')
            {
              'id': field(row, 'id'),
              'name': field(row, 'name'),
              'icon': 'payment'
            },
        if (online != null)
          for (final id in ['CREDIT_CARD', 'DEBIT_CARD', 'UPI', 'RAZORPAY'])
            {
              'id': id,
              'name': paymentLabels[id]!,
              'icon': id == 'UPI' ? 'upi' : 'credit_card'
            },
      ];
      paymentMethods.assignAll(options);
      Json preferences = {};
      try {
        preferences = await loadPaymentPreferences();
      } catch (_) {
        // Available methods can still be used without a saved preference.
      }
      if (isClosed) return;
      savedDefault.value = field(preferences, 'paymentDefault');
      savedUpiId.value = field(preferences, 'upiId');
      final candidate =
          useDefault && previousSelection == selectedPaymentMethod.value
              ? requestedMethod ?? savedDefault.value
              : selectedPaymentMethod.value;
      if (options.any((option) => option['id'] == candidate)) {
        selectedPaymentMethod.value = candidate;
      } else {
        selectedPaymentMethod.value = online == null ? 'COD' : 'RAZORPAY';
      }
    } catch (_) {
      // Keep the last confirmed choices, which initially contain cash on delivery.
    }
  }

  Future<void> setDefaultPayment() async {
    if (savingDefault.value) return;
    final selected = selectedPaymentMethod.value;
    savingDefault.value = true;
    try {
      final preferences = await savePaymentPreferences(selected);
      if (!isClosed) savedDefault.value = field(preferences, 'paymentDefault');
    } catch (error) {
      if (!isClosed) Get.snackbar('Could not save default', error.toString());
    } finally {
      if (!isClosed) savingDefault.value = false;
    }
  }

  Json _checkoutInput() {
    final code = Get.isRegistered<CouponController>()
        ? Get.find<CouponController>().appliedCouponCode.value
        : CartController.ensureInitialized().appliedCoupon.value;
    return {
      'paymentMethod': paysOnline ? 'RAZORPAY' : 'COD',
      'shippingAddress': integer(selectedAddressId.value),
      if (!useDeliveryAddressForBilling.value)
        'billingAddress': integer(selectedBillingAddressId.value),
      if (code != null && code.isNotEmpty) 'couponCode': code,
    };
  }

  Future<void> continueToNextStep() async {
    if (busy.value) return;
    if (selectedAddressId.value.isEmpty ||
        (!useDeliveryAddressForBilling.value &&
            selectedBillingAddressId.value.isEmpty)) {
      Get.snackbar(
          'Address required', 'Select a delivery and billing address.');
      return;
    }
    if (activeStep.value == 1) {
      busy.value = true;
      try {
        await _quote();
      } catch (error) {
        Get.snackbar('Unable to quote order', error.toString());
        return;
      } finally {
        busy.value = false;
      }
    }
    if (!isClosed && activeStep.value < 3) activeStep.value++;
  }

  Future<Json> _quote() async {
    await CartController.ensureInitialized().syncGuestCart();
    final result = object(await customerApi.request('/orders/cart/quote',
        method: 'POST', authenticated: true, body: _checkoutInput()));
    CartController.ensureInitialized().quote.value = result;
    return result;
  }

  void goToPreviousStep() {
    if (!busy.value && activeStep.value > 0) activeStep.value--;
  }

  Future<void> initiatePayment() async {
    if (busy.value || selectedAddressId.value.isEmpty) return;
    busy.value = true;
    try {
      final cart = CartController.ensureInitialized();
      final quote = cart.quote.value ?? await _quote();
      final online = paysOnline;
      final method = selectedPaymentMethod.value;
      final row = object(await customerApi.request('/orders/cart/checkout',
          method: 'POST',
          authenticated: true,
          body: {
            ..._checkoutInput(),
            'quoteId': quote['quoteId'],
          }));
      final order = customerOrder(row);
      DemoAccountStore.orders.insert(0, order);
      customerApi.cart.value = null;
      cart.quote.value = null;
      if (!isClosed) {
        final id = order['id'].toString();
        final paymentUrl = online ? await _createPaymentLink(id, method) : null;
        if (isClosed) return;
        Get.offNamed('/orderConfirmation', parameters: {'id': id});
        if (paymentUrl != null) {
          await _openPaymentLink(paymentUrl);
        } else if (online) {
          Get.snackbar('Order placed',
              'Open Razorpay from your order to complete payment.');
        }
      }
    } catch (error) {
      CartController.ensureInitialized().quote.value = null;
      Get.snackbar('Unable to place order', error.toString());
    } finally {
      busy.value = false;
    }
  }

  Future<Uri?> _createPaymentLink(String id, String method) async {
    final channel = cardPaymentMethods.contains(method)
        ? 'card'
        : method == 'UPI'
            ? 'upi'
            : null;
    try {
      final result = object(await customerApi.request(
          '/orders/$id/payment-link',
          method: 'POST',
          body: channel == null ? null : {'channel': channel},
          authenticated: true));
      final url = Uri.tryParse(field(result, 'url'));
      if (url?.scheme == 'https' &&
          (url!.host == 'rzp.io' ||
              url.host == 'razorpay.com' ||
              url.host.endsWith('.razorpay.com'))) {
        return url;
      }
    } catch (_) {
      // The saved order can retry payment from its confirmation page.
    }
    return null;
  }

  Future<void> _openPaymentLink(Uri url) async {
    try {
      if (await launchUrl(url,
          mode: LaunchMode.externalApplication, webOnlyWindowName: '_self')) {
        return;
      }
    } catch (_) {
      // The confirmation page keeps the payment action available.
    }
    Get.snackbar(
        'Order placed', 'Open Razorpay from your order to complete payment.');
  }
}
