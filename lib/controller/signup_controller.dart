import 'dart:io';

import 'package:restaurant/app/auth_screen/login_screen.dart';
import 'package:restaurant/constant/constant.dart';
import 'package:restaurant/constant/show_toast_dialog.dart';
import 'package:restaurant/models/user_model.dart';
import 'package:restaurant/services/auth_service_new.dart';
import 'package:restaurant/utils/fire_store_utils.dart';
import 'package:restaurant/utils/notification_service.dart';
import 'package:restaurant/utils/timestamp.dart';
import 'package:restaurant/utils/vendor_navigation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SignupController extends GetxController {
  Rx<TextEditingController> firstNameEditingController = TextEditingController().obs;
  Rx<TextEditingController> lastNameEditingController = TextEditingController().obs;
  Rx<TextEditingController> emailEditingController = TextEditingController().obs;
  Rx<TextEditingController> phoneNUmberEditingController = TextEditingController().obs;
  Rx<TextEditingController> countryCodeEditingController = TextEditingController(text: Constant.defaultCountryCode).obs;
  Rx<TextEditingController> countryISOCodeEditingController = TextEditingController(text: Constant.defaultCountryCode).obs;
  Rx<TextEditingController> passwordEditingController = TextEditingController().obs;
  Rx<TextEditingController> conformPasswordEditingController = TextEditingController().obs;

  RxBool passwordVisible = true.obs;
  RxBool conformPasswordVisible = true.obs;

  RxString type = "".obs;

  Rx<UserModel> userModel = UserModel().obs;

  @override
  void onInit() {
    getArgument();
    super.onInit();
  }

  void getArgument() {
    dynamic argumentData = Get.arguments;
    if (argumentData != null) {
      type.value = argumentData['type'];
      userModel.value = argumentData['userModel'];
      if (type.value == "mobileNumber" || type.value == "whatsapp") {
        phoneNUmberEditingController.value.text = userModel.value.phoneNumber.toString();
        countryCodeEditingController.value.text = userModel.value.countryCode.toString();
        countryISOCodeEditingController.value.text = userModel.value.countryISOCode.toString();
      } else if (type.value == "google" || type.value == "apple") {
        emailEditingController.value.text = userModel.value.email ?? "";
        firstNameEditingController.value.text = userModel.value.firstName ?? "";
        lastNameEditingController.value.text = userModel.value.lastName ?? "";
      }
    }
  }

  Future<void> signUpWithEmailAndPassword() async {
    signUp();
  }

  Future<void> signUp() async {
    final isSocialSignUp = type.value == "google" || type.value == "apple";
    if (!isSocialSignUp) {
      ShowToastDialog.showLoader("Please wait");
    }
    if (type.value == "google" || type.value == "apple" || type.value == "mobileNumber") {
      userModel.value.firstName = firstNameEditingController.value.text.toString();
      userModel.value.lastName = lastNameEditingController.value.text.toString();
      userModel.value.email = emailEditingController.value.text.trim().toLowerCase();
      userModel.value.phoneNumber = phoneNUmberEditingController.value.text.toString();
      userModel.value.role = Constant.userRoleVendor;
      userModel.value.fcmToken = await NotificationService.getToken();
      userModel.value.active = Constant.autoApproveRestaurant == true ? true : false;
      userModel.value.countryCode = countryCodeEditingController.value.text;
      userModel.value.countryISOCode = countryISOCodeEditingController.value.text;
      userModel.value.isDocumentVerify = Constant.isRestaurantVerification == true ? false : true;
      userModel.value.createdAt = Timestamp.now();
      userModel.value.appIdentifier = Platform.isAndroid ? 'android' : 'ios';
      userModel.value.isAutoVerify = Constant.isRestaurantVerification == true ? false : true;

      await FireStoreUtils.updateUser(userModel.value).then(
        (value) async {
          if (Constant.autoApproveRestaurant == true) {
            VendorNavigation.goAfterAuth(userModel.value);
          } else {
            ShowToastDialog.showToast("Thank you for sign up, your application is under approval so please wait till that approve.");
            Get.offAll(const LoginScreen());
          }
        },
      );
    } else {
      try {
        final registeredUser = await AuthServiceNew().registerWithEmail(
          email: emailEditingController.value.text.trim().toLowerCase(),
          password: passwordEditingController.value.text.trim(),
          firstName: firstNameEditingController.value.text.toString(),
          lastName: lastNameEditingController.value.text.toString(),
          phoneNumber: phoneNUmberEditingController.value.text.toString(),
          countryCode: countryCodeEditingController.value.text,
        );
        userModel.value.id = registeredUser.id;
        userModel.value.firstName = firstNameEditingController.value.text.toString();
        userModel.value.lastName = lastNameEditingController.value.text.toString();
        userModel.value.email = emailEditingController.value.text.trim().toLowerCase();
        userModel.value.phoneNumber = phoneNUmberEditingController.value.text.toString();
        userModel.value.role = Constant.userRoleVendor;
        userModel.value.fcmToken = await NotificationService.getToken();
        userModel.value.active = Constant.autoApproveRestaurant == true ? true : false;
        userModel.value.isDocumentVerify = Constant.isRestaurantVerification == true ? false : true;
        userModel.value.countryCode = countryCodeEditingController.value.text;
        userModel.value.countryISOCode = countryISOCodeEditingController.value.text;
        userModel.value.appIdentifier = Platform.isAndroid ? 'android' : 'ios';
        userModel.value.createdAt = Timestamp.now();
        userModel.value.provider = type.value == "whatsapp" ? 'whatsapp' : 'email';
        userModel.value.isAutoVerify = Constant.isRestaurantVerification == true ? false : true;

        await FireStoreUtils.updateUser(userModel.value).then(
          (value) async {
            if (Constant.autoApproveRestaurant == true) {
              VendorNavigation.goAfterAuth(userModel.value);
            } else {
              ShowToastDialog.showToast("Thank you for sign up, your application is under approval so please wait till that approve.");
              Get.offAll(const LoginScreen());
            }
          },
        );
      } catch (e) {
        ShowToastDialog.showToast(e.toString());
      }
    }

    if (!isSocialSignUp) {
      ShowToastDialog.closeLoader();
    }
  }
}
