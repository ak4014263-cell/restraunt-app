import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:restaurant/constant/constant.dart';
import 'package:restaurant/constant/show_toast_dialog.dart';
import 'package:restaurant/models/employee_role_model.dart';
import 'package:restaurant/models/user_model.dart';
import 'package:restaurant/services/api_config.dart';
import 'package:restaurant/services/api_service.dart';
import 'package:restaurant/utils/fire_store_utils.dart';

class AddEmployeeController extends GetxController {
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

  //

  @override
  void onInit() {
    getAllEmployeeRoles();
    super.onInit();
  }

  RxList<EmployeeRoleModel> employeeRolelList = <EmployeeRoleModel>[].obs;
  Rx<EmployeeRoleModel> selectEmployeeRole = EmployeeRoleModel().obs;

  Future<void> getAllEmployeeRoles() async {
    await FireStoreUtils.getAllEmployeeRoles(isActive: true).then(
      (value) {
        employeeRolelList.value = value;
      },
    );
    getArgument();
    isLoading.value = false;
  }

  Future<void> getArgument() async {
    dynamic argumentData = Get.arguments;
    if (argumentData != null) {
      employeeModel.value = argumentData['employeemodel'];
      if (employeeModel.value.id != null) {
        firstNameEditingController.value.text = employeeModel.value.firstName ?? '';
        lastNameEditingController.value.text = employeeModel.value.lastName ?? '';
        emailEditingController.value.text = employeeModel.value.email ?? '';
        phoneNUmberEditingController.value.text = employeeModel.value.phoneNumber ?? '';
        countryCodeEditingController.value.text = employeeModel.value.countryCode ?? '';
        countryISOCodeEditingController.value.text = employeeModel.value.countryISOCode ?? '';
        selectEmployeeRole.value = employeeRolelList.firstWhere(
          (role) => role.id == employeeModel.value.employeePermissionId,
          orElse: () => EmployeeRoleModel(),
        );
      }
    }
    isLoading.value = false;
  }

  Future<void> signUpWithEmailAndPassword() async {
    signUp();
  }

  Rx<UserModel> employeeModel = UserModel().obs;
  Future<void> signUp() async {
    ShowToastDialog.showLoader("Please wait");

    try {
      final api = ApiService();
      final isEdit = (employeeModel.value.id ?? '').isNotEmpty;
      final firstName = firstNameEditingController.value.text.trim();
      final lastName = lastNameEditingController.value.text.trim();
      final roleId = selectEmployeeRole.value.id ?? '';
      final password = passwordEditingController.value.text.trim();

      final response = isEdit
          ? await api.patch(
              '${ApiConfig.vendorStaffEmployees}/${employeeModel.value.id}',
              {
                'firstName': firstName,
                'lastName': lastName,
                if (roleId.isNotEmpty) 'employeeRoleId': roleId,
                if (password.isNotEmpty) 'password': password,
              },
            )
          : await api.post(
              ApiConfig.vendorStaffEmployees,
              {
                'firstName': firstName,
                'lastName': lastName,
                'email': emailEditingController.value.text.trim().toLowerCase(),
                'password': password,
                'phoneNumber': phoneNUmberEditingController.value.text.trim(),
                'employeeRoleId': roleId,
              },
            );

      if (api.isSuccess(response)) {
        Get.back(result: true);
        ShowToastDialog.showToast("Employee details saved successfully!");
      } else {
        ShowToastDialog.showToast(api.getErrorMessage(response));
      }
    } catch (e) {
      ShowToastDialog.showToast(e.toString());
    }

    ShowToastDialog.closeLoader();
  }
}
