import 'dart:convert';

import 'package:bhabsa/modules/search/controller/search_controller.dart';
import 'package:bhabsa/modules/search/view/search_view.dart';
import 'package:bhabsa/storefront/store_api.dart';
import 'package:bhabsa/shared/widgets/premium_app_bar.dart';
import 'package:flutter/material.dart' hide SearchController;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  tearDown(Get.reset);

  testWidgets('search builds visible results lazily in list and grid mode',
      (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(480, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Get.put(
      StoreApi(
        base: Uri.parse('https://store.test/'),
        client: MockClient((request) async => http.Response(
              jsonEncode({
                'status': true,
                'data': {
                  'products': List.generate(
                    80,
                    (index) => {
                      'id': index + 1,
                      'productName': 'Catalog result ${index + 1}',
                    },
                  ),
                  'pagination': {'total': 80},
                },
              }),
              200,
            )),
      ),
      permanent: true,
    );
    final search = Get.put(SearchController());
    await tester.pumpWidget(const GetMaterialApp(home: SearchView()));
    search.submitSearch('catalog');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(search.products, hasLength(80));
    expect(find.text('Catalog result 1'), findsOneWidget);
    expect(find.text('Catalog result 80'), findsNothing);

    search.isGrid.value = true;
    await tester.pumpAndSettle();
    expect(find.text('Catalog result 1'), findsOneWidget);
    expect(find.text('Catalog result 80'), findsNothing);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text('Catalog result 1'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('search sends subcategory, attributes and pagination to the API',
      (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({
      'storefront_recent_searches': ['Face wash'],
    });
    final requests = <Json>[];
    late SearchController search;
    await tester.pumpWidget(GetMaterialApp(
      initialRoute: '/search',
      getPages: [
        GetPage(
          name: '/search',
          binding: BindingsBuilder(() {
            Get.put(
                StoreApi(
                  base: Uri.parse('https://store.test/'),
                  client: MockClient((request) async {
                    if (request.url.path != '/products/search') {
                      throw StateError(request.url.path);
                    }
                    final body = object(jsonDecode(request.body));
                    requests.add(body);
                    final page = integer(body['page']);
                    return http.Response(
                        jsonEncode({
                          'status': true,
                          'data': {
                            'products': [
                              {'id': page, 'productName': 'Test product $page'},
                            ],
                            'pagination': {'total': 2},
                            'facets': {
                              'maxPrice': 800,
                              'categories': [
                                {'id': 11, 'name': 'Beauty', 'parentId': 0},
                                {'id': 12, 'name': 'Face care', 'parentId': 11},
                              ],
                              'attributes': [
                                {
                                  'code': 'skinType',
                                  'label': 'Skin type',
                                  'values': ['Dry']
                                },
                              ],
                            },
                          },
                        }),
                        201);
                  }),
                ),
                permanent: true);
            search = Get.put(SearchController());
          }),
          page: () => const Scaffold(),
        ),
      ],
    ));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    expect(search.filterSections, contains('Subcategory'));
    expect(search.filterLabel('Attribute: skinType'), 'Skin type');
    expect(search.priceCeiling.value, 800);

    search.toggleCategory('11');
    search.toggleCategory('12');
    search.toggleAttribute('skinType', 'Dry');
    search.updatePriceRange(100, 650);
    search.applyFilters();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    expect(requests.last['categoryIds'], [12],
        reason: search.searchError.value);
    expect(requests.last['attributes'], {
      'skinType': ['Dry']
    });
    expect(requests.last['maxPrice'], 650);

    await search.loadMore();
    expect(requests.last['page'], 2);
    expect(search.products.map((row) => row['id']), ['1', '2']);
    expect(await search.autocompleteOptions(''), ['Face wash']);
    expect(await search.autocompleteOptions('test'), ['Test product 1']);
    expect(requests.last, {'q': 'test', 'page': 1, 'limit': 8});
    search.submitSearch('Tea');
    await tester.pump(const Duration(milliseconds: 300));
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getStringList('storefront_recent_searches'),
        ['Tea', 'Face wash']);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('desktop header offers recent and API product search suggestions',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({
      'storefront_recent_searches': ['Face wash'],
    });
    final queries = <String>[];
    Get.put(
        StoreApi(
          base: Uri.parse('https://store.test/'),
          client: MockClient((request) async {
            if (request.url.path != '/products/search') {
              return http.Response('{"status":true,"data":[]}', 200);
            }
            final query = field(object(jsonDecode(request.body)), 'q');
            queries.add(query);
            return http.Response(
                jsonEncode({
                  'status': true,
                  'data': {
                    'products': [
                      {
                        'id': 1,
                        'productName': query.toLowerCase().contains('moringa')
                            ? 'Moringa Leaf Powder'
                            : 'Neem Powder',
                        'commonDetails': [
                          {
                            'tags': ['Herbal care']
                          }
                        ],
                      }
                    ],
                    'pagination': {'total': 1},
                  },
                }),
                200);
          }),
        ),
        permanent: true);
    await tester.pumpWidget(GetMaterialApp(
      initialRoute: '/home',
      getPages: [
        GetPage(
            name: '/home',
            page: () => const Scaffold(
                  appBar: PremiumAppBar(
                    title: 'Home',
                    showSearchField: true,
                    showNotificationButton: false,
                    showProfileMenu: false,
                    showCartButton: false,
                    showMenuButton: false,
                  ),
                )),
        GetPage(name: '/search', page: () => const SearchView()),
      ],
    ));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 300));
    expect(queries, isEmpty);
    final headerHeight = tester.getSize(find.byType(PremiumAppBar)).height;
    expect(headerHeight, 72);
    await tester.tap(find.byTooltip('Recent searches'));
    await tester.pumpAndSettle();
    expect(find.text('Face wash'), findsOneWidget);
    await tester.tapAt(const Offset(1100, 520));
    await tester.pumpAndSettle();

    final searchInput = find.byType(TextField);
    expect(tester.getSize(searchInput).width, greaterThan(380));
    expect(tester.getCenter(find.byType(Autocomplete<String>)).dx,
        closeTo(720, 3));
    await tester.enterText(searchInput, 'herb');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.text('Neem Powder'), findsOneWidget);
    expect(find.text('Herbal care'), findsOneWidget);
    await tester.tap(find.text('Herbal care'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(queries.last, 'Herbal care');
    expect(tester.getSize(find.byType(PremiumAppBar)).height, headerHeight);
    expect(find.text('Neem Powder'), findsWidgets);

    final headerField = find.descendant(
        of: find.byType(PremiumAppBar), matching: find.byType(TextField));
    await tester.enterText(headerField, 'Moringa');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Moringa Leaf Powder').last);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(queries.last, 'Moringa Leaf Powder');
    expect(find.text('Could not load search results.'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('header account opens profile and drawer shows the app version',
      (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'Bhabsa',
      packageName: 'test.bhabsa',
      version: '1.2.2',
      buildNumber: '1',
      buildSignature: '',
    );
    final api = Get.put(
      StoreApi(
        base: Uri.parse('https://store.test/'),
        client: MockClient((request) async {
          final data = switch (request.url.path) {
            '/users/login' => {
                'accessToken': 'test-token',
                'user': {
                  'id': 42,
                  'role': 'CUSTOMER',
                  'firstName': 'Asha',
                  'lastName': 'Sharma'
                },
              },
            '/wishlist/mine' => [],
            '/carts/mine' => null,
            _ => {
                'products': [],
                'pagination': {'total': 0}
              },
          };
          return http.Response(jsonEncode({'status': true, 'data': data}), 200);
        }),
      ),
      permanent: true,
    );
    await tester.pumpWidget(GetMaterialApp(
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      initialRoute: '/home',
      getPages: [
        GetPage(
            name: '/home',
            page: () => const Scaffold(
                  appBar: PremiumAppBar(
                    title: 'Home',
                    showSearchField: false,
                    showSearchIconButton: false,
                    showNotificationButton: false,
                    showCartButton: false,
                  ),
                )),
        GetPage(
            name: '/profile',
            page: () => const Scaffold(body: Text('Profile page'))),
      ],
    ));
    await tester.pumpAndSettle();
    await api.signIn('asha@example.test', 'test-password');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open navigation'));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Version 1.2.2'), findsOneWidget);
    expect(find.text('Appearance'), findsNothing);
    await tester.tap(find.byTooltip('Close navigation'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Account menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Asha Sharma'));
    await tester.pumpAndSettle();
    expect(find.text('Profile page'), findsOneWidget);
  });
}
