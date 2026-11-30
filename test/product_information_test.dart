import 'dart:convert';

import 'package:bhabsa/modules/cart/controller/cart_controller.dart';
import 'package:bhabsa/modules/product_details/binding/product_details_binding.dart';
import 'package:bhabsa/modules/product_details/model/product_information.dart';
import 'package:bhabsa/modules/product_details/view/product_details_view.dart';
import 'package:bhabsa/shared/demo/demo_account_store.dart';
import 'package:bhabsa/storefront/store_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('uses category metadata and displays each populated fact once', () {
    final information = ProductInformation({
      'sku': 'Hidden SKU',
      'hsnCode': 'Hidden tax code',
      'attributeDetails': [
        {'code': 'purity', 'label': 'Purity', 'value': 100, 'unit': '%'},
        {'code': 'additive_free', 'value': false},
        {
          'code': 'ingredient',
          'label': 'Ingredients',
          'value': 'Moringa Leaves'
        },
        {'code': 'nothing', 'value': null},
      ],
      'categoryAttributes': {'unlisted': 'Do not show'},
      'commonDetails': [
        {'id': 1, 'netQuantity': '200g', 'status': true},
      ],
      'details': [
        {
          'id': 1,
          'netQuantity': '200g',
          'ingredients': ['Moringa Leaves']
        },
      ],
      'shipping': [
        {
          'id': 1,
          'freeShipping': false,
          'shippingCharge': '50.00',
          'shippingClass': 'Internal logistics'
        },
      ],
      'pricing': [
        {'currency': 'INR'},
      ],
      'returnPolicy': [
        {'returnable': false, 'returnDays': 0, 'refundType': 'FULL_REFUND'},
      ],
    });
    final facts =
        information.sections().expand((section) => section.facts).toList();

    expect(facts, contains((label: 'Purity', value: '100%')));
    expect(facts, contains((label: 'Additive free', value: 'No')));
    expect(facts, contains((label: 'Shipping charge', value: '₹50.00')));
    expect(
        information.returnFacts, contains((label: 'Returnable', value: 'No')));
    expect(facts.where((fact) => fact.label == 'Net quantity'), hasLength(1));
    expect(facts.where((fact) => fact.label == 'Ingredients'), hasLength(1));
    for (final hidden in [
      'Id',
      'Nothing',
      'Unlisted',
      'Return window',
      'Refund type',
      'SKU',
      'HSN code',
      'Shipping class'
    ]) {
      expect(facts.map((fact) => fact.label), isNot(contains(hidden)));
    }
  });

  test('formats an older category and attributes on the selected variant', () {
    final sections = ProductInformation({
      'attributes': {
        'screenSize': '15.6 in',
        'ports': ['USB-C', 'HDMI']
      },
    }).sections(variant: {
      'variantName': '16 GB',
      'attributes': {'memory_gb': 16},
    });
    expect(sections.first.facts, [
      (label: 'Screen Size', value: '15.6 in'),
      (label: 'Ports', value: 'USB-C, HDMI'),
    ]);
    expect(sections.last.facts, contains((label: 'Memory gb', value: '16')));
  });

  testWidgets('details route renders category fields after the API responds',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    GoogleFonts.config.allowRuntimeFetching = false;
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    addTearDown(Get.reset);
    var accountQuantity = 2;
    var hasDefaultAddress = false;
    var cartRequests = 0;
    final api = Get.put(
        StoreApi(
          base: Uri.parse('http://store.test/'),
          client: MockClient((request) async {
            Object result = [];
            switch (request.url.path) {
              case '/products/GetProductById':
                result = {
                  'id': 1,
                  'productName': 'Moringa Leaf Powder',
                  'fullDescription': '# Moringa powder **Fine powder**',
                  'attributeDetails': [
                    {
                      'code': 'leaf_grade',
                      'label': 'Moringa leaf grade',
                      'value': 'A'
                    },
                  ],
                  'pricing': [
                    {'sellingPrice': '199', 'mrp': '299'}
                  ],
                  'inventory': [
                    {'availableStock': 10}
                  ],
                  'images': [
                    {'imageUrl': '/first.webp', 'isPrimary': true},
                    {'imageUrl': '/second.webp'},
                  ],
                  'shipping': [
                    {'estimatedDeliveryDays': 7}
                  ],
                  'returnPolicy': [
                    {'returnable': false}
                  ],
                };
              case '/store/delivery/400001':
                result = {'serviceable': true, 'deliveryDays': 3};
              case '/store/delivery/400002':
                result = {'serviceable': false, 'deliveryDays': null};
              case '/addresses/getAllAddresses':
                result = [
                  {
                    'id': 11,
                    'recipientName': 'Asha Sharma',
                    'addressLine1': '15 Market Road',
                    'city': 'Mumbai',
                    'state': 'Maharashtra',
                    'postalCode': '400003',
                    'isDefault': hasDefaultAddress,
                  },
                ];
              case '/users/login':
                result = {
                  'user': {'id': 5, 'role': 'CUSTOMER'},
                  'accessToken': 'test-token',
                };
              case '/carts/mine':
              case '/carts/mine/items':
                cartRequests++;
                if (request.method == 'PUT') {
                  accountQuantity =
                      integer(object(jsonDecode(request.body))['quantity']);
                }
                result = {
                  'items': [
                    {
                      'cartItemId': 3,
                      'productId': 1,
                      'quantity': accountQuantity
                    },
                  ],
                };
            }
            return http.Response(
                jsonEncode({'status': true, 'data': result}), 200);
          }),
        ),
        permanent: true);
    await tester.pumpWidget(GetMaterialApp(
      initialRoute: '/productDetails?id=1',
      getPages: [
        GetPage(
          name: '/productDetails',
          page: () => const ProductDetailsView(),
          binding: ProductDetailsBinding(),
        ),
      ],
    ));
    await tester.pumpAndSettle();

    expect(find.text('Moringa Leaf Powder'), findsOneWidget);
    expect(find.text('Moringa leaf grade'), findsOneWidget);
    expect(find.text('Returns & exchanges'), findsNothing);
    expect(find.text('Returnable'), findsNothing);
    expect(find.text('Terms & conditions apply'), findsOneWidget);
    expect(find.text('Premium Product'), findsNothing);
    expect(find.text('Product Warning'), findsNothing);
    expect(find.text('Product photos'), findsOneWidget);
    expect(find.bySemanticsLabel('View product photo 2'), findsOneWidget);

    final gallery = find.byType(PageView);
    final title = find.text('Moringa Leaf Powder');
    expect(tester.getBottomLeft(gallery).dy,
        lessThan(tester.getTopLeft(title).dy));

    tester.view.physicalSize = const Size(1440, 1000);
    await tester.pumpAndSettle();
    expect(
        tester.getTopRight(gallery).dx, lessThan(tester.getTopLeft(title).dx));
    expect(find.bySemanticsLabel('View product photo 2'), findsOneWidget);
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();

    final decrease = find.widgetWithIcon(IconButton, Icons.remove_rounded);
    final increase = find.widgetWithIcon(IconButton, Icons.add_rounded);
    await tester.ensureVisible(increase);
    expect(tester.widget<IconButton>(decrease).onPressed, isNull);
    await tester.tap(increase);
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(decrease).onPressed, isNotNull);
    await tester.tap(decrease);
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(decrease).onPressed, isNull);

    await tester.ensureVisible(find.widgetWithText(TextField, 'Pincode'));
    await tester.enterText(find.widgetWithText(TextField, 'Pincode'), '400001');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.textContaining('Delivery available · Estimated by'),
        findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Pincode'), '400002');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(
        find.text('Delivery is unavailable for this pincode.'), findsOneWidget);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Add to Cart'));
    await tester.tap(find.text('Add to Cart'));
    await tester.pumpAndSettle();
    final cart = CartController.ensureInitialized();
    expect(cart.itemCount, 1);
    expect(find.bySemanticsLabel('Cart, 1 item'), findsOneWidget);
    await cart.removeFromCart(cart.cartItems.single.id);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Cart, 0 items'), findsOneWidget);
    await tester.tap(find.text('Add to Cart'));
    await tester.pumpAndSettle();
    expect(cartRequests, 0);
    expect(api.userId, 0);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    await Get.delete<CartController>(force: true);
    final restored = CartController.ensureInitialized();
    await tester.pumpAndSettle();
    expect(restored.itemCount, 1);
    await restored.updateQuantity(restored.cartItems.single.id, 2);
    expect(restored.itemCount, 2);
    expect(cartRequests, 0);

    await api.signIn('customer@example.com', 'test');
    await restored.syncGuestCart();
    await tester.pumpAndSettle();
    expect(accountQuantity, 4);
    expect(restored.itemCount, 4);
    expect(find.text('Check delivery'), findsOneWidget);
    expect(find.text('Default delivery address'), findsNothing);

    hasDefaultAddress = true;
    await DemoAccountStore.loadAddresses();
    await tester.pumpAndSettle();
    expect(find.text('Default delivery address'), findsOneWidget);
    expect(find.text('Asha Sharma'), findsOneWidget);
    expect(find.text('Mumbai, Maharashtra, 400003'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Pincode'), findsNothing);
    await restored.syncGuestCart();
    expect(accountQuantity, 4);

    await api.signOut();
    await tester.pumpAndSettle();
    expect(restored.itemCount, 0);
    expect(find.text('Default delivery address'), findsNothing);
    expect(find.widgetWithText(TextField, 'Pincode'), findsOneWidget);

    tester.view.physicalSize = const Size(1280, 900);
    await tester.pumpAndSettle();
    expect(find.text('Returns & exchanges'), findsNothing);
    expect(find.text('Product photos'), findsOneWidget);
  });
}
