import '../../../storefront/legacy_api.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import '../../../shared/demo/demo_account_store.dart';
import '../../../shared/utils/location_util.dart';

class AddressController extends GetxController {
  static AddressController ensureInitialized() {
    if (Get.isRegistered<AddressController>()) {
      return Get.find<AddressController>();
    }
    return Get.put(AddressController(), permanent: true);
  }

  final RxBool isFormVisible = false.obs;
  final RxString selectedType = 'Home'.obs;
  String? _editingId;

  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final streetController = TextEditingController();
  final buildingController = TextEditingController();
  final landmarkController = TextEditingController();
  final cityController = TextEditingController();
  final stateController = TextEditingController();
  final pincodeController = TextEditingController();

  final RxList<Map<String, dynamic>> addresses = DemoAccountStore.addresses;

  @override
  void onInit() {
    super.onInit();
    DemoAccountStore.loadAddresses().catchError((Object error) {
      Get.snackbar('Unable to load addresses', error.toString());
    });
  }

  Map<String, dynamic>? get selectedAddress {
    for (final address in addresses) {
      if (address['isDefault'] == true) return address;
    }
    return addresses.isEmpty ? null : addresses.first;
  }

  @override
  void onClose() {
    nameController.dispose();
    phoneController.dispose();
    streetController.dispose();
    buildingController.dispose();
    landmarkController.dispose();
    cityController.dispose();
    stateController.dispose();
    pincodeController.dispose();
    super.onClose();
  }

  void toggleForm() {
    isFormVisible.value = !isFormVisible.value;
  }

  void hideForm() {
    isFormVisible.value = false;
  }

  void selectType(String type) {
    selectedType.value = type;
  }

  Future<void> fillAddressFromCoordinates(
    double latitude,
    double longitude,
  ) async {
    final address = await LocationUtil.getAddressFromCoordinates(
      latitude,
      longitude,
    );
    if (address == null) {
      Get.snackbar(
        'Address not found',
        'Please enter the address details manually.',
        duration: const Duration(seconds: 2),
      );
      return;
    }

    streetController.text = address['street'] ?? '';
    cityController.text = address['city'] ?? '';
    stateController.text = address['state'] ?? '';
    pincodeController.text = address['pincode'] ?? '';

    if (address.values.any((value) => value.isEmpty)) {
      Get.snackbar(
        'Location added',
        'Review the address and complete any missing fields before saving.',
        duration: const Duration(seconds: 3),
      );
    } else {
      Get.snackbar(
        'Location added',
        'Review or edit the filled address before saving.',
        duration: const Duration(seconds: 2),
      );
    }
  }

  Future<void> useCurrentLocation() async {
    isFormVisible.value = true;
    try {
      final coordinates = await LocationUtil.getLatLong();
      if (coordinates.length < 2) {
        throw StateError('Current location is unavailable.');
      }
      await fillAddressFromCoordinates(
        (coordinates[0] as num).toDouble(),
        (coordinates[1] as num).toDouble(),
      );
    } catch (_) {
      Get.snackbar(
        'Location unavailable',
        'Allow location access or choose a point on the map.',
        duration: const Duration(seconds: 2),
      );
    }
  }

  void clearForm() {
    nameController.clear();
    phoneController.clear();
    streetController.clear();
    buildingController.clear();
    landmarkController.clear();
    cityController.clear();
    stateController.clear();
    pincodeController.clear();
    selectedType.value = 'Home';
  }

  Future<bool> saveAddress() async {
    if (nameController.text.trim().isEmpty ||
        phoneController.text.trim().isEmpty ||
        streetController.text.trim().isEmpty ||
        cityController.text.trim().isEmpty ||
        stateController.text.trim().isEmpty ||
        pincodeController.text.trim().isEmpty) {
      Get.snackbar(
        'Missing Details',
        'Please fill all address fields',
        duration: const Duration(milliseconds: 1400),
      );
      return false;
    }

    try {
      final editingId = _editingId;
      await customerApi.request(
          editingId == null
              ? '/addresses/createAddress'
              : '/addresses/updateAddressById',
          method: 'POST',
          authenticated: true,
          body: {
            if (editingId != null) 'id': int.parse(editingId),
            'addressType': selectedType.value.toUpperCase(),
            'recipientName': nameController.text.trim(),
            'phone': phoneController.text.trim(),
            'addressLine1': streetController.text.trim(),
            'addressLine2': buildingController.text.trim(),
            'landmark': landmarkController.text.trim(),
            'city': cityController.text.trim(),
            'state': stateController.text.trim(),
            'postalCode': pincodeController.text.trim(),
            'isDefault': addresses.isEmpty ||
                addresses.any((row) =>
                    row['id'] == editingId && row['isDefault'] == true),
          });
      await DemoAccountStore.loadAddresses();
      _editingId = null;
      clearForm();
      hideForm();
      Get.snackbar('Address saved', 'Your address has been saved.');
      return true;
    } catch (error) {
      Get.snackbar('Unable to save address', error.toString());
      return false;
    }
  }

  void addAddress() {
    toggleForm();
  }

  void editAddress(String addressId) {
    final row = addresses.firstWhereOrNull((row) => row['id'] == addressId);
    if (row == null) return;
    _editingId = addressId;
    nameController.text = row['name']?.toString() ?? '';
    phoneController.text = row['phone']?.toString() ?? '';
    streetController.text = row['street']?.toString() ?? '';
    buildingController.text = row['building']?.toString() ?? '';
    landmarkController.text = row['landmark']?.toString() ?? '';
    cityController.text = row['city']?.toString() ?? '';
    stateController.text = row['state']?.toString() ?? '';
    pincodeController.text = row['pincode']?.toString() ?? '';
    final type = row['type']?.toString().toLowerCase() ?? '';
    selectedType.value =
        type.isEmpty ? 'Home' : '${type[0].toUpperCase()}${type.substring(1)}';
    isFormVisible.value = true;
  }

  Future<void> deleteAddress(String addressId) async {
    await _changeAddress(
        '/addresses/deleteAddressById', {'id': int.parse(addressId)});
  }

  Future<void> setDefaultAddress(String addressId) async {
    await _changeAddress('/addresses/updateAddressById',
        {'id': int.parse(addressId), 'isDefault': true});
  }

  Future<void> _changeAddress(String path, Map<String, dynamic> body) async {
    try {
      await customerApi.request(path,
          method: 'POST', authenticated: true, body: body);
      await DemoAccountStore.loadAddresses();
    } catch (error) {
      Get.snackbar('Unable to update address', error.toString());
    }
  }
}
