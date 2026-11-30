import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import '../../../storefront/storefront_firebase.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../shared/widgets/dialogs.dart';
import '../../../shared/demo/demo_account_store.dart';
import '../../../storefront/legacy_api.dart';
import '../../../storefront/store_api.dart';
import 'theme_controller.dart';

class SettingsController extends GetxController {
  final Dialogs _dialogs = Dialogs();

  ThemeController get appearance => Get.isRegistered<ThemeController>()
      ? ThemeController.to
      : Get.put(ThemeController(), permanent: true);
  final selectedLanguage = 'English'.obs;
  final notificationsEnabled = true.obs;
  final emailNotifications = true.obs;
  final smsNotifications = false.obs;

  @override
  void onInit() {
    super.onInit();
    selectedLanguage.value = _labelFromLocale(Get.locale);
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      if (await DemoAccountStore.restoreSession() == null || isClosed) return;
      final values = object(await customerApi.request('/customer/preferences',
          authenticated: true));
      if (isClosed) return;
      notificationsEnabled.value = values['notifications'] as bool? ?? true;
      emailNotifications.value = values['email'] as bool? ?? true;
      smsNotifications.value = values['sms'] as bool? ?? false;
      if (values['theme'] case final String storedTheme) {
        final mode = ThemeMode.values.firstWhere(
            (option) => option.name == storedTheme,
            orElse: () => ThemeMode.system);
        await appearance.setMode(mode);
      }
      if (isClosed) return;
      if (values['language'] case final String language) {
        selectedLanguage.value = language;
        Get.updateLocale(_localeFromLabel(language));
      }
    } catch (error) {
      if (!isClosed) {
        Get.snackbar('Could not load preferences', error.toString());
      }
    }
  }

  Future<bool> _save(String key, Object value) async {
    if (customerApi.userId == 0) return true;
    try {
      await customerApi.request('/customer/preferences',
          authenticated: true, method: 'PATCH', body: {key: value});
      return !isClosed;
    } catch (error) {
      if (!isClosed) {
        Get.snackbar('Could not save preference', error.toString());
      }
      return false;
    }
  }

  Future<void> _toggle(String key, RxBool setting) async {
    final next = !setting.value;
    if (await _save(key, next)) setting.value = next;
  }

  final registeringPush = false.obs;

  Future<void> enablePush() async {
    if (registeringPush.value) return;
    registeringPush.value = true;
    try {
      if (customerApi.userId == 0) {
        Get.snackbar(
            'Sign in required', 'Sign in to enable push notifications.');
        return;
      }
      final app = await storefrontFirebase();
      const vapidKey = String.fromEnvironment('FIREBASE_WEB_VAPID_KEY');
      if (kIsWeb && vapidKey.isEmpty) {
        throw StateError('Browser push is unavailable.');
      }
      final messaging = FirebaseMessaging.instance;
      final permission = await messaging.requestPermission();
      if (permission.authorizationStatus != AuthorizationStatus.authorized &&
          permission.authorizationStatus != AuthorizationStatus.provisional) {
        Get.snackbar('Permission needed',
            'Allow notifications in your device settings.');
        return;
      }
      final options = app.options;
      final worker =
          Uri(path: 'push/firebase-messaging-sw.js', queryParameters: {
        'apiKey': options.apiKey,
        'appId': options.appId,
        'projectId': options.projectId,
        'messagingSenderId': options.messagingSenderId,
      });
      final token = await messaging.getToken(
        vapidKey: kIsWeb ? vapidKey : null,
        serviceWorkerScriptPath: kIsWeb ? worker.toString() : null,
      );
      if (token == null) {
        throw StateError('A push token could not be obtained.');
      }
      await customerApi.registerPushToken(token);
      if (await _save('notifications', true)) notificationsEnabled.value = true;
      Get.snackbar('Push notifications', 'This device is registered.');
    } catch (error) {
      if (!isClosed) Get.snackbar('Unable to enable push', error.toString());
    } finally {
      if (!isClosed) registeringPush.value = false;
    }
  }

  Future<void> toggleNotifications() =>
      _toggle('notifications', notificationsEnabled);
  Future<void> toggleEmailNotifications() =>
      _toggle('email', emailNotifications);
  Future<void> toggleSmsNotifications() => _toggle('sms', smsNotifications);

  Future<void> changeAppearance(ThemeMode mode) => appearance.chooseMode(mode);

  Future<void> changeLanguage(String language) async {
    if (!await _save('language', language)) return;
    selectedLanguage.value = language;
    Get.updateLocale(_localeFromLabel(language));
  }

  Locale _localeFromLabel(String language) {
    switch (language) {
      case 'Hindi':
        return const Locale('hi', 'IN');
      case 'Spanish':
        return const Locale('es', 'ES');
      case 'English':
      default:
        return const Locale('en', 'US');
    }
  }

  String _labelFromLocale(Locale? locale) {
    switch (locale?.languageCode) {
      case 'hi':
        return 'Hindi';
      case 'es':
        return 'Spanish';
      case 'en':
      default:
        return 'English';
    }
  }

  Future<void> logout() async {
    Get.offNamed('/login');
  }

  void showLogoutConfirmation() {
    _dialogs.logoutConfirm(
      'Logout from account?',
      'You can login again anytime with your credentials.',
    );
  }

  final closingAccount = false.obs;

  Future<void> deleteAccount(String password, {bool withGoogle = false}) async {
    if (closingAccount.value) return;
    if (password.isEmpty && !withGoogle) {
      Get.snackbar(
          'Password required', 'Enter your password to close your account.');
      return;
    }
    closingAccount.value = true;
    try {
      final googleToken = withGoogle ? await googleCustomerToken() : null;
      if (withGoogle && googleToken == null) return;
      await customerApi.request('/users/me/close-account',
          authenticated: true,
          method: 'POST',
          body: {
            if (withGoogle) 'idToken': googleToken else 'password': password,
          });
      await DemoAccountStore.signOut();
      Get.offAllNamed('/login');
      Get.snackbar('Account closed', 'Your account access has been removed.');
    } catch (error) {
      Get.snackbar('Unable to close account', error.toString());
    } finally {
      closingAccount.value = false;
    }
  }
}
