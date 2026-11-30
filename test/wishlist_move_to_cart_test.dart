import 'dart:convert';

import 'package:bhabsa/modules/wishlist/controller/wishlist_controller.dart';
import 'package:bhabsa/modules/wishlist/view/wishlist_view.dart';
import 'package:bhabsa/storefront/store_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  tearDown(Get.reset);

  testWidgets('a saved item can be moved with a selected variant',
      (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    FlutterSecureStorage.setMockInitialValues({
      'bhabsa_customer_jwt': 'test-token',
      'bhabsa_customer_id': '5',
    });
    Json? move;
    final api = Get.put(StoreApi(
      base: Uri.parse('https://store.test/'),
      client: MockClient((request) async {
        final Object data = switch (request.url.path) {
          '/users/getUserById' => {'id': 5, 'role': 'CUSTOMER'},
          '/carts/mine' => {'items': []},
          '/wishlist/mine' => [
              if (move == null) {'id': 7, 'productId': 12},
            ],
          '/products/GetProductById' => {
              'id': 12,
              'productName': 'Saved shirt',
              'pricing': [
                {'sellingPrice': 100}
              ],
              'variants': [
                {'id': 3, 'variantName': 'Large', 'stock': 2},
              ],
            },
          '/carts/mine/items/from-wishlist' => () {
              expect(request.method, 'POST');
              move = object(jsonDecode(request.body));
              return {
                'items': [
                  {'productId': 12, 'variantId': 3, 'quantity': 1}
                ],
              };
            }(),
          _ => throw StateError(request.url.path),
        };
        return http.Response(jsonEncode({'status': true, 'data': data}), 200);
      }),
    ));

    await tester.pump();
    expect(api.userId, 5);
    Get.put(WishlistController());
    await tester.pumpWidget(const GetMaterialApp(home: WishlistView()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move to cart'));
    await tester.pumpAndSettle();
    expect(find.text('Choose an option'), findsOneWidget);
    await tester.tap(find.text('Large'));
    await tester.pumpAndSettle();

    expect(move, {'wishlistId': 7, 'variantId': 3});
    expect(api.cartCount, 1);
    expect(find.text('Your wishlist is empty.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });
}
