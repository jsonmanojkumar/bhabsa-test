import 'dart:convert';

import 'package:bhabsa/modules/orders/binding/orders_binding.dart';
import 'package:bhabsa/modules/orders/view/orders_view.dart';
import 'package:bhabsa/shared/demo/demo_account_store.dart';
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

  testWidgets('my orders loads, filters and refreshes on mobile and desktop',
      (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    FlutterSecureStorage.setMockInitialValues({});
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var orderRequests = 0;
    final api = Get.put(
      StoreApi(
        base: Uri.parse('https://store.test'),
        client: MockClient((request) async {
          Object data = {};
          if (request.url.path == '/users/login') {
            data = {
              'user': {'id': 5, 'role': 'CUSTOMER'},
              'accessToken': 'test-token',
            };
          } else if (request.url.path == '/orders/my-orders') {
            orderRequests++;
            data = {
              'orders': [
                {
                  'id': 1,
                  'orderStatus': 'Delivered',
                  'createdAt': '2026-11-20T10:00:00Z',
                  'deliveredAt': '2026-11-21T10:00:00Z',
                  'totalAmount': '499.00',
                  'items': [
                    {'id': 10, 'productName': 'Glass jar', 'quantity': 2},
                  ],
                },
                {'id': 2, 'orderStatus': 'Pending', 'totalAmount': '100.00'},
              ],
            };
          }
          return http.Response(jsonEncode({'status': true, 'data': data}), 200);
        }),
      ),
      permanent: true,
    );
    DemoAccountStore.bind();
    await tester.pumpAndSettle();
    await api.signIn('customer@example.com', 'password');
    await tester.pumpWidget(GetMaterialApp(
      initialRoute: '/orders',
      getPages: [
        GetPage(
            name: '/orders',
            page: () => const OrdersView(),
            binding: OrdersBinding()),
      ],
    ));
    await tester.pumpAndSettle();
    expect(find.byType(OrdersView), findsOneWidget);
    expect(DemoAccountStore.activeUser.value?['id'], 5);
    expect(orderRequests, 1);
    expect(DemoAccountStore.orders.map((order) => order['id']), ['1', '2']);
    expect(find.text('Order #1'), findsOneWidget);
    expect(find.text('Glass jar'), findsOneWidget);
    await tester.tap(find.text('In progress (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Order #1'), findsNothing);
    expect(find.text('Order #2'), findsOneWidget);

    tester.view.physicalSize = const Size(1280, 850);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Refresh orders'));
    await tester.pumpAndSettle();
    expect(orderRequests, 2);
    expect(find.text('Track & details'), findsOneWidget);
  });
}
