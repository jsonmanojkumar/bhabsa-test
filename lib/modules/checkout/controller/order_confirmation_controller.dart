import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../shared/demo/demo_account_store.dart';
import '../../../storefront/legacy_api.dart';
import '../../../storefront/store_api.dart';

class OrderConfirmationController extends GetxController
    with WidgetsBindingObserver {
  final Rxn<Map<String, dynamic>> order = Rxn<Map<String, dynamic>>();
  final loadingOrder = false.obs;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    final arguments = Get.arguments;
    final id = Get.parameters['id'] ??
        (arguments is Map ? arguments['orderId'] : arguments)?.toString();
    if (id != null) loadOrder(id);
  }

  Future<void> loadOrder(String id) async {
    loadingOrder.value = true;
    order.value = DemoAccountStore.orders.firstWhereOrNull(
      (candidate) => candidate['id']?.toString() == id,
    );
    try {
      final result = await DemoAccountStore.loadOrder(id);
      if (!isClosed) {
        order.value = result;
        if (_paymentPending) updatePayment(createLink: false, quiet: true);
      }
    } catch (error) {
      if (!isClosed) Get.snackbar('Unable to load order', error.toString());
    } finally {
      if (!isClosed) loadingOrder.value = false;
    }
  }

  bool get _paymentPending =>
      order.value?['paymentMethod'] == 'RAZORPAY' &&
      order.value?['paymentStatus'] != 'Paid' &&
      order.value?['status'] != 'Cancelled';

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _paymentPending) {
      updatePayment(createLink: false, quiet: true);
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  final paymentBusy = false.obs;
  final paymentUrl = Rxn<Uri>();
  final paymentMessage = RxnString();

  Future<void> updatePayment(
      {required bool createLink, bool quiet = false}) async {
    final id = order.value?['id'];
    if (id == null || paymentBusy.value) return;
    paymentBusy.value = true;
    paymentMessage.value = null;
    try {
      final endpoint = createLink ? 'payment-link' : 'verify-payment';
      final result = object(await customerApi.request('/orders/$id/$endpoint',
          method: 'POST', authenticated: true));
      if (isClosed) return;
      final status = result['status'];
      final url = Uri.tryParse(result['url']?.toString() ?? '');
      paymentUrl.value = url?.scheme == 'https' ? url : null;
      if (status == 'Paid') {
        await loadOrder(id.toString());
      } else if (status == 'expired' || status == 'cancelled') {
        paymentMessage.value =
            'This payment link has closed. Cancel the order to release the items, then order again.';
      } else if (!createLink && !quiet) {
        paymentMessage.value = 'Payment has not been confirmed yet.';
      }
    } catch (error) {
      if (!isClosed && !quiet) paymentMessage.value = error.toString();
    } finally {
      if (!isClosed) paymentBusy.value = false;
    }
  }

  Map<String, dynamic>? deliveryAddressFor(Map<String, dynamic> order) {
    final shipping = order['shippingAddress'];
    if (shipping is Map<String, dynamic>) return shipping;
    final addressId = order['addressId']?.toString();
    for (final address in DemoAccountStore.addresses) {
      if (address['id']?.toString() == addressId) return address;
    }
    return null;
  }

  List<Map<String, dynamic>> itemsFor(Map<String, dynamic> order) {
    final lines = order['lines'];
    if (lines is! List) return const [];
    return lines.whereType<Map<String, dynamic>>().toList();
  }

  double amountFor(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  String formattedDate(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return 'Date unavailable';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String estimatedDeliveryFor(dynamic value) {
    final orderDate =
        DateTime.tryParse(value?.toString() ?? '') ?? DateTime.now();
    final start = orderDate.add(const Duration(days: 5));
    final end = orderDate.add(const Duration(days: 7));
    return '${formattedDate(start.toIso8601String())} - ${formattedDate(end.toIso8601String())}';
  }

  String paymentMethodLabel(dynamic value) {
    final method = value?.toString().trim() ?? '';
    if (method.isEmpty) return 'Payment method unavailable';
    return method.toUpperCase() == 'COD' ? 'Cash on delivery' : method;
  }
}
