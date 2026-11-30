import 'package:get/get.dart';

class SplashController extends GetxController {
  final isLoading = true.obs;

  @override
  void onInit() {
    super.onInit();
    Future.delayed(const Duration(milliseconds: 700), () {
      if (!isClosed) Get.offNamed('/onboarding');
    });
  }
}
