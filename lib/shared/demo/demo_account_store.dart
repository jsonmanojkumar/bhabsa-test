import 'package:get/get.dart';

import '../../storefront/legacy_api.dart';
import '../../storefront/store_api.dart';

/// Adapts customer API data for the original screen models.
class DemoAccountStore {
  static const demoUser = <String, dynamic>{};
  static final activeUser = Rxn<Json>();
  static final orders = <Json>[].obs;
  static final addresses = <Json>[].obs;
  static Worker? _worker;
  static int? _addressOwner;

  static Json? get defaultAddress {
    final id = customerApi.userId;
    if (id == 0 || _addressOwner != id) return null;
    return addresses
        .firstWhereOrNull((address) => address['isDefault'] == true);
  }

  static void bind() {
    _worker?.dispose();
    final api = customerApi;
    _syncUser(api.account.value);
    _worker = ever(api.account, _syncUser);
  }

  static void _syncUser(Json? user) {
    final nextId = user?['id'];
    if (activeUser.value?['id'] != nextId || user == null) {
      orders.clear();
      _addressOwner = null;
      addresses.clear();
    }
    activeUser.value = user == null
        ? null
        : {
            ...user,
            'name': [field(user, 'firstName'), field(user, 'lastName')]
                .where((word) => word.isNotEmpty)
                .join(' '),
          };
  }

  static int get loyaltyPoints => integer(activeUser.value?['rewardPoints']);
  static Json? get latestOrder => orders.firstOrNull;

  static Future<Json?> restoreSession() async {
    final api = customerApi;
    if (!api.ready.value) await api.ready.stream.firstWhere((ready) => ready);
    return activeUser.value;
  }

  static Future<bool> signInWithPassword({
    required String identifier,
    required String password,
  }) async {
    await customerApi.signIn(identifier, password);
    _syncUser(customerApi.account.value);
    return activeUser.value != null;
  }

  static Future<void> signOut() async {
    await customerApi.signOut();
    _syncUser(null);
  }

  static Future<void> loadAddresses() async {
    final api = customerApi;
    if (!api.ready.value) await api.ready.stream.firstWhere((ready) => ready);
    final id = api.userId;
    if (id == 0) return;
    final result =
        await api.request('/addresses/getAllAddresses', authenticated: true);
    if (!api.isClosed && api.userId == id) {
      _addressOwner = id;
      addresses.assignAll(records(result).map(customerAddress));
    }
  }

  static Future<void> loadOrders() async {
    final user = await restoreSession();
    if (user == null) return;
    final result = object(await customerApi.request('/orders/my-orders',
        authenticated: true, query: {'page': '1', 'limit': '100'}));
    if (activeUser.value?['id'] == user['id']) {
      orders.assignAll(records(result['orders']).map(customerOrder));
    }
  }

  static Future<Json?> loadOrder(String id) async {
    if (await restoreSession() == null || int.tryParse(id) == null) return null;
    final row = customerOrder(
        object(await customerApi.request('/orders/$id', authenticated: true)));
    final index = orders.indexWhere((order) => order['id'] == id);
    if (index < 0) {
      orders.insert(0, row);
    } else {
      orders[index] = row;
    }
    return row;
  }

  static Future<void> updateProfile({
    required String name,
    required String email,
    required String phone,
  }) async {
    if (await restoreSession() == null) {
      throw const StoreException('Sign in to edit your profile.');
    }
    final names = name.trim().split(RegExp(r'\s+'));
    if (names.first.isEmpty) throw const StoreException('Enter your name.');
    await customerApi.request('/users/updateUserById',
        method: 'POST',
        authenticated: true,
        body: {
          'id': customerApi.userId,
          'firstName': names.first,
          'lastName': names.skip(1).join(' '),
          'email': email,
          'phone': phone,
        });
    await customerApi.profile();
  }

  static String formatAddress(Json address) =>
      ['street', 'city', 'state', 'pincode']
          .map((key) => field(address, key))
          .where((text) => text.isNotEmpty)
          .join(', ');
}
