import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../storefront/legacy_api.dart';

class ThemeController extends GetxController with WidgetsBindingObserver {
  static ThemeController get to => Get.find();

  static const _key = 'customer_appearance';
  final mode = ThemeMode.system.obs;
  final isDark = false.obs;
  int _revision = 0;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _updateBrightness();
  }

  @override
  void onReady() {
    super.onReady();
    _restore();
  }

  Future<void> _restore() async {
    final revision = _revision;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (isClosed || revision != _revision) return;
      _apply(switch (prefs.getString(_key)) {
        'dark' => ThemeMode.dark,
        'light' => ThemeMode.light,
        _ => ThemeMode.system,
      });
    } catch (_) {
      // The system theme remains enabled if local storage is unavailable.
    }
  }

  Future<void> setMode(ThemeMode value) async {
    _revision++;
    _apply(value);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, value.name);
    } catch (_) {
      // Appearance still applies for the current session.
    }
  }

  Future<void> chooseMode(ThemeMode value) async {
    final api = customerApi;
    final accountId = api.userId;
    await setMode(value);
    if (accountId == 0 || api.userId != accountId || mode.value != value) {
      return;
    }
    try {
      await api.request('/customer/preferences',
          authenticated: true, method: 'PATCH', body: {'theme': value.name});
    } catch (error) {
      if (!isClosed && api.userId == accountId) {
        Get.snackbar('Could not sync appearance', error.toString());
      }
    }
  }

  Future<void> toggleTheme() =>
      setMode(isDark.value ? ThemeMode.light : ThemeMode.dark);

  void _apply(ThemeMode value) {
    mode.value = value;
    _updateBrightness();
    Get.changeThemeMode(value);
  }

  void _updateBrightness() {
    isDark.value = mode.value == ThemeMode.dark ||
        (mode.value == ThemeMode.system &&
            WidgetsBinding.instance.platformDispatcher.platformBrightness ==
                Brightness.dark);
  }

  @override
  void didChangePlatformBrightness() => _updateBrightness();

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }
}
