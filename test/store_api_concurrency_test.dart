import 'dart:async';
import 'dart:convert';

import 'package:bhabsa/storefront/store_api.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _response(Object data) =>
    http.Response(jsonEncode({'status': true, 'data': data}), 200);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(Get.reset);

  test('concurrent product reads share one request and allow a later refresh',
      () async {
    final pending = Completer<http.Response>();
    var calls = 0;
    final api = StoreApi(
      base: Uri.parse('https://store.test/'),
      client: MockClient((request) {
        calls++;
        return pending.future;
      }),
    );
    addTearDown(api.onClose);
    final first = api.product(7);
    final second = api.product(7);
    pending.complete(_response({'id': 7}));

    expect(await first, {'id': 7});
    expect(await second, {'id': 7});
    expect(calls, 1);
    await api.product(7);
    expect(calls, 2);
  });

  test('session is ready while cart loads and a stale read cannot undo a write',
      () async {
    FlutterSecureStorage.setMockInitialValues({
      'bhabsa_customer_jwt': 'test-token',
      'bhabsa_customer_id': '5',
    });
    final cartResponse = Completer<http.Response>();
    var reads = 0;
    final api = Get.put(StoreApi(
      base: Uri.parse('https://store.test/'),
      client: MockClient((request) async {
        switch (request.url.path) {
          case '/users/getUserById':
            return _response({'id': 5, 'role': 'CUSTOMER'});
          case '/carts/mine':
            reads++;
            return cartResponse.future;
          case '/carts/mine/items':
            return _response({
              'items': [
                {'quantity': 2}
              ],
            });
          default:
            throw StateError(request.url.path);
        }
      }),
    ));

    if (!api.ready.value) await api.ready.stream.firstWhere((ready) => ready);
    expect(api.userId, 5);
    final pendingRead = api.loadCart();
    expect(identical(pendingRead, api.loadCart()), isTrue);

    await api.setQuantity(7, null, 2);
    cartResponse.complete(_response({
      'items': [
        {'quantity': 1}
      ],
    }));
    await pendingRead;
    expect(reads, 1);
    expect(api.cartCount, 2);
  });
}
