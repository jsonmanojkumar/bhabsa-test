import 'dart:convert';

import 'package:bhabsa/modules/cart/controller/cart_controller.dart';
import 'package:bhabsa/modules/cart/view/cart_view.dart';
import 'package:bhabsa/storefront/store_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  tearDown(Get.reset);

  testWidgets('cart builds visible items and accepts an async swipe removal',
      (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({
      'bhabsa_guest_cart_v1': jsonEncode([
        for (var id = 1; id <= 30; id++)
          {
            'key': 'cart-line-$id',
            'quantity': 1,
            'product': {
              'id': '$id',
              'name': 'Cart product $id',
              'price': 100,
            },
          },
      ]),
    });
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(480, 850);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Get.put(
      StoreApi(
        base: Uri.parse('https://store.test/'),
        client: MockClient(
          (_) async => http.Response('{"status":true,"data":[]}', 200),
        ),
      ),
      permanent: true,
    );
    await tester.pumpWidget(const GetMaterialApp(home: CartView()));
    await tester.pumpAndSettle();

    final cart = Get.find<CartController>();
    final firstRow = find.byKey(const ValueKey('cart-line-1'));
    expect(cart.cartItems, hasLength(30));
    expect(firstRow, findsOneWidget);
    expect(find.byKey(const ValueKey('cart-line-30')), findsNothing);

    await tester.drag(firstRow, const Offset(-410, 0));
    await tester.pumpAndSettle();

    expect(cart.cartItems, hasLength(29));
    expect(firstRow, findsNothing);
    expect(find.byKey(const ValueKey('cart-line-2')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
