import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:restaurant/app/dash_board_screens/dash_board_screen.dart';
import 'package:restaurant/constant/constant.dart';
import 'package:restaurant/constant/show_toast_dialog.dart';
import 'package:restaurant/models/user_model.dart';
import 'package:restaurant/services/api_service.dart';
import 'package:restaurant/services/auth_service_new.dart';
import 'package:restaurant/utils/fire_store_utils.dart';
import 'package:restaurant/utils/notification_service.dart';
import 'package:restaurant/utils/preferences.dart';
import 'package:restaurant/utils/vendor_navigation.dart';
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

class LoginController extends GetxController {
  static const String _googleWebClientId = '728732933030-060cg97kmedeo6hbb84ocgms5e4lo267.apps.googleusercontent.com';
  static const List<String> _googleScopes = ['email', 'profile'];
  static bool _googleSignInInitialized = false;

  //Owner
  Rx<TextEditingController> emailEditingControllerOwner = TextEditingController().obs;
  Rx<TextEditingController> passwordEditingControllerOwner = TextEditingController().obs;
  RxBool passwordVisibleOwner = true.obs;

  RxInt selectedTabbar = 0.obs;

//employee
  Rx<TextEditingController> emailEditingControllerEmployee = TextEditingController().obs;
  Rx<TextEditingController> passwordEditingControllerEmployee = TextEditingController().obs;
  RxBool passwordVisible = true.obs;


  Future<void> onwerloginWithEmailAndPassword() async {
    ShowToastDialog.showLoader("Please wait.");
    try {
      final userModel = await AuthServiceNew().loginWithEmail(
        email: emailEditingControllerOwner.value.text.toLowerCase().trim(),
        password: passwordEditingControllerOwner.value.text.trim(),
      );

      if (userModel.role == Constant.userRoleVendor) {
        if (userModel.active == true) {
          Constant.userModel = userModel;
          VendorNavigation.goAfterAuth(userModel);
        } else {
          await AuthServiceNew().logout();
          ShowToastDialog.showToast("This user is disable please contact to administrator");
        }
      } else {
        await AuthServiceNew().logout();
        ShowToastDialog.showToast("This user is not created in restaurant application.");
      }
    } catch (e) {
      ShowToastDialog.showToast(e.toString().replaceFirst('Exception: ', ''));
    }
    ShowToastDialog.closeLoader();
  }

  Future<void> loginWithGoogle() async {
    final googleUser = await signInWithGoogle();
    if (googleUser == null) {
      return;
    }

    final email = googleUser.email.toLowerCase();
    final idToken = googleUser.authentication.idToken;
    final displayName = googleUser.displayName?.trim() ?? '';
    final nameParts = displayName.isNotEmpty ? displayName.split(RegExp(r'\s+')) : <String>[];
    final firstName = nameParts.isNotEmpty ? nameParts.first : null;
    final lastName = nameParts.length > 1 ? nameParts.sublist(1).join(' ') : null;

    await _completeSocialLogin(
      {
        'idToken': idToken,
        'email': email,
        'firstName': firstName,
        'lastName': lastName,
        'profilePictureUrl': googleUser.photoUrl,
        'provider': 'google',
        'role': 'vendor',
      },
      providerLabel: 'Google',
    );
  }

  Future<void> loginWithApple() async {
    ShowToastDialog.showLoader("please wait...");
    await signInWithApple().then((value) async {
      ShowToastDialog.closeLoader();
      if (value != null) {
        AuthorizationCredentialAppleID appleCredential = value['appleCredential'];
        final email = appleCredential.email?.toLowerCase();
        await _completeSocialLogin(
          {
            'idToken': appleCredential.identityToken,
            'email': email,
            'firstName': appleCredential.givenName,
            'lastName': appleCredential.familyName,
            'profilePictureUrl': null,
            'provider': 'apple',
            'role': 'vendor',
          },
          providerLabel: 'Apple',
        );
      }
    });
  }

  Future<void> _completeSocialLogin(
    Map<String, dynamic> payload, {
    required String providerLabel,
  }) async {
    try {
      final api = ApiService();
      final response = await api.post('/auth/social', payload, needsAuth: false);
      if (api.isSuccess(response)) {
        final data = api.parseResponse(response);
        if (data['accessToken'] != null) {
          await Preferences.setString(Preferences.accessToken, data['accessToken'].toString());
        }
        if (data['refreshToken'] != null) {
          await Preferences.setString(Preferences.refreshToken, data['refreshToken'].toString());
        }
        if (data['user'] != null) {
          final userModel = UserModel.fromJson(Map<String, dynamic>.from(data['user']));
          await Preferences.setString(Preferences.userId, userModel.id ?? '');
          if (userModel.vendorID != null && userModel.vendorID!.isNotEmpty) {
            await Preferences.setString(Preferences.vendorId, userModel.vendorID!);
          }
          Constant.userModel = userModel;
          if (userModel.role == Constant.userRoleVendor) {
            if (userModel.active == true) {
              userModel.fcmToken = await NotificationService.getToken();
              await FireStoreUtils.updateUser(userModel);
              VendorNavigation.goAfterAuth(userModel);
            } else {
              await AuthServiceNew().logout();
              ShowToastDialog.showToast("This user is disable please contact to administrator");
            }
          } else {
            await AuthServiceNew().logout();
          }
          return;
        }
      }
      if (response.statusCode == 404 || response.statusCode == 501) {
        ShowToastDialog.showToast(
          "$providerLabel sign-in is not configured on this server. Please login with email or WhatsApp.",
        );
        return;
      }
      ShowToastDialog.showToast(api.getErrorMessage(response));
    } catch (e) {
      ShowToastDialog.showToast("$providerLabel sign-in failed. Please login with email or WhatsApp.");
    }
  }

  Future<void> _ensureGoogleSignInInitialized() async {
    if (_googleSignInInitialized) {
      return;
    }
    await GoogleSignIn.instance.initialize(
      serverClientId: _googleWebClientId,
    );
    _googleSignInInitialized = true;
  }

  Future<GoogleSignInAccount?> signInWithGoogle() async {
    try {
      await _ensureGoogleSignInInitialized();

      await GoogleSignIn.instance.signOut();

      final GoogleSignInAccount googleUser = await GoogleSignIn.instance.authenticate(
        scopeHint: _googleScopes,
      );
      if (googleUser.id.isEmpty) {
        return null;
      }

      final GoogleSignInAuthentication googleAuth = googleUser.authentication;
      if (googleAuth.idToken == null || googleAuth.idToken!.isEmpty) {
        debugPrint("Google Sign-In Error: idToken is null");
        ShowToastDialog.showToast("Google sign-in failed. Please try again.");
        return null;
      }

      return googleUser;
    } on GoogleSignInException catch (e) {
      debugPrint("Google Sign-In Error: $e");
      final message = e.toString();
      if (message.contains('Account reauth failed') ||
          message.contains('ApiException: 10') ||
          message.contains('DEVELOPER_ERROR')) {
        ShowToastDialog.showToast(
          "Google sign-in config error: verify Play App signing SHA-1 is configured, then upload a new build.",
        );
      } else if (e.code != GoogleSignInExceptionCode.canceled) {
        ShowToastDialog.showToast("Google sign-in failed. Please try again.");
      }
      return null;
    } catch (e) {
      debugPrint("Google Sign-In Error: $e");
      ShowToastDialog.showToast("Google sign-in failed. Please try again.");
      return null;
    }
  }

  String sha256ofString(String input) {
    final bytes = utf8.encode(input);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  Future<Map<String, dynamic>?> signInWithApple() async {
    try {
      final rawNonce = generateNonce();
      final nonce = sha256ofString(rawNonce);

      // Request credential for the currently signed in Apple account.
      AuthorizationCredentialAppleID appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: nonce,
      );
      return {"appleCredential": appleCredential};
    } catch (e) {
      debugPrint(e.toString());
    }
    return null;
  }

  Future<void> employeeloginWithEmailAndPassword() async {
    ShowToastDialog.showLoader("Please wait.");
    try {
      final userModel = await AuthServiceNew().loginWithEmail(
        email: emailEditingControllerEmployee.value.text.toLowerCase().trim(),
        password: passwordEditingControllerEmployee.value.text.trim(),
      );
      if (userModel.role == Constant.userRoleEmployee) {
        if (userModel.active == true) {
          Constant.userModel = userModel;
          Get.offAll(const DashBoardScreen());
        } else {
          await AuthServiceNew().logout();
          ShowToastDialog.showToast("This user is disable please contact to administrator");
        }
      } else {
        await AuthServiceNew().logout();
        ShowToastDialog.showToast("This user is not created in restaurant application.");
      }
    } catch (e) {
      ShowToastDialog.showToast(e.toString().replaceFirst('Exception: ', ''));
    }
    ShowToastDialog.closeLoader();
  }
}
