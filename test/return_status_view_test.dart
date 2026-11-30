import 'package:bhabsa/modules/returns/controller/returns_controller.dart';
import 'package:bhabsa/modules/returns/view/return_view.dart';
import 'package:bhabsa/storefront/store_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Returns extends ReturnsController {
  @override
  Future<void> refreshOrders() async {}
}

void main() {
  testWidgets('return status stacks on mobile and uses columns on desktop',
      (tester) async {
    addTearDown(Get.reset);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    Get.put(StoreApi(
      base: Uri.parse('https://store.test'),
      client: MockClient(
          (_) async => http.Response('{"status":true,"data":{}}', 200)),
    ));
    final returns = Get.put<ReturnsController>(_Returns());
    returns.claims.add({
      'id': 'return-1',
      'item': 'Neem powder',
      'orderId': '42',
      'amount': 200,
      'status': 'Evidence requested',
      'reason': 'Damaged item',
      'workflow': {'evidenceRequest': 'Please upload the package photo.'},
    });
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpWidget(const GetMaterialApp(home: ReturnView()));
    await tester.pumpAndSettle();

    final item = find.text('Neem powder');
    final evidence = find.text('Evidence requested').last;
    expect(tester.getTopLeft(evidence).dy,
        greaterThan(tester.getBottomLeft(item).dy));
    expect(find.textContaining('0 / 3 files'), findsOneWidget);
    final submit = find.widgetWithText(FilledButton, 'Submit evidence');
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);

    tester.view.physicalSize = const Size(1440, 900);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(evidence).dx,
        greaterThan(tester.getTopLeft(item).dx));
    expect(tester.takeException(), isNull);
  });
}
