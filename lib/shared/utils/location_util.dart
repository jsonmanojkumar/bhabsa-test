class LocationUtil {
  static Future<Map<String, dynamic>?> getAddressFromCoordinates(
    double latitude,
    double longitude,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    return {
      'street': 'Demo Street',
      'city': 'Bengaluru',
      'state': 'Karnataka',
      'pincode': '560001',
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  static Future<List<double>> getLatLong() async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    return [12.9716, 77.5946];
  }
}
