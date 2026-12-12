import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:restaurant/constant/constant.dart';
import 'package:restaurant/constant/show_toast_dialog.dart';
import 'package:restaurant/models/user_model.dart';
import 'package:restaurant/models/vendor_model.dart';
import 'package:restaurant/services/api_config.dart';
import 'package:restaurant/services/api_service.dart';
import 'package:restaurant/utils/fire_store_utils.dart';

class AddDriverController extends GetxController {
  RxBool isLoading = true.obs;
  Rx<TextEditingController> firstNameEditingController = TextEditingController().obs;
  Rx<TextEditingController> lastNameEditingController = TextEditingController().obs;
  Rx<TextEditingController> emailEditingController = TextEditingController().obs;
  Rx<TextEditingController> phoneNUmberEditingController = TextEditingController().obs;
  Rx<TextEditingController> countryCodeEditingController = TextEditingController(text: Constant.defaultCountryCode).obs;
  Rx<TextEditingController> countryISOCodeEditingController = TextEditingController(text: Constant.defaultCountryCode).obs;
  Rx<TextEditingController> passwordEditingController = TextEditingController().obs;
  RxBool passwordVisible = true.obs;
  Rx<TextEditingController> conformPasswordEditingController = TextEditingController().obs;
  RxBool conformPasswordVisible = true.obs;
  Rx<VendorModel> vendorModel = VendorModel().obs;

  @override
  void onInit() {
    getArgument();
    super.onInit();
  }

  Future<void> getArgument() async {
    dynamic argumentData = Get.arguments;
    if (argumentData != null) {
      driverModel.value = argumentData['driverModel'];
      if (driverModel.value.id != null) {
        firstNameEditingController.value.text = driverModel.value.firstName ?? '';
        lastNameEditingController.value.text = driverModel.value.lastName ?? '';
        emailEditingController.value.text = driverModel.value.email ?? '';
        phoneNUmberEditingController.value.text = driverModel.value.phoneNumber ?? '';
        countryCodeEditingController.value.text = driverModel.value.countryCode ?? '';
        countryISOCodeEditingController.value.text = driverModel.value.countryISOCode ?? '';
      }
    }
    await FireStoreUtils.getVendorById(Constant.userModel!.vendorID.toString()).then((value) {
      if (value != null) {
        vendorModel.value = value;
      }
    });
    isLoading.value = false;
  }

  Future<void> signUpWithEmailAndPassword() async {
    signUp();
  }

  Rx<UserModel> driverModel = UserModel().obs;
  Future<Null> signUp() async {
    ShowToastDialog.showLoader("Please wait");

    try {
      final api = ApiService();
      final isEdit = driverModel.value.id != null && driverModel.value.id!.isNotEmpty;
      final password = passwordEditingController.value.text.trim();
      final response = isEdit
          ? await api.patch(
              '${ApiConfig.vendorStaffEmployees}/${driverModel.value.id}',
              {
                'firstName': firstNameEditingController.value.text.trim(),
                'lastName': lastNameEditingController.value.text.trim(),
                if (password.isNotEmpty) 'password': password,
              },
            )
          : await api.post(
              ApiConfig.vendorStaffDrivers,
              {
                'firstName': firstNameEditingController.value.text.trim(),
                'lastName': lastNameEditingController.value.text.trim(),
                'email': emailEditingController.value.text.trim().toLowerCase(),
                'phoneNumber': phoneNUmberEditingController.value.text.trim(),
                'password': password,
              },
            );

      if (api.isSuccess(response)) {
        final data = api.parseResponse(response);
        if (data['id'] != null) {
          driverModel.value = UserModel.fromJson(Map<String, dynamic>.from(data));
        }
        Get.back(result: true);
        ShowToastDialog.showToast("Delivery man details saved successfully!");
      } else {
        ShowToastDialog.showToast(api.getErrorMessage(response));
      }
    } catch (e) {
      ShowToastDialog.showToast(e.toString());
    }

    ShowToastDialog.closeLoader();
  }
}
