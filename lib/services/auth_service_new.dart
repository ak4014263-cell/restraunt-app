import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:restaurant/models/user_model.dart';
import 'package:restaurant/services/api_config.dart';
import 'package:restaurant/services/api_service.dart';
import 'package:restaurant/services/socket_service.dart';
import 'package:restaurant/utils/preferences.dart';

/// Auth Service for Restaurant App connecting to Tangzo Self-Hosted Backend
class AuthServiceNew {
  final ApiService _api = ApiService();
  final SocketService _socket = SocketService();

  Future<Map<String, dynamic>> sendOTP(String phoneNumber) async {
    try {
      final response = await _api.post(
        ApiConfig.otpSend,
        {'phone': phoneNumber},
        needsAuth: false,
      );

      if (_api.isSuccess(response)) {
        return _api.parseResponse(response);
      } else {
        throw Exception(_api.getErrorMessage(response));
      }
    } catch (e) {
      throw Exception('Failed to send OTP: $e');
    }
  }

  Future<UserModel> verifyOTP({
    required String phoneNumber,
    required String otp,
    String? countryCode,
    String? firstName,
    String? lastName,
    String? email,
    String? referralCode,
  }) async {
    try {
      final body = {
        'phone': phoneNumber,
        'otp': otp,
        'role': 'vendor',
        if (countryCode != null) 'countryCode': countryCode,
        if (firstName != null) 'firstName': firstName,
        if (lastName != null) 'lastName': lastName,
        if (email != null) 'email': email,
        if (referralCode != null) 'referralCode': referralCode,
      };

      final response = await _api.post(
        ApiConfig.otpVerify,
        body,
        needsAuth: false,
      );

      if (_api.isSuccess(response)) {
        return await _handleAuthSuccess(_api.parseResponse(response));
      } else {
        throw Exception(_api.getErrorMessage(response));
      }
    } catch (e) {
      throw Exception('Failed to verify OTP: $e');
    }
  }

  Future<UserModel> loginWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _api.post(
        ApiConfig.emailLogin,
        {
          'email': email,
          'password': password,
          'role': 'vendor',
        },
        needsAuth: false,
      );

      if (_api.isSuccess(response)) {
        return await _handleAuthSuccess(_api.parseResponse(response));
      } else {
        throw Exception(_api.getErrorMessage(response));
      }
    } catch (e) {
      throw Exception('Login failed: $e');
    }
  }

  Future<UserModel> registerWithEmail({
    required String email,
    required String password,
    required String firstName,
    String? lastName,
    String? phoneNumber,
    String? countryCode,
  }) async {
    try {
      final response = await _api.post(
        ApiConfig.emailRegister,
        {
          'email': email,
          'password': password,
          'role': 'vendor',
          'firstName': firstName,
          if (lastName != null) 'lastName': lastName,
          if (phoneNumber != null) 'phoneNumber': phoneNumber,
          if (countryCode != null) 'countryCode': countryCode,
        },
        needsAuth: false,
      );

      if (_api.isSuccess(response)) {
        return await _handleAuthSuccess(_api.parseResponse(response));
      } else {
        throw Exception(_api.getErrorMessage(response));
      }
    } catch (e) {
      throw Exception('Registration failed: $e');
    }
  }

  Future<UserModel> _handleAuthSuccess(Map<String, dynamic> data) async {
    await Preferences.setString(Preferences.accessToken, data['accessToken']);
    await Preferences.setString(Preferences.refreshToken, data['refreshToken']);

    final user = UserModel.fromJson(data['user']);
    await Preferences.setString(Preferences.userId, user.id ?? '');
    if (user.vendorID != null && user.vendorID!.isNotEmpty) {
      await Preferences.setString(Preferences.vendorId, user.vendorID!);
    }

    await _registerFCMToken();
    await _socket.connect();
    return user;
  }

  Future<UserModel?> getCurrentUser() async {
    try {
      final token = Preferences.getString(Preferences.accessToken);
      if (token.isEmpty) return null;

      final response = await _api.get(ApiConfig.me);
      if (_api.isSuccess(response)) {
        return UserModel.fromJson(_api.parseResponse(response));
      }
      return null;
    } catch (e) {
      print('Failed to get current user: $e');
      return null;
    }
  }

  Future<bool> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      final response = await _api.post(
        ApiConfig.passwordChange,
        {
          'currentPassword': oldPassword,
          'newPassword': newPassword,
        },
      );
      return _api.isSuccess(response);
    } catch (e) {
      throw Exception('Failed to change password: $e');
    }
  }

  Future<void> logout() async {
    try {
      final refreshToken = Preferences.getString(Preferences.refreshToken);
      if (refreshToken.isNotEmpty) {
        await _api.post(ApiConfig.logout, {'refreshToken': refreshToken});
      }
    } catch (e) {
      print('Logout API call failed: $e');
    } finally {
      await _api.clearSession();
      await Preferences.clearKeyData(Preferences.userId);
      await Preferences.clearKeyData(Preferences.vendorId);
      _socket.disconnect();
    }
  }

  Future<void> _registerFCMToken() async {
    try {
      final fcmToken = await FirebaseMessaging.instance.getToken();
      if (fcmToken != null) {
        await _api.patch(ApiConfig.userMe, {'fcmToken': fcmToken});
      }
    } catch (e) {
      print('Failed to register FCM token: $e');
    }
  }

  Future<bool> isLoggedIn() async {
    return Preferences.getString(Preferences.accessToken).isNotEmpty;
  }
}
