import 'package:get/get.dart';

import '../../../shared/demo/demo_account_store.dart';
import '../../../storefront/legacy_api.dart';
import '../../../storefront/store_api.dart';

class NotificationController extends GetxController {
  final notifications = <Map<String, dynamic>>[].obs;
  final loading = false.obs;
  final error = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    loading.value = true;
    error.value = null;
    try {
      if (await DemoAccountStore.restoreSession() == null) return;
      final rows = records(await customerApi.request('/customer/notifications',
          authenticated: true));
      if (!isClosed) notifications.assignAll(rows);
    } catch (failure) {
      if (!isClosed) error.value = failure.toString();
    } finally {
      if (!isClosed) loading.value = false;
    }
  }

  Future<void> _update(List<String> ids, String state) async {
    for (var start = 0; start < ids.length; start += 100) {
      await customerApi.request('/customer/notifications',
          method: 'PATCH',
          authenticated: true,
          body: {'ids': ids.skip(start).take(100).toList(), 'state': state});
    }
  }

  Future<void> markAsRead(String id) async {
    final row = notifications.firstWhereOrNull((row) => row['id'] == id);
    if (row == null) return;
    try {
      if (row['isRead'] != true) {
        await _update([id], 'read');
        row['isRead'] = true;
        notifications.refresh();
      }
      if (!isClosed) {
        Get.toNamed(row['type'] == 'return' ? '/returnStatus' : '/orderDetails',
            parameters: {'id': row['orderId'].toString()});
      }
    } catch (error) {
      if (!isClosed) {
        Get.snackbar('Unable to update notification', error.toString());
      }
    }
  }

  Future<void> deleteNotification(String id) async {
    notifications.removeWhere((row) => row['id'] == id);
    try {
      await _update([id], 'deleted');
    } catch (error) {
      if (!isClosed) {
        await load();
        Get.snackbar('Unable to delete notification', error.toString());
      }
    }
  }

  Future<void> markAllRead() async {
    final ids = notifications
        .where((row) => row['isRead'] != true)
        .map((row) => row['id'] as String)
        .toList();
    try {
      await _update(ids, 'read');
      for (final row in notifications) {
        if (ids.contains(row['id'])) row['isRead'] = true;
      }
      notifications.refresh();
    } catch (error) {
      if (!isClosed) {
        await load();
        Get.snackbar('Unable to mark notifications as read', error.toString());
      }
    }
  }

  bool get hasUnread => notifications.any((row) => row['isRead'] != true);
}
