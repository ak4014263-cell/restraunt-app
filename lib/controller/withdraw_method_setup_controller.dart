import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:restaurant/constant/constant.dart';
import 'package:restaurant/models/payment_model/flutter_wave_model.dart';
import 'package:restaurant/models/payment_model/paypal_model.dart';
import 'package:restaurant/models/payment_model/razorpay_model.dart';
import 'package:restaurant/models/payment_model/stripe_model.dart';
import 'package:restaurant/models/user_model.dart';
import 'package:restaurant/models/vendor_model.dart';
import 'package:restaurant/models/withdraw_method_model.dart';
import 'package:restaurant/services/api_config.dart';
import 'package:restaurant/services/api_service.dart';
import 'package:restaurant/utils/fire_store_utils.dart';

class WithdrawMethodSetupController extends GetxController {
  Rx<TextEditingController> accountNumberFlutterWave = TextEditingController().obs;
  Rx<TextEditingController> bankCodeFlutterWave = TextEditingController().obs;
  Rx<TextEditingController> emailPaypal = TextEditingController().obs;
  Rx<TextEditingController> accountIdRazorPay = TextEditingController().obs;
  Rx<TextEditingController> accountIdStripe = TextEditingController().obs;

  Rx<UserBankDetails> userBankDetails = UserBankDetails().obs;
  Rx<WithdrawMethodModel> withdrawMethodModel = WithdrawMethodModel().obs;

  RxBool isBankDetailsAdded = false.obs;

  RxBool isLoading = true.obs;
  Rx<RazorPayModel> razorPayModel = RazorPayModel().obs;
  Rx<PayPalModel> paypalDataModel = PayPalModel().obs;
  Rx<StripeModel> stripeSettingData = StripeModel().obs;
  Rx<FlutterWaveModel> flutterWaveSettingData = FlutterWaveModel().obs;

  @override
  void onInit() {
    getPaymentMethod();
    super.onInit();
  }

  RxString? userId = ''.obs;
  Future<void> getPaymentMethod() async {
    accountNumberFlutterWave.value.clear();
    bankCodeFlutterWave.value.clear();
    emailPaypal.value.clear();
    accountIdRazorPay.value.clear();
    accountIdStripe.value.clear();

    if (Constant.userModel?.role == Constant.userRoleEmployee) {
      VendorModel? vendorModel = await FireStoreUtils.getVendorById(Constant.userModel!.vendorID!);
      userId?.value = vendorModel?.author ?? '';
    } else {
      userId?.value = FireStoreUtils.getCurrentUid();
    }
    await FireStoreUtils.getWithdrawMethod(userId: userId?.value ?? '').then(
      (value) {
        if (value != null) {
          withdrawMethodModel.value = value;

          if (withdrawMethodModel.value.flutterWave != null) {
            accountNumberFlutterWave.value.text = withdrawMethodModel.value.flutterWave!.accountNumber ?? '';
            bankCodeFlutterWave.value.text = withdrawMethodModel.value.flutterWave!.bankCode ?? '';
          }

          if (withdrawMethodModel.value.paypal != null) {
            emailPaypal.value.text = withdrawMethodModel.value.paypal!.email ?? '';
          }

          if (withdrawMethodModel.value.razorpay != null) {
            accountIdRazorPay.value.text = withdrawMethodModel.value.razorpay!.accountId ?? '';
          }
          if (withdrawMethodModel.value.stripe != null) {
            accountIdStripe.value.text = withdrawMethodModel.value.stripe!.accountId ?? '';
          }
        }
      },
    );
    await getPaymentSettings();
    isLoading.value = false;
  }

  Future<void> getPaymentSettings() async {
    if (Constant.userModel?.role == Constant.userRoleEmployee) {
      UserModel? owner = await FireStoreUtils.getUserById(userId?.value ?? '');
      if (owner?.userBankDetails != null) {
        userBankDetails.value = owner?.userBankDetails ?? UserBankDetails();
        isBankDetailsAdded.value = userBankDetails.value.accountNumber.isNotEmpty;
      }
    } else {
      if (Constant.userModel?.userBankDetails != null) {
        userBankDetails.value = Constant.userModel!.userBankDetails!;
        isBankDetailsAdded.value = userBankDetails.value.accountNumber.isNotEmpty;
      }
    }

    try {
      final res = await ApiService().get(ApiConfig.settings, needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        if (data['razorpaySettings'] is Map) {
          razorPayModel.value = RazorPayModel.fromJson(Map<String, dynamic>.from(data['razorpaySettings']));
        }
        if (data['paypalSettings'] is Map) {
          paypalDataModel.value = PayPalModel.fromJson(Map<String, dynamic>.from(data['paypalSettings']));
        }
        if (data['stripeSettings'] is Map) {
          stripeSettingData.value = StripeModel.fromJson(Map<String, dynamic>.from(data['stripeSettings']));
        }
        if (data['flutterWave'] is Map) {
          flutterWaveSettingData.value = FlutterWaveModel.fromJson(Map<String, dynamic>.from(data['flutterWave']));
        }
      }
    } catch (e) {
      debugPrint(e.toString());
    }
    isLoading.value = false;
  }
}
