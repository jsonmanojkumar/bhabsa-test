import 'package:bhabsa/modules/invite_friends/controller/invite_friends_controller.dart';
import 'package:bhabsa/modules/invite_friends/view/invite_friends_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

class _TestInviteFriendsController extends InviteFriendsController {
  @override
  void onInit() {
    rewards.value = {
      'code': 'BHABSA123',
      'pointsPerReferral': 50,
      'points': 100,
    };
  }
}

void main() {
  testWidgets('mobile referral sends the invite draft to the contact picker',
      (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    addTearDown(Get.reset);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const channel = MethodChannel('bhabsa/referral_contacts');
    final calls = <MethodCall>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    Get.put<InviteFriendsController>(_TestInviteFriendsController());
    await tester.pumpWidget(const GetMaterialApp(home: InviteFriendsView()));
    await tester.pumpAndSettle();

    expect(find.text('Earn 50 points per referral'), findsOneWidget);
    expect(find.text('BHABSA123'), findsOneWidget);

    final inviteButton = find.widgetWithText(
      OutlinedButton,
      'Invite from contacts',
    );
    await tester.ensureVisible(inviteButton);
    await tester.tap(inviteButton);
    await tester.pumpAndSettle();

    expect(calls.single.method, 'invite');
    expect(calls.single.arguments, contains('BHABSA123'));
    expect(tester.takeException(), isNull);
  });
}
