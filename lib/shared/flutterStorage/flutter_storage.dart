import 'package:shared_preferences/shared_preferences.dart';

class FlutterStorage {
  FlutterStorage._internal();

  static final FlutterStorage _instance = FlutterStorage._internal();

  factory FlutterStorage() => _instance;

  Future<void> writeStorage(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, value);
  }

  Future<String?> readStorage(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(key);
  }

  Future<void> removeStorageItem(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
  }
}
