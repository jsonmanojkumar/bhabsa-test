import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';

import '../../../shared/demo/demo_account_store.dart';
import '../../../storefront/legacy_api.dart';
import '../../../storefront/store_api.dart';

class InviteFriendsController extends GetxController {
  static const _contacts = MethodChannel('bhabsa/referral_contacts');

  final inviting = false.obs;
  final rewards = Rxn<Json>();
  final loading = false.obs;
  final error = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    loading.value = true;
    error.value = null;
    try {
      if (await DemoAccountStore.restoreSession() == null) {
        error.value = 'Sign in to view your rewards.';
        return;
      }
      final result = object(
          await customerApi.request('/customer/rewards', authenticated: true));
      if (!isClosed) rewards.value = result;
    } catch (failure) {
      if (!isClosed) error.value = failure.toString();
    } finally {
      if (!isClosed) loading.value = false;
    }
  }

  String get referralCode => rewards.value?['code']?.toString() ?? '';

  Future<void> copyReferralCode() async {
    if (referralCode.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: referralCode));
    Get.snackbar('Copied', 'Referral code copied.');
  }

  String _inviteText(String code) {
    const site = String.fromEnvironment('STOREFRONT_URL');
    final url = Uri.tryParse(site);
    final link = url != null && url.hasAuthority
        ? url
            .replace(fragment: '/signup?ref=${Uri.encodeQueryComponent(code)}')
            .toString()
        : '';
    return 'Use my Bhabsa referral code $code when you sign up.'
        '${link.isEmpty ? '' : ' $link'}';
  }

  Future<void> shareReferralCode({Rect? origin}) async {
    final code = referralCode;
    if (code.isEmpty) return;
    await SharePlus.instance.share(
      ShareParams(text: _inviteText(code), sharePositionOrigin: origin),
    );
  }

  Future<void> inviteFromContacts() async {
    final code = referralCode;
    if (code.isEmpty || inviting.value) return;
    inviting.value = true;
    try {
      await _contacts.invokeMethod<void>('invite', _inviteText(code));
    } on PlatformException catch (error) {
      if (!isClosed) {
        Get.snackbar('Could not open invite',
            error.message ?? 'Try sharing your referral code instead.');
      }
    } on MissingPluginException {
      if (!isClosed) {
        Get.snackbar('Contacts unavailable', 'You can still share your code.');
      }
    } finally {
      if (!isClosed) inviting.value = false;
    }
  }
}
