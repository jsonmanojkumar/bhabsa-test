import 'dart:convert';

import 'package:bhabsa/modules/checkout/controller/checkout_controller.dart';
import 'package:bhabsa/modules/payment/view/available_payment_methods_view.dart';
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

  testWidgets(
      'UPI references are validated and the saved default reaches checkout',
      (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    FlutterSecureStorage.setMockInitialValues({
      'bhabsa_customer_jwt': 'test-token',
      'bhabsa_customer_id': '5',
    });
    final preferences = <String, dynamic>{'paymentDefault': 'UPI'};
    final updates = <Json>[];
    Get.put(
      StoreApi(
        base: Uri.parse('https://store.test'),
        client: MockClient((request) async {
          final Object data = switch (request.url.path) {
            '/users/getUserById' => {'id': 5, 'role': 'CUSTOMER'},
            '/carts/mine' => {
                'items': [
                  {'quantity': 1}
                ]
              },
            '/addresses/getAllAddresses' => [],
            '/orders/payment-methods' => [
                {'id': 'COD', 'name': 'Cash on delivery'},
                {'id': 'RAZORPAY', 'name': 'Online payment'},
              ],
            '/customer/preferences' => () {
                if (request.method == 'PATCH') {
                  final update = object(jsonDecode(request.body));
                  updates.add(update);
                  preferences.addAll(update);
                }
                return preferences;
              }(),
            _ => throw StateError(request.url.path),
          };
          return http.Response(jsonEncode({'status': true, 'data': data}), 200);
        }),
      ),
      permanent: true,
    );
    DemoAccountStore.bind();

    await tester.pumpWidget(GetMaterialApp(
      home: const AvailablePaymentMethodsView(),
      getPages: [
        GetPage(
          name: '/checkout',
          page: () => Scaffold(
              body: Text('Checkout: ${Get.arguments['paymentMethod']}')),
        ),
      ],
    ));
    await tester.pumpAndSettle();

    final upi = find.widgetWithText(TextFormField, 'UPI ID (optional)');
    final save = find.text('Save preferences');
    await tester.enterText(upi, 'invalid');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(updates, isEmpty);
    expect(find.textContaining('Enter a valid UPI ID'), findsOneWidget);

    await tester.enterText(upi, 'customer@bank');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(updates.single, {'paymentDefault': 'UPI', 'upiId': 'customer@bank'});

    final checkout = Get.put(CheckoutController());
    await tester.pumpAndSettle();
    expect(checkout.selectedPaymentMethod.value, 'UPI');
    expect(checkout.savedUpiId.value, 'customer@bank');
    expect(checkout.paymentMethods.map((method) => method['id']),
        containsAll(['CREDIT_CARD', 'DEBIT_CARD', 'UPI', 'COD']));

    checkout.selectedPaymentMethod.value = 'DEBIT_CARD';
    await checkout.setDefaultPayment();
    expect(updates.last, {'paymentDefault': 'DEBIT_CARD'});
    expect(checkout.savedDefault.value, 'DEBIT_CARD');

    final continueButton = find.text('Continue to checkout');
    await tester.ensureVisible(continueButton);
    await tester.tap(continueButton);
    await tester.pumpAndSettle();
    expect(find.text('Select credit or debit card.'), findsOneWidget);

    final cardType =
        find.widgetWithText(DropdownButtonFormField<String>, 'Card type');
    await tester.ensureVisible(cardType);
    await tester.tap(cardType);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Debit card').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(continueButton);
    await tester.tap(continueButton);
    await tester.pumpAndSettle();
    expect(find.text('Checkout: DEBIT_CARD'), findsOneWidget);
  });
}
