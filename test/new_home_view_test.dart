import 'package:bhabsa/modules/new_home/view/new_home_view.dart';
import 'package:bhabsa/routes/app_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  testWidgets('standalone landing route uses the original landing screen',
      (tester) async {
    await tester.pumpWidget(GetMaterialApp(
      initialRoute: AppRoutes().newHome,
      getPages: AppPages().routes,
    ));
    await tester.pumpAndSettle();

    expect(find.byType(NewHomeView), findsOneWidget);
    expect(find.text('ROOTED IN THE VILLAGE'), findsOneWidget);
    expect(find.text('Explore products'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('SIMPLE. NATURAL. TIMELESS.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
