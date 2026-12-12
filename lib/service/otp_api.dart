import 'package:restaurant/models/user_model.dart';
import 'package:restaurant/services/api_config.dart';
import 'package:restaurant/services/api_service.dart';
import 'package:restaurant/utils/preferences.dart';

class OtpVerifyResult {
  final bool ok;
  final bool isNewUser;
  final UserModel? user;
  final String? message;

  OtpVerifyResult({
    required this.ok,
    this.isNewUser = false,
    this.user,
    this.message,
  });
}

/// Server-side WhatsApp OTP via self-hosted backend (/auth/otp/send & /auth/otp/verify).
class OtpApi {
  OtpApi._();

  static Future<String?> sendOtp({required String phoneNumber}) async {
    try {
      final api = ApiService();
      final response = await api.post(
        ApiConfig.otpSend,
        {'phone': phoneNumber},
        needsAuth: false,
      );
      if (api.isSuccess(response)) {
        return null;
      }
      return api.getErrorMessage(response);
    } catch (e) {
      return e.toString();
    }
  }

  static Future<OtpVerifyResult> verifyOtp({
    required String phoneNumber,
    required String otp,
    String? countryCode,
  }) async {
    try {
      final api = ApiService();
      final body = <String, dynamic>{
        'phone': phoneNumber,
        'otp': otp,
        'role': 'vendor',
        if (countryCode != null && countryCode.isNotEmpty)
          'countryCode': countryCode,
      };
      final response = await api.post(
        ApiConfig.otpVerify,
        body,
        needsAuth: false,
      );

      if (!api.isSuccess(response)) {
        return OtpVerifyResult(
          ok: false,
          message: api.getErrorMessage(response),
        );
      }

      final data = api.parseResponse(response);
      final accessToken = data['accessToken']?.toString();
      final refreshToken = data['refreshToken']?.toString();
      if (accessToken != null && accessToken.isNotEmpty) {
        await Preferences.setString(Preferences.accessToken, accessToken);
      }
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await Preferences.setString(Preferences.refreshToken, refreshToken);
      }

      UserModel? user;
      if (data['user'] is Map) {
        user = UserModel.fromJson(Map<String, dynamic>.from(data['user']));
        if (user.id != null && user.id!.isNotEmpty) {
          await Preferences.setString(Preferences.userId, user.id!);
        }
        if (user.vendorID != null && user.vendorID!.isNotEmpty) {
          await Preferences.setString(Preferences.vendorId, user.vendorID!);
        }
      }

      return OtpVerifyResult(
        ok: true,
        isNewUser: data['isNewUser'] == true,
        user: user,
      );
    } catch (e) {
      return OtpVerifyResult(ok: false, message: e.toString());
    }
  }
}
