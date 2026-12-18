import 'dart:async';
import 'package:restaurant/app/auth_screen/login_screen.dart';
import 'package:restaurant/app/dash_board_screens/app_not_access_screen.dart';
import 'package:restaurant/app/dash_board_screens/dash_board_screen.dart';
import 'package:restaurant/app/help_support_screen/help_support_screen.dart';
import 'package:restaurant/app/maintenance_mode_screen/maintenance_mode_screen.dart';
import 'package:restaurant/app/on_boarding_screen.dart';
import 'package:restaurant/constant/constant.dart';
import 'package:get/get.dart';
import 'package:restaurant/models/vendor_model.dart';
import 'package:restaurant/services/auth_service_new.dart';
import 'package:restaurant/services/socket_service.dart';
import 'package:restaurant/utils/fire_store_utils.dart';
import 'package:restaurant/utils/notification_service.dart';
import 'package:restaurant/utils/preferences.dart';
import 'package:restaurant/utils/vendor_navigation.dart';

class SplashController extends GetxController {
  @override
  void onInit() {
    // Remove artificial delay - redirect immediately
    redirectScreen();
    super.onInit();
  }

  Future<void> redirectScreen() async {
    try {
      if (await FireStoreUtils.isMaintenanceMode().timeout(const Duration(seconds: 5), onTimeout: () => false) == true) {
        Get.offAll(() => MaintenanceModeScreen());
        return;
      }
      if (Preferences.getBoolean(Preferences.isClickOnNotification) == true) {
        Get.to(HelpSupportScreen(isNavigateViaNotification: true));
        return;
      }
      if (Preferences.getBoolean(Preferences.isFinishOnBoardingKey) == false) {
        Get.offAll(const OnBoardingScreen());
        return;
      }

      bool explicitlyDenied = false;
      final authService = AuthServiceNew();
      if (await authService.isLoggedIn()) {
        final userModel = await authService.getCurrentUser().timeout(const Duration(seconds: 8), onTimeout: () => null);
        if (userModel != null) {
          if (userModel.active == true &&
              (userModel.role == Constant.userRoleVendor || userModel.role == Constant.userRoleEmployee)) {
            Constant.userModel = userModel;
            // Connect socket non-blockingly so a slow socket never stalls splash navigation.
            // ignore: unawaited_futures
            SocketService().connect();
            if (userModel.role == Constant.userRoleVendor) {
              VendorNavigation.goAfterAuth(userModel);
            } else {
              Get.offAll(const DashBoardScreen());
            }
            return;
          } else {
            explicitlyDenied = true;
          }
        }
      }

      bool isLogin = await FireStoreUtils.isLogin();
      if (isLogin == true) {
        final value = await FireStoreUtils.getUserProfile(FireStoreUtils.getCurrentUid())
            .timeout(const Duration(seconds: 8), onTimeout: () => null);
        if (value != null) {
          Constant.userModel = value;
          if (Constant.userModel?.role == Constant.userRoleVendor) {
            if (Constant.userModel?.active == true) {
              final token = await NotificationService.getToken();
              Constant.userModel?.fcmToken = token;
              await FireStoreUtils.updateFcmTokenIfChanged(
                userId: Constant.userModel?.id ?? FireStoreUtils.getCurrentUid(),
                token: token,
              );
              VendorNavigation.goAfterAuth(Constant.userModel!);
              return;
            }
          } else if (Constant.userModel?.role == Constant.userRoleEmployee) {
            if (Constant.userModel?.active == true) {
              final token = await NotificationService.getToken();
              Constant.userModel?.fcmToken = token;
              await FireStoreUtils.updateFcmTokenIfChanged(
                userId: Constant.userModel?.id ?? FireStoreUtils.getCurrentUid(),
                token: token,
              );
              VendorModel? vendor = await FireStoreUtils.getVendorById(Constant.userModel!.vendorID ?? '');
              bool isPlanExpire = false;
              if (vendor?.subscriptionPlan?.id != null) {
                if (vendor?.subscriptionExpiryDate == null) {
                  isPlanExpire = vendor?.subscriptionPlan?.expiryDay != '-1';
                } else {
                  DateTime expiryDate = vendor!.subscriptionExpiryDate!.toDate();
                  isPlanExpire = expiryDate.isBefore(DateTime.now());
                }
              } else {
                isPlanExpire = true;
              }
              if (vendor?.subscriptionPlanId == null || isPlanExpire == true) {
                if (Constant.adminCommission?.isEnabled == false && Constant.isSubscriptionModelApplied == false) {
                  Get.offAll(const DashBoardScreen());
                  return;
                }
              } else if (vendor!.subscriptionPlan?.features?.restaurantMobileApp == true) {
                Get.offAll(const DashBoardScreen());
                return;
              }
              Get.offAll(const AppNotAccessScreen());
              return;
            }
          }
        }
      }

      // Do not force-logout on transient network timeouts/errors if tokens are still saved.
      if (!explicitlyDenied &&
          Preferences.getString(Preferences.accessToken).isNotEmpty &&
          Preferences.getString(Preferences.userId).isNotEmpty) {
        // ignore: unawaited_futures
        SocketService().connect();
        Get.offAll(const DashBoardScreen());
        return;
      }

      await AuthServiceNew().logout();
      Get.offAll(const LoginScreen());
    } catch (_) {
      if (Preferences.getString(Preferences.accessToken).isNotEmpty &&
          Preferences.getString(Preferences.userId).isNotEmpty) {
        Get.offAll(const DashBoardScreen());
        return;
      }
      await AuthServiceNew().logout();
      Get.offAll(const LoginScreen());
    }
  }
}
