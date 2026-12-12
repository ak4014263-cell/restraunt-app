import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:restaurant/constant/show_toast_dialog.dart';
import 'package:restaurant/services/api_service.dart';

class ChangePasswordController extends GetxController {
  RxBool isLoading = false.obs;
  Rx<TextEditingController> emailEditingController = TextEditingController().obs;

  Future<void> forgotPassword() async {
    final email = emailEditingController.value.text.trim().toLowerCase();
    try {
      if (email.isEmpty) {
        ShowToastDialog.showToast("Please enter a valid email.");
        return;
      }
      ShowToastDialog.showLoader("Please wait");
      final api = ApiService();
      final response = await api.post('/auth/forgot-password', {'email': email}, needsAuth: false);
      ShowToastDialog.closeLoader();
      if (api.isSuccess(response)) {
        ShowToastDialog.showToast('${'Reset Password link sent your'.tr} $email ${'email'.tr}');
        Get.back();
      } else {
        ShowToastDialog.showToast(api.getErrorMessage(response));
      }
    } catch (e) {
      ShowToastDialog.closeLoader();
      ShowToastDialog.showToast('An error occurred');
    }
  }
}
