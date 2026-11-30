import 'dart:convert';

import 'package:bhabsa/modules/support/controller/support_controller.dart';
import 'package:bhabsa/modules/support/view/support_view.dart';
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

  testWidgets('Contact Us validates and submits the form to the inbox endpoint',
      (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    FlutterSecureStorage.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 1040);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final submissions = <Json>[];
    Get.put(
      StoreApi(
        base: Uri.parse('https://store.test'),
        client: MockClient((request) async {
          expect(request.url.path, '/contact-us');
          expect(request.method, 'POST');
          submissions.add(object(jsonDecode(request.body)));
          if (submissions.length == 1) {
            return http.Response(
                '{"status":false,"message":"Please try again."}', 503);
          }
          return http.Response('{"status":true,"data":{"id":42}}', 201);
        }),
      ),
      permanent: true,
    );
    Get.put(SupportController());
    await tester.pumpWidget(const GetMaterialApp(home: SupportView()));
    await tester.pumpAndSettle();

    Future<void> enter(String label, String value) async {
      final field = find.widgetWithText(TextFormField, label);
      await tester.ensureVisible(field);
      await tester.enterText(field, value);
    }

    final send = find.text('Send message');
    await tester.ensureVisible(send);
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(submissions, isEmpty);
    expect(find.text('Enter full name.'), findsOneWidget);

    await enter('Full name', 'Anita Rao');
    await enter('Email', 'anita@example.com');
    await enter('Phone (optional)', '+91 9876543210');
    await enter('Subject', 'Delivery question');
    await enter('Message', 'Can I change the delivery address?');
    await tester.ensureVisible(send);
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(find.text('Please try again.'), findsOneWidget);
    expect(find.text('Can I change the delivery address?'), findsOneWidget);

    await tester.ensureVisible(send);
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(submissions.last, {
      'name': 'Anita Rao',
      'email': 'anita@example.com',
      'phone': '+91 9876543210',
      'subject': 'Delivery question',
      'message': 'Can I change the delivery address?',
    });
    expect(find.text('Message sent. Reference MSG-42.'), findsOneWidget);
    expect(find.text('Can I change the delivery address?'), findsNothing);
  });
}
