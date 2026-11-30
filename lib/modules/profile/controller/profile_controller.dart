import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../shared/demo/demo_account_store.dart';
import '../../../storefront/legacy_api.dart';
import '../../../storefront/store_api.dart';

class ProfileController extends GetxController {
  final picker = ImagePicker();
  final isLoading = true.obs;
  final rewardPoints = RxnInt();

  @override
  void onInit() {
    super.onInit();
    getProfileData();
  }

  Future<void> getProfileData() async {
    try {
      if (await DemoAccountStore.restoreSession() != null) {
        await customerApi.profile();
        try {
          final rewards = object(await customerApi.request('/customer/rewards',
              authenticated: true));
          if (!isClosed) rewardPoints.value = integer(rewards['points']);
        } catch (_) {
          // Profile information remains available if rewards cannot be loaded.
        }
      }
    } catch (error) {
      if (!isClosed) Get.snackbar('Unable to load profile', error.toString());
    } finally {
      if (!isClosed) isLoading.value = false;
    }
  }

  Future<void> getImageFromGallery() => _upload(ImageSource.gallery);
  Future<void> getImageFromCamera() => _upload(ImageSource.camera);

  Future<void> _upload(ImageSource source) async {
    if (isLoading.value) return;
    if (customerApi.userId == 0) {
      Get.toNamed('/login');
      return;
    }
    isLoading.value = true;
    try {
      final photo = await picker.pickImage(source: source);
      if (photo == null || isClosed) return;
      if (await photo.length() > 5 * 1024 * 1024) {
        Get.snackbar('Image too large', 'Choose an image up to 5 MB.');
        return;
      }
      await customerApi.uploadProfileImage(
          await photo.readAsBytes(), photo.name);
    } catch (error) {
      if (!isClosed) Get.snackbar('Unable to upload photo', error.toString());
    } finally {
      if (!isClosed) isLoading.value = false;
    }
  }
}
