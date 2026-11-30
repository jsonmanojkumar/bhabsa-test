import 'dart:convert';

import 'package:bhabsa/modules/home/controller/home_controller.dart';
import 'package:bhabsa/modules/home/view/home_view.dart';
import 'package:bhabsa/routes/app_pages.dart';
import 'package:bhabsa/init_app.dart';
import 'package:bhabsa/shared/demo/demo_account_store.dart';
import 'package:bhabsa/shared/widgets/premium_app_bar.dart';
import 'package:bhabsa/storefront/store_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  tearDown(Get.reset);

  testWidgets('home shows its catalog and follows live alert changes',
      (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    FlutterSecureStorage.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'Bhabsa',
      packageName: 'test.bhabsa',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
    final responses = <String, Object>{
      '/products': {
        'products': [
          {
            'id': 7,
            'productName': 'Live test product',
            'pricing': [
              {'sellingPrice': '120', 'mrp': '150'},
            ]
          },
        ],
      },
      '/categories/categoryTree': [
        {'id': 4, 'name': 'Live category'}
      ],
      '/sliders/getAllSliders': [],
      '/offers': [],
      '/store/home-alerts': {
        'emergency': {
          'enabled': true,
          'title': 'Delivery notice',
          'message': 'Deliveries are paused in selected areas.',
          'actionLabel': 'Understood',
        },
        'update': {
          'enabled': true,
          'title': 'Store update',
          'message': 'This release improves the storefront.',
          'mode': 'optional',
          'latestVersion': '2.0.0',
          'minimumVersion': '2.0.0',
          'androidUrl': 'https://store.test/update',
          'iosUrl': 'https://store.test/update',
          'webUrl': 'https://store.test/update',
        },
      },
      '/products/search': {
        'products': [],
        'facets': {},
        'pagination': {'total': 0}
      },
    };
    Get.put(
        StoreApi(
          base: Uri.parse('http://store.test/'),
          client: MockClient((request) async {
            expect(responses.containsKey(request.url.path), isTrue);
            if (request.url.path == '/store/home-alerts') {
              expect(request.url.queryParameters['platform'], 'android');
            }
            return http.Response(
                jsonEncode({
                  'status': true,
                  'data': responses[request.url.path],
                }),
                200);
          }),
        ),
        permanent: true);
    DemoAccountStore.bind();

    await tester.pumpWidget(const InitApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(HomeView), findsOneWidget);
    expect(find.byType(PremiumAppBar), findsWidgets);
    final controller = Get.find<HomeController>();
    expect(controller.categories.single['name'], 'Live category');
    expect(controller.featuredProducts.single['name'], 'Live test product');
    expect(controller.featuredProducts.single['price'], 120);
    await tester.pumpAndSettle();
    expect(
        find.text('Deliveries are paused in selected areas.'), findsOneWidget);
    await tester.tap(find.text('Understood'));
    await tester.pumpAndSettle();

    expect(find.textContaining('This release improves the storefront.'),
        findsOneWidget);
    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    final notices = object(responses['/store/home-alerts']);
    final update = object(notices['update']);
    responses['/store/home-alerts'] = {
      'emergency': null,
      'update': {...update, 'mode': 'force', 'minimumVersion': ''},
    };
    await tester.pump(const Duration(seconds: 20));
    await tester.pumpAndSettle();
    expect(find.text('Store update'), findsOneWidget);
    expect(find.text('Later'), findsNothing);

    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(find.text('Store update'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Store update'), findsOneWidget);

    responses['/store/home-alerts'] = {
      'update': {...update, 'mode': 'force', 'minimumVersion': '1.0.0'},
    };
    await tester.pump(const Duration(seconds: 20));
    await tester.pumpAndSettle();
    expect(find.text('Store update'), findsNothing);

    responses['/store/home-alerts'] = {
      'update': {...update, 'mode': 'force', 'minimumVersion': ''},
    };
    await tester.pump(const Duration(seconds: 20));
    await tester.pumpAndSettle();
    expect(find.text('Store update'), findsOneWidget);

    responses['/store/home-alerts'] = {'emergency': null, 'update': null};
    await tester.pump(const Duration(seconds: 20));
    await tester.pumpAndSettle();
    expect(find.text('Store update'), findsNothing);

    responses['/store/home-alerts'] = {'emergency': notices['emergency']};
    await tester.pump(const Duration(seconds: 20));
    await tester.pumpAndSettle();
    expect(find.text('Delivery notice'), findsOneWidget);

    responses['/store/home-alerts'] = {};
    await tester.pump(const Duration(seconds: 20));
    await tester.pumpAndSettle();
    expect(find.text('Delivery notice'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await Get.delete<HomeController>(force: true);
  });

  testWidgets('Offers route displays live coupon details', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    FlutterSecureStorage.setMockInitialValues({});
    Get.put(
      StoreApi(
        base: Uri.parse('https://store.test/'),
        client: MockClient((request) async {
          expect(request.url.path, '/offers');
          return http.Response(
            jsonEncode({
              'status': true,
              'data': [
                {
                  'title': 'Weekend delivery offer',
                  'code': 'LIVE25',
                  'discountType': 'Percentage',
                  'discountValue': 25,
                  'minimumOrder': 500,
                  'expiresAt': DateTime.now()
                      .toUtc()
                      .add(const Duration(days: 7))
                      .toIso8601String(),
                },
              ],
            }),
            200,
          );
        }),
      ),
      permanent: true,
    );

    await tester.pumpWidget(GetMaterialApp(
      initialRoute: AppRoutes().offers,
      getPages: AppPages().routes,
    ));
    await tester.pumpAndSettle();
    expect(find.text('Offers & savings'), findsOneWidget);
    expect(find.text('Weekend delivery offer'), findsOneWidget);
    expect(find.text('25% OFF'), findsOneWidget);
    expect(find.text('LIVE25'), findsOneWidget);
  });
}
