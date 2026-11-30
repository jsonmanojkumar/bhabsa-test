import 'dart:convert';

import 'package:bhabsa/modules/categories/binding/categories_binding.dart';
import 'package:bhabsa/modules/categories/view/categories_view.dart';
import 'package:bhabsa/modules/search/bindings/search_binding.dart';
import 'package:bhabsa/modules/search/controller/search_controller.dart';
import 'package:bhabsa/modules/search/view/search_view.dart';
import 'package:bhabsa/storefront/store_api.dart';
import 'package:flutter/material.dart' hide SearchController;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  tearDown(Get.reset);

  testWidgets('deepest subcategory opens search with category-specific facets',
      (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    FlutterSecureStorage.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final requests = <Json>[];
    Get.put(
        StoreApi(
          base: Uri.parse('http://store.test/'),
          client: MockClient((request) async {
            if (request.url.path == '/products/search') {
              requests.add(object(jsonDecode(request.body)));
            }
            final data = switch (request.url.path) {
              '/categories/categoryTree' => [
                  {'id': 1, 'name': 'Electronics'},
                  {
                    'id': 10,
                    'name': 'Kitchen',
                    'children': [
                      {
                        'id': 11,
                        'name': 'Storage',
                        'children': [
                          {'id': 12, 'name': 'Food containers'},
                        ]
                      },
                    ]
                  },
                ],
              '/products/search' => {
                  'products': [
                    {'id': 7, 'productName': 'Glass jar'}
                  ],
                  'pagination': {'total': 1},
                  'facets': {
                    'attributes': [
                      {
                        'code': 'capacity',
                        'label': 'Capacity',
                        'unit': 'L',
                        'values': ['2']
                      },
                    ]
                  },
                },
              _ => [],
            };
            return http.Response(
                jsonEncode({'status': true, 'data': data}), 200);
          }),
        ),
        permanent: true);

    await tester.pumpWidget(GetMaterialApp(
      initialRoute: '/categories',
      getPages: [
        GetPage(
            name: '/categories',
            page: () => const CategoriesView(),
            binding: CategoriesBinding()),
        GetPage(
            name: '/search',
            page: () => const SearchView(),
            binding: SearchBinding()),
      ],
    ));
    await tester.pumpAndSettle();
    expect(find.text('Food containers'), findsNothing);
    await tester.tap(find.text('Kitchen').first);
    await tester.pumpAndSettle();
    expect(find.text('Storage'), findsOneWidget);
    await tester.tap(find.text('Food containers'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.byType(SearchView), findsOneWidget);
    expect(requests.last['categoryIds'], [12]);
    final search = Get.find<SearchController>();
    expect(search.filterSections,
        containsAll(['Price', 'In Stock', 'Attribute: capacity']));
    expect(search.facetValueLabel(search.attributeFacets.single, '2'), '2 L');
    expect(search.products.single['name'], 'Glass jar');
  });
}
