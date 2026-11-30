import 'dart:convert';

import 'package:bhabsa/modules/returns/view/request_return_dialog.dart';
import 'package:bhabsa/storefront/store_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('customer selects several reasons and pickup preferences',
      (tester) async {
    addTearDown(Get.reset);
    tester.view.physicalSize = const Size(900, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    FlutterSecureStorage.setMockInitialValues({});
    Json? submission;
    bool? completed;
    final api = Get.put(StoreApi(
      base: Uri.parse('https://store.test/'),
      client: MockClient((request) async {
        final data = switch (request.url.path) {
          '/users/login' => {
              'user': {'id': 1, 'role': 'CUSTOMER'},
              'accessToken': 'test-token',
            },
          '/returns/options/101' => {
              'items': [
                {'id': '220', 'name': 'Neem powder'}
              ],
              'addresses': [
                {
                  'id': 'delivery',
                  'addressLine1': 'Test Lane',
                  'city': 'Delhi'
                },
              ],
              'reasons': ['Damaged item', 'Missing item or parts'],
              'pickupDays': ['2026-11-30'],
              'slots': ['09:00–12:00'],
            },
          '/returns' => submission = object(jsonDecode(request.body)),
          _ => {},
        };
        return http.Response.bytes(
            utf8.encode(jsonEncode({'status': true, 'data': data})), 200,
            headers: {'content-type': 'application/json; charset=utf-8'});
      }),
    ));
    await tester.pump();
    await api.signIn('customer@example.test', 'test-password');
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async => completed = await requestReturnForOrder(
                context, {'id': '101', 'status': 'Delivered'}),
            child: const Text('Return'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Return'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Damaged item'));
    await tester.tap(find.text('Missing item or parts'));
    await tester.pumpAndSettle();

    Future<void> choose(String label, Finder value) async {
      final button = find.text(label);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.tap(value.last);
      await tester.pumpAndSettle();
    }

    await choose('Pickup address', find.textContaining('Test Lane'));
    await choose('Preferred pickup day', find.textContaining('November 30'));
    await choose('Preferred pickup time (IST)', find.text('09:00–12:00'));
    await choose('Preferred resolution', find.text('Refund'));
    await tester.tap(find.text('Submit for approval'));
    await tester.pumpAndSettle();
    expect(completed, isTrue);
    expect(submission, {
      'orderId': '101',
      'orderItemId': '220',
      'reasons': ['Damaged item', 'Missing item or parts'],
      'note': '',
      'pickupAddressId': 'delivery',
      'pickupDay': '2026-11-30',
      'pickupSlot': '09:00–12:00',
      'preferredResolution': 'refund',
    });
  });
}
