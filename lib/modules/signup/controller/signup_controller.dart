import '../../../storefront/storefront_firebase.dart';
import '../../../storefront/legacy_api.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SignUpController extends GetxController {
  final referralController =
      TextEditingController(text: Get.parameters['ref'] ?? '');
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  final isPasswordVisible = false.obs;
  final isConfirmPasswordVisible = false.obs;
  final isLoading = false.obs;
  final agreeToTerms = false.obs;

  void togglePasswordVisibility() {
    isPasswordVisible.toggle();
  }

  void toggleConfirmPasswordVisibility() {
    isConfirmPasswordVisible.toggle();
  }

  bool validateForm() {
    if (nameController.text.isEmpty) {
      Get.snackbar('Error', 'Please enter your name');
      return false;
    }
    if (emailController.text.isEmpty) {
      Get.snackbar('Error', 'Please enter your email');
      return false;
    }
    if (phoneController.text.isEmpty) {
      Get.snackbar('Error', 'Please enter your phone number');
      return false;
    }
    if (passwordController.text.isEmpty) {
      Get.snackbar('Error', 'Please enter your password');
      return false;
    }
    if (passwordController.text != confirmPasswordController.text) {
      Get.snackbar('Error', 'Passwords do not match');
      return false;
    }
    if (!agreeToTerms.value) {
      Get.snackbar('Error', 'Please agree to terms and conditions');
      return false;
    }
    return true;
  }

  Future<void> signUp() async {
    if (!validateForm()) return;

    isLoading.value = true;
    try {
      final names = nameController.text.trim().split(RegExp(r'\s+'));
      await customerApi.request('/users/create', method: 'POST', body: {
        'firstName': names.first,
        'lastName': names.skip(1).join(' '),
        'email': emailController.text.trim(),
        'phone': phoneController.text.trim(),
        'password': passwordController.text,
        if (referralController.text.trim().isNotEmpty)
          'referredBy': referralController.text.trim(),
      });
      await customerApi.signIn(
          emailController.text.trim(), passwordController.text);
      Get.snackbar('Success', 'Account created successfully');
      Get.offNamed('/home');
    } catch (e) {
      Get.snackbar('Unable to create account', e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> signUpWithGoogle() async {
    if (isLoading.value) return;
    if (!agreeToTerms.value) {
      Get.snackbar('Terms required', 'Accept the terms to continue.');
      return;
    }
    isLoading.value = true;
    try {
      final token = await googleCustomerToken();
      if (token == null) return;
      await customerApi.signInWithGoogle(token,
          phone: phoneController.text.trim(),
          referral: referralController.text.trim());
      Get.offAllNamed('/home');
    } catch (error) {
      Get.snackbar('Google sign-in unavailable', error.toString());
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    referralController.dispose();
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.onClose();
  }
}
