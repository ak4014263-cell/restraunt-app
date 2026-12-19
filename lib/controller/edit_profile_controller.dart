import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:restaurant/constant/constant.dart';
import 'package:restaurant/constant/show_toast_dialog.dart';
import 'package:restaurant/models/user_model.dart';
import 'package:restaurant/utils/fire_store_utils.dart';

class EditProfileController extends GetxController {
  RxBool isLoading = true.obs;
  Rx<UserModel> userModel = UserModel().obs;

  Rx<TextEditingController> firstNameController = TextEditingController().obs;
  Rx<TextEditingController> lastNameController = TextEditingController().obs;
  Rx<TextEditingController> emailController = TextEditingController().obs;
  Rx<TextEditingController> phoneNumberController = TextEditingController().obs;
  Rx<TextEditingController> countryCodeController = TextEditingController(text: "+91").obs;

  @override
  void onInit() {
    getData();
    super.onInit();
  }

  Future<void> getData() async {
    await FireStoreUtils.getUserProfile(FireStoreUtils.getCurrentUid()).then((value) {
      if (value != null) {
        userModel.value = value;
        firstNameController.value.text = userModel.value.firstName ?? '';
        lastNameController.value.text = userModel.value.lastName ?? '';
        emailController.value.text = userModel.value.email ?? '';
        phoneNumberController.value.text = userModel.value.phoneNumber ?? '';
        countryCodeController.value.text = userModel.value.countryCode ?? '+91';
        profileImage.value = userModel.value.profilePictureURL ?? "";
      }
    });

    isLoading.value = false;
  }

  Future<void> saveData() async {
    ShowToastDialog.showLoader("Please wait...");
    bool ok = false;
    try {
      if (Constant().hasValidUrl(profileImage.value) == false && profileImage.value.isNotEmpty) {
        profileImage.value = await Constant.uploadUserImageToFireStorage(
          File(profileImage.value),
          "profileImage/${FireStoreUtils.getCurrentUid()}",
          File(profileImage.value).path.split('/').last,
        );
      }

      userModel.value.firstName = firstNameController.value.text.trim();
      userModel.value.lastName = lastNameController.value.text.trim();
      final emailText = emailController.value.text.trim().toLowerCase();
      userModel.value.email = emailText.isEmpty ? null : emailText;
      final phoneText = phoneNumberController.value.text.trim();
      userModel.value.phoneNumber = phoneText.isEmpty ? null : phoneText;
      userModel.value.profilePictureURL = profileImage.value;

      ok = await FireStoreUtils.updateUser(userModel.value);
      if (!ok) {
        ShowToastDialog.showToast("Failed to update profile. Please try again.");
      }
    } catch (e) {
      ShowToastDialog.showToast("Failed to update profile: $e");
    } finally {
      ShowToastDialog.closeLoader();
    }
    if (ok) {
      ShowToastDialog.showToast("Profile updated successfully");
      Get.back(result: true);
    }
  }

  final ImagePicker _imagePicker = ImagePicker();
  RxString profileImage = "".obs;

  Future pickFile({required ImageSource source}) async {
    try {
      XFile? image = await _imagePicker.pickImage(source: source);
      if (image == null) return;
      Get.back();
      profileImage.value = image.path;
    } catch (e) {
      if (source == ImageSource.camera) {
        ShowToastDialog.showToast("Camera access is not enabled. Please allow camera permission.");
      } else {
        ShowToastDialog.showToast("Storage permission is not enabled. Please allow it.");
      }
    }
  }
}
