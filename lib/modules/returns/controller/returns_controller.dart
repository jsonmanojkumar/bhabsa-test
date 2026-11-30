import 'package:flutter/material.dart' show BuildContext;
import '../view/request_return_dialog.dart';
import '../../../storefront/legacy_api.dart';
import '../../../storefront/store_api.dart';
import 'package:get/get.dart';

import '../../../shared/demo/demo_account_store.dart';

class ReturnsController extends GetxController {
  static const List<String> filters = [
    'All',
    'In progress',
    'Eligible',
  ];

  static const List<String> steps = [
    'Request submitted',
    'Approved',
    'Refund recorded',
  ];

  final RxList<Map<String, dynamic>> orders = <Map<String, dynamic>>[].obs;
  final RxString activeFilter = 'All'.obs;
  final Rxn<Map<String, dynamic>> selectedOrder = Rxn<Map<String, dynamic>>();
  final RxInt currentStep = (-1).obs;
  final claims = <Json>[].obs;
  final loading = false.obs;
  final loadError = RxnString();
  bool _submitting = false;

  @override
  void onInit() {
    super.onInit();
    final args = Get.parameters['id'] ?? Get.arguments;
    refreshOrders().then((_) {
      if (!isClosed) selectOrder(args);
    });
  }

  List<Map<String, dynamic>> get returnOrders =>
      orders.where((order) => order['returnRequestStatus'] != null).toList();

  bool hasEligibleItems(Json order) {
    final claimed = claims
        .where((claim) => field(claim, 'orderId') == field(order, 'id'))
        .map((claim) => field(claim, 'orderItemId'))
        .toSet();
    return records(order['lines']).any((item) =>
        !claimed.contains(field(item, 'orderItemId')) &&
        canRequestItemReturn(order, item));
  }

  List<Map<String, dynamic>> get eligibleOrders =>
      orders.where(hasEligibleItems).toList();

  List<Map<String, dynamic>> get visibleOrders {
    switch (activeFilter.value) {
      case 'In progress':
        return returnOrders;
      case 'Eligible':
        return eligibleOrders;
      default:
        return orders
            .where((order) =>
                order['returnRequestStatus'] != null || hasEligibleItems(order))
            .toList();
    }
  }

  Future<void> refreshOrders() async {
    loading.value = true;
    loadError.value = null;
    try {
      await DemoAccountStore.loadOrders();
      if (customerApi.userId == 0 || isClosed) return;
      final rows = records(
          await customerApi.request('/returns/mine', authenticated: true));
      if (isClosed) return;
      claims.assignAll(rows);
      orders.assignAll(DemoAccountStore.orders.map((order) {
        final claim = claims.firstWhereOrNull(
            (row) => field(row, 'orderId') == field(order, 'id'));
        return {
          ...order,
          if (claim != null) 'returnRequestStatus': claim['status']
        };
      }));
    } catch (error) {
      if (!isClosed) loadError.value = error.toString();
    } finally {
      if (!isClosed) loading.value = false;
    }
  }

  void selectFilter(String filter) {
    if (filters.contains(filter)) activeFilter.value = filter;
  }

  void selectOrder(dynamic arguments) {
    final orderId = arguments is Map
        ? arguments['orderId']?.toString()
        : arguments?.toString();
    Map<String, dynamic>? order;

    if (orderId != null && orderId.isNotEmpty) {
      for (final candidate in orders) {
        if (candidate['id']?.toString() == orderId) {
          order = candidate;
          break;
        }
      }
    }

    order ??= orders.firstWhereOrNull(
      (candidate) => candidate['returnRequestStatus'] != null,
    );
    selectedOrder.value = order;
    currentStep.value = order == null
        ? -1
        : stepForStatus(order['returnRequestStatus']?.toString() ?? '');
  }

  int stepForStatus(String status) => switch (status) {
        'Pending' => 0,
        'Approved' => 1,
        'Refunded' => 2,
        _ => -1,
      };

  String currentDescription(int step) => switch (step) {
        0 => 'Your request is waiting for a decision.',
        1 => 'The return has been approved.',
        2 => 'A completed refund has been recorded.',
        _ => '',
      };

  String statusLabel(Map<String, dynamic> order) {
    final status = order['returnRequestStatus']?.toString();
    if (status == null || status.isEmpty) return 'Return available';
    final step = stepForStatus(status);
    return step < 0 ? status : steps[step];
  }

  Future<void> requestReturn(BuildContext context, Json order) async {
    if (_submitting) return;
    _submitting = true;
    try {
      if (await requestReturnForOrder(context, order) && !isClosed) {
        await refreshOrders();
        if (!isClosed) openReturnStatus(order);
      }
    } catch (error) {
      if (!isClosed) Get.snackbar('Unable to request return', error.toString());
    } finally {
      _submitting = false;
    }
  }

  void openReturnStatus(Map<String, dynamic> order) {
    selectOrder(order['id']);
    Get.toNamed('/returnStatus', parameters: {'id': field(order, 'id')});
  }
}
