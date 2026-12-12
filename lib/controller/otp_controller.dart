import 'package:get/get.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:restaurant/constant/show_toast_dialog.dart';
import 'package:restaurant/models/user_model.dart';
import 'package:restaurant/service/otp_api.dart';

class OtpController extends GetxController {
  Rx<PinInputController> otpController = PinInputController().obs;

  RxString countryCode = "".obs;
  RxString countryISOCode = "".obs;
  RxString phoneNumber = "".obs;
  RxString fullPhoneNumber = "".obs;
  RxBool isLoading = true.obs;
  Rxn<UserModel> verifiedUser = Rxn<UserModel>();
  RxBool isNewUser = false.obs;
  RxnString lastVerifyError = RxnString();

  @override
  void onInit() {
    getArgument();
    super.onInit();
  }

  void getArgument() {
    final dynamic args = Get.arguments;
    if (args != null) {
      countryCode.value = args['countryCode'] ?? '';
      countryISOCode.value = args['countryISOCode'] ?? '';
      phoneNumber.value = args['phoneNumber'] ?? '';
      fullPhoneNumber.value = args['fullPhoneNumber'] ?? '';
    }
    isLoading.value = false;
    update();
  }

  Future<bool> verifyOtp(String entered) async {
    final result = await OtpApi.verifyOtp(
      phoneNumber: fullPhoneNumber.value,
      otp: entered.trim(),
      countryCode: countryCode.value,
    );
    verifiedUser.value = result.user;
    isNewUser.value = result.isNewUser;
    lastVerifyError.value = result.message;
    return result.ok;
  }

  Future<void> sendOTP() async {
    ShowToastDialog.showLoader("Sending OTP…");
    final error = await OtpApi.sendOtp(phoneNumber: fullPhoneNumber.value);
    ShowToastDialog.closeLoader();
    if (error == null) {
      ShowToastDialog.showToast("OTP sent to your WhatsApp");
    } else {
      ShowToastDialog.showToast(error);
    }
  }
}
