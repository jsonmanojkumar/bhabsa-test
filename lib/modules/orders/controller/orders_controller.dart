import 'package:get/get.dart';

import '../../../shared/demo/demo_account_store.dart';

class OrdersController extends GetxController {
  final RxList<Map<String, dynamic>> orders = DemoAccountStore.orders;
  final selectedStatus = 'All'.obs;
  final loading = false.obs;
  final error = RxnString();

  @override
  void onInit() {
    super.onInit();
    refreshOrders();
  }

  Future<void> refreshOrders() async {
    if (loading.value) return;
    loading.value = true;
    error.value = null;
    try {
      await DemoAccountStore.loadOrders();
    } catch (_) {
      if (!isClosed) {
        error.value = 'Could not load orders. Use Refresh to try again.';
      }
    } finally {
      if (!isClosed) loading.value = false;
    }
  }

  void selectStatus(String status) => selectedStatus.value = status;

  void viewOrderDetails(String orderId) {
    Get.toNamed('/orderDetails', parameters: {'id': orderId.toString()});
  }
}
