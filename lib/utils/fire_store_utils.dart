import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:http/http.dart' as http;
import 'package:mime/mime.dart';
import 'package:restaurant/app/chat_screens/ChatVideoContainer.dart';
import 'package:restaurant/constant/constant.dart';
import 'package:restaurant/constant/show_toast_dialog.dart';
import 'package:restaurant/services/api_config.dart';
import 'package:restaurant/services/api_service.dart';
import 'package:restaurant/models/AttributesModel.dart';
import 'package:restaurant/models/admin_commission.dart';
import 'package:restaurant/models/advertisement_model.dart';
import 'package:restaurant/models/conversation_model.dart';
import 'package:restaurant/models/driver_cashback_model.dart';
import 'package:restaurant/models/dine_in_booking_model.dart';
import 'package:restaurant/models/document_model.dart';
import 'package:restaurant/models/driver_document_model.dart';
import 'package:restaurant/models/email_template_model.dart';
import 'package:restaurant/models/coupon_model.dart';
import 'package:restaurant/models/employee_role_model.dart';
import 'package:restaurant/models/inbox_model.dart';
import 'package:restaurant/models/mail_setting.dart';
import 'package:restaurant/models/notification_model.dart';
import 'package:restaurant/models/on_boarding_model.dart';
import 'package:restaurant/models/order_model.dart';
import 'package:restaurant/models/product_model.dart';
import 'package:restaurant/models/rating_model.dart';
import 'package:restaurant/models/referral_model.dart';
import 'package:restaurant/models/review_attribute_model.dart';
import 'package:restaurant/models/story_model.dart';
import 'package:restaurant/models/subscription_history.dart';
import 'package:restaurant/models/subscription_plan_model.dart';
import 'package:restaurant/models/tax_model.dart';
import 'package:restaurant/models/user_model.dart';
import 'package:restaurant/models/vendor_category_model.dart';
import 'package:restaurant/models/vendor_model.dart';
import 'package:restaurant/models/wallet_transaction_model.dart';
import 'package:restaurant/models/withdraw_method_model.dart';
import 'package:restaurant/models/withdrawal_model.dart';
import 'package:restaurant/models/zone_model.dart';
import 'package:restaurant/service/audio_player_service.dart';
import 'package:restaurant/services/menu_cache_repository.dart';
import 'package:restaurant/services/settings_api.dart';
import 'package:restaurant/themes/app_them_data.dart';
import 'package:restaurant/utils/preferences.dart';
import 'package:restaurant/utils/timestamp.dart';
import 'package:uuid/uuid.dart';
import 'package:video_compress/video_compress.dart';

class FireStoreUtils {
  FireStoreUtils._privateConstructor();

  static final FireStoreUtils instance = FireStoreUtils._privateConstructor();

  static String getCurrentUid() {
    final storedUid = Preferences.getString(Preferences.userId);
    if (storedUid.isNotEmpty) return storedUid;
    return Constant.userModel?.id ?? '';
  }

  static Future<bool> isLogin() async {
    return Preferences.getString(Preferences.accessToken).isNotEmpty;
  }

  static Future<bool> isMaintenanceMode() async {
    try {
      final res = await ApiService().get(ApiConfig.settings, needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        final maint = data['maintenance_mode_settings'] ?? data['maintenanceModeSettings'];
        if (maint is Map) return maint['restaurantApp'] == true;
      }
    } catch (e) {
      log("isMaintenanceMode error: $e");
    }
    return false;
  }

  static dynamic _decodeList(http.Response res, {List<String> keys = const ['items', 'data']}) {
    if (res.body.isEmpty) return null;
    final decoded = jsonDecode(res.body);
    if (decoded is List) return decoded;
    if (decoded is Map) {
      for (final k in keys) {
        if (decoded[k] is List) return decoded[k];
      }
    }
    return null;
  }

  static Future<bool> userExistOrNot(String uid) async {
    try {
      final res = await ApiService().get(ApiConfig.me);
      return ApiService().isSuccess(res);
    } catch (e) {
      log("Failed to check user exist: $e");
      return false;
    }
  }

  static Future<UserModel?> getUserProfile(String uuid) async {
    try {
      final res = await ApiService().get(ApiConfig.me);
      if (ApiService().isSuccess(res)) {
        final userModel = UserModel.fromJson(ApiService().parseResponse(res));
        Constant.userModel = userModel;
        if (userModel.employeePermissionId != null && userModel.employeePermissionId!.isNotEmpty) {
          Constant.employeeRoleModel = await FireStoreUtils.getEmployeeRoleById(userModel.employeePermissionId!);
        }
        return userModel;
      }
    } catch (e) {
      log("Failed to get user profile: $e");
    }
    return null;
  }

  static Future<UserModel?> getUserById(String uuid) async {
    if (uuid.isEmpty) return null;
    try {
      if (uuid == getCurrentUid()) {
        final res = await ApiService().get(ApiConfig.me);
        if (ApiService().isSuccess(res)) {
          return UserModel.fromJson(ApiService().parseResponse(res));
        }
      }
    } catch (e) {
      log("getUserById error: $e");
    }
    return null;
  }

  static Future<bool?> updateUserWallet({required String amount, required String userId}) async {
    bool isAdded = false;
    await getUserProfile(userId).then((value) async {
      if (value != null) {
        UserModel userModel = value;
        userModel.walletAmount = ((userModel.walletAmount ?? 0.0) + double.parse(amount));
        await FireStoreUtils.updateUser(userModel).then((value) {
          isAdded = value;
        });
      }
    });
    return isAdded;
  }

  static Future<bool> updateUser(UserModel userModel) async {
    try {
      final payload = <String, dynamic>{
        if (userModel.firstName != null) 'firstName': userModel.firstName,
        if (userModel.lastName != null) 'lastName': userModel.lastName,
        if (userModel.profilePictureURL != null) 'profilePictureUrl': userModel.profilePictureURL,
        if (userModel.countryCode != null) 'countryCode': userModel.countryCode,
        if (userModel.countryISOCode != null) 'countryIsoCode': userModel.countryISOCode,
        if (userModel.phoneNumber != null) 'phoneNumber': userModel.phoneNumber,
        if (userModel.fcmToken != null) 'fcmToken': userModel.fcmToken,
        if (userModel.appIdentifier != null) 'appIdentifier': userModel.appIdentifier,
        if (userModel.zoneId != null && userModel.zoneId!.isNotEmpty) 'zoneId': userModel.zoneId,
        if (userModel.userBankDetails != null) 'bankDetails': userModel.userBankDetails!.toJson(),
        // Only ever sent as true, so a later profile save cannot clear the signed agreement.
        if (userModel.isTermsAccepted == true) 'isTermsAccepted': true,
      };
      final res = await ApiService().patch(ApiConfig.userMe, payload);
      if (ApiService().isSuccess(res)) {
        final updated = UserModel.fromJson(ApiService().parseResponse(res));
        Constant.userModel = updated;
        if (updated.employeePermissionId != null && updated.employeePermissionId!.isNotEmpty) {
          Constant.employeeRoleModel = await FireStoreUtils.getEmployeeRoleById(updated.employeePermissionId!);
        }
        return true;
      }
    } catch (e) {
      log("Failed to update user: $e");
    }
    return false;
  }

  /// Avoid full-document set() on every splash when FCM token is unchanged.
  static Future<void> updateFcmTokenIfChanged({
    required String userId,
    required String? token,
  }) async {
    if (userId.isEmpty || token == null || token.isEmpty) return;
    try {
      await ApiService().patch(ApiConfig.userMe, {'fcmToken': token});
      if (Constant.userModel?.id == userId) {
        Constant.userModel!.fcmToken = token;
      }
    } catch (e) {
      log('updateFcmTokenIfChanged: $e');
    }
  }

  static Future<bool> updateDriverUser(UserModel userModel) async {
    try {
      final res = await ApiService().patch('${ApiConfig.vendorStaffEmployees}/${userModel.id}', userModel.toJson());
      return ApiService().isSuccess(res);
    } catch (e) {
      log("Failed to update driver user: $e");
      return false;
    }
  }

  static Future<bool> withdrawWalletAmount(WithdrawalModel userModel) async {
    try {
      final res = await ApiService().post(ApiConfig.payouts, userModel.toJson());
      return ApiService().isSuccess(res);
    } catch (e) {
      log("Failed to withdrawWalletAmount: $e");
      return false;
    }
  }

  static Future<List<OnBoardingModel>> getOnBoardingList() async {
    List<OnBoardingModel> onBoardingModel = [];
    try {
      final res = await ApiService().get('/catalog/on-boarding', queryParams: {'audience': 'vendor'}, needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final list = _decodeList(res);
        if (list is List) {
          for (var element in list) {
            onBoardingModel.add(OnBoardingModel.fromJson(Map<String, dynamic>.from(element)));
          }
        }
      }
    } catch (e) {
      log(e.toString());
    }
    return onBoardingModel;
  }

  static Future<bool?> setWalletTransaction(WalletTransactionModel walletTransactionModel) async {
    // Backend handles wallet transactions server-side; client endpoint does not exist.
    log("setWalletTransaction skipped: handled server-side");
    return false;
  }

  static Future<void> getSettings() async {
    try {
      var bundle = await SettingsApi.getBundle();
      if (bundle == null || bundle.docs.isEmpty) {
        bundle = await SettingsApi.raceBundle(
          firestoreLoader: _fetchRestaurantSettingsDocs,
        );
      }
      if (bundle != null && bundle.docs.isNotEmpty) {
        await _applyRestaurantSettingsDocs(bundle.docs);
        SettingsApi.markApplied(bundle);
      } else {
        await _applyRestaurantSettingsDocs(await _fetchRestaurantSettingsDocs());
      }

      // ignore: unawaited_futures
      SettingsApi.refreshInBackground(
        onFresh: (fresh) async {
          await _applyRestaurantSettingsDocs(fresh.docs);
          SettingsApi.markApplied(fresh);
        },
      );

      final taxRes = await ApiService().get(ApiConfig.taxes, queryParams: {'scope': 'admin_commission', 'enable': 'true'}, needsAuth: false);
      if (ApiService().isSuccess(taxRes)) {
        final list = _decodeList(taxRes);
        if (list is List) {
          Constant.adminCommissionTaxList = list.map((doc) => TaxModel.fromJson(Map<String, dynamic>.from(doc))).toList();
        }
      }
    } catch (e) {
      log(e.toString());
    }
  }

  static Future<Map<String, Map<String, dynamic>?>>
      _fetchRestaurantSettingsDocs() async {
    try {
      final res = await ApiService().get(ApiConfig.settings, needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        return data.map((k, v) => MapEntry(k.toString(), v is Map ? Map<String, dynamic>.from(v) : null));
      }
    } catch (e) {
      log('_fetchRestaurantSettingsDocs error: $e');
    }
    return {};
  }

  static Future<void> _applyRestaurantSettingsDocs(
    Map<String, Map<String, dynamic>?> docs,
  ) async {
    final global = docs['globalSettings'];
    if (global != null) {
      Constant.defaultCountryCode = global['defaultCountryCode'] ?? '';
      Constant.orderRingtoneUrl = global['order_ringtone_url'] ?? '';
      Preferences.setString(Preferences.orderRingtone, Constant.orderRingtoneUrl);
      final color = global['app_restaurant_color']?.toString();
      if (color != null && color.isNotEmpty) {
        AppThemeData.secondary300 =
            Color(int.parse(color.replaceFirst("#", "0xff")));
      }
      Constant.isEnableAdsFeature = global['isEnableAdsFeature'] ?? false;
      Constant.isSelfDeliveryFeature = global['isSelfDelivery'] ?? false;
      Constant.apiSecureKey = global['apiSecureKey'] ?? "";
      Constant.apiBaseUrl = global['apiBaseUrl'] ?? "";
      Constant.taxScope = global['taxScope'] ?? "";
      if (Constant.orderRingtoneUrl.isNotEmpty) {
        await AudioPlayerService.initAudio();
      }
    }
    final restaurant = docs['restaurant'];
    if (restaurant != null) {
      Constant.isEmployeeManagement =
          restaurant['isEmployeeManagement'] ?? false;
      Constant.autoApproveRestaurant = restaurant['auto_approve_restaurant'];
      Constant.isSubscriptionModelApplied = restaurant['subscription_model'];
      Constant.packagingChargeEnable =
          restaurant['packagingChargeEnable'] ?? false;
    }
    final driverNear = docs['DriverNearBy'];
    if (driverNear != null) {
      Constant.selectedMapType = driverNear['selectedMapType'];
      Constant.singleOrderReceive = driverNear['singleOrderReceive'];
    }
    final schedule = docs['scheduleOrderNotification'];
    if (schedule != null) {
      Constant.scheduleOrderTime = schedule['notifyTime'];
      Constant.scheduleOrderTimeType = schedule['timeUnit'];
    }
    final dinein = docs['DineinForRestaurant'];
    if (dinein != null) Constant.isDineInEnable = dinein['isEnabled'];
    final adminCommission = docs['AdminCommission'];
    if (adminCommission != null) {
      Constant.adminCommission = AdminCommission.fromJson(adminCommission);
    }
    final mapKey = docs['googleMapKey'];
    if (mapKey != null) {
      Constant.mapAPIKey = mapKey['key'];
      Constant.placeHolderImage =
          mapKey['placeHolderImage']?.toString() ?? '';
    }
    final story = docs['story'];
    if (story != null) Constant.storyEnable = story['isEnabled'];
    final placeholder = docs['placeHolderImage'];
    if (placeholder != null) {
      Constant.placeholderImage = placeholder['image']?.toString() ?? '';
    }
    if (Constant.placeholderImage.isEmpty &&
        Constant.placeHolderImage.isNotEmpty) {
      Constant.placeholderImage = Constant.placeHolderImage;
    } else if (Constant.placeHolderImage.isEmpty &&
        Constant.placeholderImage.isNotEmpty) {
      Constant.placeHolderImage = Constant.placeholderImage;
    }
    final version = docs['Version'];
    if (version != null) {
      Constant.googlePlayLink = version['googlePlayLink'] ?? '';
      Constant.appStoreLink = version['appStoreLink'] ?? '';
      Constant.appVersion = version['app_version'] ?? '';
      Constant.storeUrl = version['storeUrl'] ?? '';
    }
    final nearby = docs['RestaurantNearBy'];
    if (nearby != null) Constant.distanceType = nearby['distanceType'];
    final special = docs['specialDiscountOffer'];
    if (special != null) {
      Constant.specialDiscountOfferEnable = special['isEnable'];
    }
    final email = docs['emailSetting'];
    if (email != null) Constant.mailSettings = MailSettings.fromJson(email);
    final contact = docs['ContactUs'];
    if (contact != null) Constant.adminEmail = contact['Email'];
    final notif = docs['notification_setting'];
    if (notif != null) {
      Constant.senderId = notif['projectId'];
      Constant.jsonNotificationFileURL = notif['serviceJson'];
    }
    final docVer = docs['document_verification_settings'];
    if (docVer != null) {
      Constant.isRestaurantVerification = docVer['isRestaurantVerification'];
    }
    final privacy = docs['privacyPolicy'];
    if (privacy != null) Constant.privacyPolicy = privacy['privacy_policy'];
    final terms = docs['termsAndConditions'];
    if (terms != null) {
      Constant.termsAndConditions = terms['termsAndConditions'];
    }
    final openai = docs['openai_settings'];
    if (openai != null) Constant.openAIStatus = openai['status'];
    final localisation = docs['localisationSettings'];
    if (localisation != null) {
      Constant.apiKeyOfDeepl = localisation['apiKeyOfDeepl'] ?? '';
      Constant.localisationType = localisation['localisationType'] ?? '';
    }
  }

  static Future<bool?> checkReferralCodeValidOrNot(String referralCode) async {
    try {
      final res = await ApiService().get('/referrals/check', queryParams: {'code': referralCode}, needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        return data['valid'] == true || data['exists'] == true;
      }
    } catch (e) {
      log('checkReferralCodeValidOrNot error: $e');
    }
    return false;
  }

  static List<TaxModel>? _taxSessionCache;
  static String? _taxSessionKey;

  static Future<List<TaxModel>?> getTaxList(double lat, double lng) async {
    final key = '${lat.toStringAsFixed(3)},${lng.toStringAsFixed(3)}';
    if (_taxSessionCache != null && _taxSessionKey == key) {
      return _taxSessionCache;
    }

    List<TaxModel> taxList = [];
    try {
      List<Placemark> placeMarks = await placemarkFromCoordinates(lat, lng);
      final country = placeMarks.isNotEmpty ? (placeMarks.first.country ?? '') : '';
      final res = await ApiService().get(
        ApiConfig.taxes,
        queryParams: {'country': country, 'enable': 'true'},
        needsAuth: false,
      );
      if (ApiService().isSuccess(res)) {
        final list = _decodeList(res);
        if (list is List) {
          for (var element in list) {
            taxList.add(TaxModel.fromJson(Map<String, dynamic>.from(element)));
          }
        }
      }
    } catch (e) {
      log(e.toString());
    }

    _taxSessionKey = key;
    _taxSessionCache = taxList;
    return taxList;
  }

  static Future<ReferralModel?> getReferralUserByCode(String referralCode) async {
    try {
      final res = await ApiService().get('/referrals/by-code', queryParams: {'code': referralCode}, needsAuth: false);
      if (ApiService().isSuccess(res)) {
        return ReferralModel.fromJson(ApiService().parseResponse(res));
      }
    } catch (e) {
      log('getReferralUserByCode error: $e');
    }
    return null;
  }

  static Future<OrderModel?> getOrderByOrderId(String orderId) async {
    try {
      final res = await ApiService().get(ApiConfig.orderDetail(orderId));
      if (ApiService().isSuccess(res)) {
        return OrderModel.fromJson(ApiService().parseResponse(res));
      }
    } catch (e) {
      log('getOrderByOrderId error: $e');
    }
    return null;
  }

  static Future<String?> referralAdd(ReferralModel ratingModel) async {
    try {
      await ApiService().post('/referrals', ratingModel.toJson());
    } catch (e) {
      log('referralAdd error: $e');
    }
    return null;
  }

  static Future<List<ZoneModel>?> getZone() async {
    List<ZoneModel> airPortList = [];
    try {
      final res = await ApiService().get(ApiConfig.zones, needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final decoded = jsonDecode(res.body);
        final list = decoded is List ? decoded : (decoded is Map ? (decoded['data'] ?? decoded['items']) : null);
        if (list is List) {
          for (var element in list) {
            if (element is Map) {
              airPortList.add(ZoneModel.fromJson(Map<String, dynamic>.from(element)));
            }
          }
        }
      }
    } catch (e) {
      log(e.toString());
    }
    return airPortList;
  }

  static Future<List<OrderModel>?> getAllOrder() async {
    List<OrderModel> orderList = [];
    try {
      final res = await ApiService().get(
        ApiConfig.orders,
        queryParams: {'vendorID': Constant.userModel?.vendorID ?? ''},
      );
      if (ApiService().isSuccess(res)) {
        final list = _decodeList(res, keys: const ['items', 'data', 'orders']);
        if (list is List) {
          for (var element in list) {
            orderList.add(OrderModel.fromJson(Map<String, dynamic>.from(element)));
          }
        }
      }
    } catch (e) {
      log(e.toString());
    }
    return orderList;
  }

  static Future<bool> deleteCashbackRedeem(OrderModel orderModel) async {
    if ((orderModel.id ?? '').isEmpty) return false;
    try {
      final res = await ApiService().delete('/cashback/redeem/${orderModel.id}');
      return ApiService().isSuccess(res);
    } catch (e) {
      log('deleteCashbackRedeem: $e');
      return false;
    }
  }

  static Future<bool> deleteDriverCashbackRedeem(OrderModel orderModel) async {
    if ((orderModel.id ?? '').isEmpty) return false;
    try {
      final res = await ApiService().delete('/driver-cashback/redeem/${orderModel.id}');
      if (ApiService().isSuccess(res)) {
        orderModel.driverCashback = null;
        return true;
      }
      return false;
    } catch (e) {
      log('deleteDriverCashbackRedeem: $e');
      return false;
    }
  }

  /// Attach Tangzo-driver cashback when restaurant assigns own delivery person.
  static Future<OrderModel> attachDriverCashbackIfEligible(OrderModel order, String driverId) async {
    try {
      if (driverId.isEmpty) return order;
      if (order.driverCashback?.id != null && order.driverID == driverId) return order;

      final res = await ApiService().post('/driver-cashback/attach', {
        'orderId': order.id,
        'driverId': driverId,
      });
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        if (data['driverCashback'] is Map) {
          order.driverCashback = DriverCashbackModel.fromJson(Map<String, dynamic>.from(data['driverCashback']));
        }
      }
    } catch (e) {
      log('attachDriverCashbackIfEligible: $e');
    }
    return order;
  }

  /// Why the server refused the last [updateOrder] (null when it succeeded), worded for the restaurant.
  static String? lastOrderError;

  static String _orderErrorText(String serverMessage) {
    final m = serverMessage.trim();
    // e.g. "Order is In Transit": the order moved on while the restaurant was looking at it.
    final moved = RegExp(r'^Order is (.+)$').firstMatch(m);
    if (moved != null) return "This order is already ${moved.group(1)}, so it can't be changed now.";
    if (m.toLowerCase().contains('not found')) return "This order could not be found. Pull down to refresh.";
    if (m.isEmpty || m == 'An error occurred' || m == 'Internal server error') {
      return "Something went wrong. Please try again.";
    }
    return m;
  }

  static Future<bool> updateOrder(OrderModel orderModel) async {
    lastOrderError = null;
    final id = orderModel.id ?? '';
    if (id.isEmpty) return false;
    try {
      final status = orderModel.status ?? '';
      late final http.Response res;
      if (status == Constant.orderAccepted) {
        res = await ApiService().post(ApiConfig.orderAccept(id), {
          if ((orderModel.estimatedTimeToPrepare ?? '').isNotEmpty)
            'estimatedTimeToPrepare': orderModel.estimatedTimeToPrepare,
        });
      } else if (status == Constant.orderRejected) {
        res = await ApiService().post(ApiConfig.orderReject(id), {});
      } else if (status == Constant.orderCompleted) {
        res = await ApiService().post(ApiConfig.orderCompleteTakeaway(id), {});
      } else if ((status == Constant.orderShipped || status == Constant.orderInTransit) && (orderModel.driverID ?? '').isNotEmpty) {
        res = await ApiService().post(ApiConfig.orderAssignDriver(id), {
          'driverId': orderModel.driverID,
        });
      } else if (status == Constant.orderCancelled) {
        res = await ApiService().post(ApiConfig.orderReject(id), {});
      } else {
        log('updateOrder: unsupported status transition $status');
        return false;
      }
      final ok = ApiService().isSuccess(res);
      if (!ok) lastOrderError = _orderErrorText(ApiService().getErrorMessage(res));
      return ok;
    } catch (e) {
      log("Failed to update order: $e");
      lastOrderError = "Couldn't reach the server. Please check your internet connection and try again.";
      return false;
    }
  }

  // static Future<void> restaurantVendorWalletSet(OrderModel orderModel) async {
  //   double subTotal = 0.0;
  //   double couponAmount = 0.0;
  //   double specialDiscountAmount = 0.0;
  //   double productTaxAmount = 0.0;
  //   double orderTaxAmount = 0.0;
  //   double packagingTaxAmount = 0.0;
  //   double totalTaxAmount = 0.0;
  //   double packagingCharge = 0.0;
  //
  //   /// ---------------- SUBTOTAL ----------------
  //   for (var element in orderModel.products!) {
  //     final double price = (double.parse(element.discountPrice.toString()) > 0) ? double.parse(element.discountPrice.toString()) : double.parse(element.price.toString());
  //
  //     final double qty = double.parse(element.quantity.toString());
  //     final double extras = double.parse(element.extrasPrice.toString());
  //
  //     subTotal += (price * qty) + (extras * qty);
  //   }
  //
  //   // SPECIAL DISCOUNT
  //   if (orderModel.specialDiscount?['special_discount'] != null) {
  //     specialDiscountAmount = double.tryParse(orderModel.specialDiscount!['special_discount'].toString()) ?? 0.0;
  //   }
  //
  //   couponAmount = double.tryParse(orderModel.discount.toString()) ?? 0.0;
  //   packagingCharge = double.tryParse(orderModel.vendor?.packagingCharge.toString() ?? '0') ?? 0.0;
  //
  //   final double totalDiscount = couponAmount + specialDiscountAmount;
  //
  //   /// ---------------- DISCOUNT RATIO ----------------
  //   double discountRatio = 0.0;
  //   if (subTotal > 0 && totalDiscount > 0) {
  //     discountRatio = totalDiscount / subTotal;
  //   }
  //
  //   if (orderModel.taxScope == "product") {
  //     for (var element in orderModel.products!) {
  //       final double price = (double.parse(element.discountPrice.toString()) > 0) ? double.parse(element.discountPrice.toString()) : double.parse(element.price.toString());
  //
  //       final double qty = double.parse(element.quantity.toString());
  //       final double extras = double.parse(element.extrasPrice.toString());
  //
  //       final double itemAmount = (price * qty) + (extras * qty);
  //
  //       final double discountedItemAmount = itemAmount - (itemAmount * discountRatio);
  //
  //       for (var taxElement in element.taxSetting!) {
  //         if (taxElement.type == "fix") {
  //           productTaxAmount += Constant.calculateTax(
  //                 amount: discountedItemAmount.toString(),
  //                 taxModel: taxElement,
  //               ) *
  //               qty;
  //         } else {
  //           productTaxAmount += Constant.calculateTax(
  //             amount: discountedItemAmount.toString(),
  //             taxModel: taxElement,
  //           );
  //         }
  //       }
  //     }
  //   }
  //
  //   // ORDER LEVEL TAX
  //   if (orderModel.taxScope == "order") {
  //     for (var taxElement in orderModel.taxSetting ?? []) {
  //       orderTaxAmount += Constant.calculateTax(
  //         amount: (subTotal - totalDiscount).toString(),
  //         taxModel: taxElement,
  //       );
  //     }
  //   }
  //
  //   // PACKAGING TAX
  //   if (packagingCharge > 0) {
  //     for (final tax in orderModel.packagingTax ?? []) {
  //       packagingTaxAmount += Constant.calculateTax(
  //         amount: packagingCharge.toString(),
  //         taxModel: tax,
  //       );
  //     }
  //   }
  //
  //   totalTaxAmount = productTaxAmount + orderTaxAmount + packagingTaxAmount;
  //
  //   // BASE PRICE AFTER COMMISSION
  //   double basePrice;
  //   final adminCommission = double.tryParse(orderModel.adminCommission ?? '0') ?? 0.0;
  //
  //   if (Constant.adminCommission?.isEnabled == true) {
  //     basePrice = (subTotal / (1 + (adminCommission / 100))) - couponAmount - specialDiscountAmount + double.parse(orderModel.vendor?.packagingCharge ?? '0.0');
  //   } else {
  //     basePrice = subTotal - couponAmount - specialDiscountAmount + double.parse(orderModel.vendor?.packagingCharge ?? '0.0');
  //   }
  //
  //   final vendorId = orderModel.vendor!.author;
  //
  //   // WALLET ENTRY – ORDER AMOUNT
  //   final orderWalletTxn = WalletTransactionModel(
  //     id: const Uuid().v4(),
  //     orderId: orderModel.id,
  //     userId: vendorId,
  //     amount: basePrice,
  //     date: Timestamp.now(),
  //     isTopup: true,
  //     note: "Order amount credited",
  //     paymentMethod: "wallet",
  //     paymentStatus: "success",
  //     transactionUser: "vendor",
  //   );
  //
  //   // WALLET ENTRY – TAX AMOUNT
  //   final taxWalletTxn = WalletTransactionModel(
  //     id: const Uuid().v4(),
  //     orderId: orderModel.id,
  //     userId: vendorId,
  //     amount: totalTaxAmount,
  //     date: Timestamp.now(),
  //     isTopup: true,
  //     note: "Order tax credited",
  //     paymentMethod: "tax",
  //     paymentStatus: "success",
  //     transactionUser: "vendor",
  //   );
  //
  //   final walletRef = fireStore.collection(CollectionName.wallet);
  //
  //   await Future.wait([
  //     walletRef.doc(orderWalletTxn.id).set(orderWalletTxn.toJson()),
  //     walletRef.doc(taxWalletTxn.id).set(taxWalletTxn.toJson()),
  //   ]);
  //   await updateUserWallet(
  //     amount: (basePrice + totalTaxAmount).toString(),
  //     userId: vendorId.toString(),
  //   );
  // }

  /// Net amount credited to restaurant for an order (after commission / tax / TDS).
  static Future<double> calculateVendorPayoutAmount(OrderModel orderModel) async {
    double subTotal = 0.0;
    for (var element in orderModel.products!) {
      final double price = (double.parse(element.discountPrice.toString()) > 0)
          ? double.parse(element.discountPrice.toString())
          : double.parse(element.price.toString());
      final double qty = double.parse(element.quantity.toString());
      final double extras = double.parse(element.extrasPrice.toString());
      subTotal += (price * qty) + (extras * qty);
    }

    double specialDiscountAmount = 0.0;
    if (orderModel.specialDiscount?['special_discount'] != null) {
      specialDiscountAmount = double.tryParse(orderModel.specialDiscount!['special_discount'].toString()) ?? 0.0;
    }
    final couponAmount = double.tryParse(orderModel.discount.toString()) ?? 0.0;
    final packagingCharge = double.tryParse(orderModel.vendor?.packagingCharge.toString() ?? '0') ?? 0.0;
    final netFoodSubtotal = subTotal - couponAmount - specialDiscountAmount;

    final adminCommissionRaw = double.tryParse(orderModel.adminCommission ?? '0') ?? 0.0;
    double adminCommissionAmount;
    if (orderModel.adminCommissionType == "Percent") {
      if (adminCommissionRaw > 0) {
        final basePrice = subTotal / (1 + (adminCommissionRaw / 100));
        adminCommissionAmount = subTotal - basePrice;
      } else {
        adminCommissionAmount = 0.0;
      }
    } else {
      adminCommissionAmount = adminCommissionRaw;
    }

    final commissionTaxAmount = Constant.calculateAdminCommissionTax(adminCommissionAmount);
    String gstNumber = '';
    if (orderModel.vendor?.author != null && orderModel.vendor!.author!.isNotEmpty) {
      final owner = await getUserProfile(orderModel.vendor!.author!);
      gstNumber = owner?.userBankDetails?.gstNumber.trim() ?? '';
    }
    final orderTotal = netFoodSubtotal + packagingCharge;
    final tdsAmount = Constant.calculateTdsOrTcs(orderTotal, hasGst: gstNumber.isNotEmpty);
    return orderTotal - adminCommissionAmount - commissionTaxAmount - tdsAmount;
  }

  /// Prefer the original wallet credit for this order; fall back to calculated payout.
  static Future<double> getVendorCreditedAmountForOrder(OrderModel orderModel) async {
    final vendorId = orderModel.vendor?.author;
    if (vendorId == null || vendorId.isEmpty || orderModel.id == null) {
      return 0.0;
    }

    try {
      final res = await ApiService().get(
        ApiConfig.wallet,
        queryParams: {'order_id': orderModel.id ?? '', 'user_id': vendorId},
      );
      if (ApiService().isSuccess(res)) {
        final list = _decodeList(res);
        double credited = 0.0;
        double alreadyReversed = 0.0;
        if (list is List) {
          for (final item in list) {
            final row = Map<String, dynamic>.from(item);
            final note = (row['note'] ?? '').toString();
            final amount = double.tryParse('${row['amount'] ?? 0}') ?? 0.0;
            final isTopUp = row['isTopUp'] == true;
            if (note == 'Order amount credited' && isTopUp) {
              credited += amount;
            }
            if ((note == 'Order amount refunded to customer' || note == 'Order credit reversed on cancel') && isTopUp == false) {
              alreadyReversed += amount;
            }
          }
        }
        final remaining = credited - alreadyReversed;
        if (remaining > 0) return remaining;
      }
    } catch (e) {
      log('getVendorCreditedAmountForOrder: $e');
    }

    // No credit found (e.g. cancelled before accept) → nothing to reverse
    return 0.0;
  }

  /// Prefer original customer debit for this order; fall back to [fallbackAmount].
  static Future<double> getCustomerDebitedAmountForOrder({
    required OrderModel orderModel,
    required double fallbackAmount,
  }) async {
    final customerId = orderModel.author?.id;
    if (customerId == null || customerId.isEmpty || orderModel.id == null) {
      return fallbackAmount;
    }

    try {
      final res = await ApiService().get(
        ApiConfig.wallet,
        queryParams: {'order_id': orderModel.id ?? '', 'user_id': customerId},
      );
      if (ApiService().isSuccess(res)) {
        final list = _decodeList(res);
        double debited = 0.0;
        double alreadyRefunded = 0.0;
        if (list is List) {
          for (final item in list) {
            final row = Map<String, dynamic>.from(item);
            final note = (row['note'] ?? '').toString();
            final amount = double.tryParse('${row['amount'] ?? 0}') ?? 0.0;
            final isTopUp = row['isTopUp'] == true;
            if (note == 'Order Amount debited' && isTopUp == false) {
              debited += amount;
            }
            if (note == 'Order Refund success' && isTopUp == true) {
              alreadyRefunded += amount;
            }
          }
        }
        final remaining = debited - alreadyRefunded;
        if (remaining > 0) return remaining;
        if (debited > 0) return 0.0;
      }
    } catch (e) {
      log('getCustomerDebitedAmountForOrder: $e');
    }
    return fallbackAmount;
  }

  /// Reverse restaurant credit for a cancelled/rejected order (exact credited amount).
  static Future<void> reverseVendorCreditForOrder(OrderModel orderModel) async {
    final vendorId = orderModel.vendor?.author;
    if (vendorId == null || vendorId.isEmpty) return;

    final amount = await getVendorCreditedAmountForOrder(orderModel);
    if (amount <= 0) {
      log('No vendor credit to reverse for order ${orderModel.id}');
      return;
    }

    final historyModel = WalletTransactionModel(
      amount: amount,
      id: const Uuid().v4(),
      orderId: orderModel.id,
      userId: vendorId,
      date: Timestamp.now(),
      isTopup: false,
      paymentMethod: "Wallet",
      paymentStatus: "success",
      note: "Order credit reversed on cancel",
      transactionUser: "vendor",
    );
    await setWalletTransaction(historyModel);
    await updateUserWallet(amount: (-amount).toString(), userId: vendorId);
  }

  static Future<void> restaurantVendorWalletSet(OrderModel orderModel) async {
    // Backend settles restaurant earnings atomically when the order completes.
    log("restaurantVendorWalletSet skipped: handled server-side for order ${orderModel.id}");
  }

  static Future<RatingModel?> getOrderReviewsByID(String orderId, String productID) async {
    try {
      final res = await ApiService().get(
        ApiConfig.reviews,
        queryParams: {'orderid': orderId, 'productId': productID},
      );
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        final list = data['items'] ?? data['data'] ?? data;
        if (list is List && list.isNotEmpty) {
          return RatingModel.fromJson(Map<String, dynamic>.from(list.first));
        } else if (data['id'] != null) {
          return RatingModel.fromJson(Map<String, dynamic>.from(data));
        }
      }
    } catch (e) {
      log(e.toString());
    }
    return null;
  }

  /// Loads the restaurant catalog via memory/disk -> backend MenuApi.
  static Future<List<ProductModel>?> getProduct({bool forceRefresh = false}) async {
    final vendorId = Constant.userModel?.vendorID;
    if (vendorId == null || vendorId.isEmpty) {
      return <ProductModel>[];
    }

    int? menuVersion;
    try {
      final vendor = await getVendorById(vendorId);
      menuVersion = vendor?.menuVersion;
    } catch (_) {}

    return MenuCacheRepository.instance.getMenu(
      vendorId,
      menuVersion: menuVersion,
      forceRefresh: forceRefresh,
    );
  }

  static Future<List<ProductModel>?> getAdminProduct() async {
    List<ProductModel> productList = [];
    try {
      final res = await ApiService().get('/catalog/admin-products', queryParams: {'publish': 'true'});
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        final list = data['data'] ?? data;
        if (list is List) {
          for (var element in list) {
            productList.add(ProductModel.fromJson(Map<String, dynamic>.from(element)));
          }
        }
      }
    } catch (e) {
      log(e.toString());
    }
    return productList;
  }

  static Future<List<AdvertisementModel>?> getAdvertisement() async {
    List<AdvertisementModel> advertisementList = [];
    try {
      final res = await ApiService().get(ApiConfig.advertisementsMine);
      if (ApiService().isSuccess(res)) {
        final list = _decodeList(res);
        if (list is List) {
          for (var element in list) {
            advertisementList.add(AdvertisementModel.fromJson(Map<String, dynamic>.from(element)));
          }
        }
      }
    } catch (e) {
      log(e.toString());
    }
    return advertisementList;
  }

  static Future<AdvertisementModel> getAdvertisementById({required String advertisementId}) async {
    try {
      final res = await ApiService().get('${ApiConfig.advertisements}/$advertisementId');
      if (ApiService().isSuccess(res)) {
        return AdvertisementModel.fromJson(ApiService().parseResponse(res));
      }
    } catch (e) {
      log(e.toString());
    }
    return AdvertisementModel();
  }

  static Future<bool> updateProduct(ProductModel productModel) async {
    try {
      final res = productModel.id != null && productModel.id!.isNotEmpty
          ? await ApiService().patch(ApiConfig.productDetail(productModel.id!), productModel.toJson())
          : await ApiService().post(ApiConfig.products, productModel.toJson());
      return ApiService().isSuccess(res);
    } catch (e) {
      log("Failed to update product: $e");
      return false;
    }
  }

  static Future<bool> deleteProduct(ProductModel productModel) async {
    try {
      final res = await ApiService().delete(ApiConfig.productDetail(productModel.id ?? ''));
      return ApiService().isSuccess(res);
    } catch (e) {
      log("Failed to delete product: $e");
      return false;
    }
  }

  static Future<void> bumpVendorMenuVersion(String? vendorId) async {}

  static num? lastWalletBalance;
  static double? lastOrderAmount;
  static double? lastTaxAmount;

  static Future<List<WalletTransactionModel>?> getWalletTransaction() async {
    List<WalletTransactionModel> walletTransactionList = [];
    try {
      final res = await ApiService().get(ApiConfig.wallet, queryParams: {'limit': '100'});
      if (ApiService().isSuccess(res)) {
        if (res.body.isNotEmpty) {
          final decoded = jsonDecode(res.body);
          if (decoded is Map) {
            if (decoded['balance'] != null) {
              lastWalletBalance = num.tryParse(decoded['balance'].toString());
            }
            if (decoded['orderAmount'] != null) {
              lastOrderAmount = double.tryParse(decoded['orderAmount'].toString());
            }
            if (decoded['taxAmount'] != null) {
              lastTaxAmount = double.tryParse(decoded['taxAmount'].toString());
            }
          }
        }
        final list = _decodeList(res);
        if (list is List) {
          for (var element in list) {
            walletTransactionList.add(WalletTransactionModel.fromJson(Map<String, dynamic>.from(element)));
          }
        }
      }
    } catch (e) {
      log(e.toString());
    }
    return walletTransactionList;
  }

  static Future<List<WalletTransactionModel>?> getFilterWalletTransaction(Timestamp startTime, Timestamp endTime) async {
    List<WalletTransactionModel> walletTransactionList = [];
    try {
      final res = await ApiService().get(
        ApiConfig.wallet,
        queryParams: {
          'limit': '100',
          'startDate': startTime.toDate().toIso8601String(),
          'endDate': endTime.toDate().toIso8601String(),
        },
      );
      if (ApiService().isSuccess(res)) {
        if (res.body.isNotEmpty) {
          final decoded = jsonDecode(res.body);
          if (decoded is Map) {
            if (decoded['balance'] != null) {
              lastWalletBalance = num.tryParse(decoded['balance'].toString());
            }
            if (decoded['orderAmount'] != null) {
              lastOrderAmount = double.tryParse(decoded['orderAmount'].toString());
            }
            if (decoded['taxAmount'] != null) {
              lastTaxAmount = double.tryParse(decoded['taxAmount'].toString());
            }
          }
        }
        final list = _decodeList(res);
        if (list is List) {
          for (var element in list) {
            walletTransactionList.add(WalletTransactionModel.fromJson(Map<String, dynamic>.from(element)));
          }
        }
      }
    } catch (e) {
      log(e.toString());
    }
    return walletTransactionList;
  }

  static Future<List<WithdrawalModel>?> getWithdrawHistory() async {
    List<WithdrawalModel> walletTransactionList = [];
    try {
      final res = await ApiService().get(
        ApiConfig.payouts,
        queryParams: {'vendorID': Constant.userModel?.vendorID ?? ''},
      );
      if (ApiService().isSuccess(res)) {
        final list = _decodeList(res);
        if (list is List) {
          for (var element in list) {
            walletTransactionList.add(WithdrawalModel.fromJson(Map<String, dynamic>.from(element)));
          }
        }
      }
    } catch (e) {
      log(e.toString());
    }
    return walletTransactionList;
  }

  static Future getPaymentSettingsData() async {
    try {
      final res = await ApiService().get(ApiConfig.settings, needsAuth: false);
      if (!ApiService().isSuccess(res)) return;
      final data = ApiService().parseResponse(res);

      final mappings = <String, String>{
        'payFastSettings': Preferences.payFastSettings,
        'MercadoPago': Preferences.mercadoPago,
        'paypalSettings': Preferences.paypalSettings,
        'stripeSettings': Preferences.stripeSettings,
        'flutterWave': Preferences.flutterWave,
        'payStack': Preferences.payStack,
        'PaytmSettings': Preferences.paytmSettings,
        'walletSettings': Preferences.walletSettings,
        'razorpaySettings': Preferences.razorpaySettings,
        'CODSettings': Preferences.codSettings,
        'midtrans_settings': Preferences.midTransSettings,
        'orange_money_settings': Preferences.orangeMoneySettings,
        'xendit_settings': Preferences.xenditSettings,
        'mtnMomo_settings': Preferences.mtnMomoSettings,
        'phonepay_settings': Preferences.phonePaySettings,
        'foloosi_settings': Preferences.foloosiSettings,
        'cashfree_settings': Preferences.cashFreeSettings,
        'paymongo_settings': Preferences.payMongoSettings,
        'instamojo_settings': Preferences.instamojoSettings,
      };
      for (final entry in mappings.entries) {
        if (data[entry.key] is Map) {
          await Preferences.setString(entry.value, jsonEncode(data[entry.key]));
        }
      }
    } catch (e) {
      log('getPaymentSettingsData error: $e');
    }
  }

  static final Map<String, VendorModel> _vendorSessionCache = {};

  static Future<VendorModel?> getVendorById(String vendorId, {bool forceRefresh = false}) async {
    if (vendorId.isEmpty) return null;
    if (!forceRefresh) {
      final hit = _vendorSessionCache[vendorId];
      if (hit != null) return hit;
    }

    try {
      final res = await ApiService().get(ApiConfig.vendorDetail(vendorId));
      if (ApiService().isSuccess(res)) {
        final vendorModel = VendorModel.fromJson(ApiService().parseResponse(res));
        _vendorSessionCache[vendorId] = vendorModel;
        return vendorModel;
      }
    } catch (e) {
      log('getVendorById error: $e');
    }
    return null;
  }

  static Future<List<VendorCategoryModel>?> getVendorCategoryById() async {
    List<VendorCategoryModel> attributeList = [];
    try {
      final res = await ApiService().get('/catalog/vendor-categories', needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final decoded = jsonDecode(res.body);
        final list = decoded is List ? decoded : (decoded is Map ? (decoded['data'] ?? decoded['items']) : null);
        if (list is List) {
          for (var element in list) {
            if (element is Map) {
              attributeList.add(VendorCategoryModel.fromJson(Map<String, dynamic>.from(element)));
            }
          }
        }
      }
    } catch (e) {
      log('getVendorCategoryById error: $e');
    }
    return attributeList;
  }

  static Future<ProductModel?> getProductById(String productId) async {
    try {
      final res = await ApiService().get(ApiConfig.productDetail(productId));
      if (ApiService().isSuccess(res)) {
        return ProductModel.fromJson(ApiService().parseResponse(res));
      }
    } catch (e) {
      log('getProductById error: $e');
    }
    return null;
  }

  static Future<VendorCategoryModel?> getVendorCategoryByCategoryId(String categoryId) async {
    try {
      final res = await ApiService().get('/catalog/vendor-categories/$categoryId', needsAuth: false);
      if (ApiService().isSuccess(res)) {
        return VendorCategoryModel.fromJson(ApiService().parseResponse(res));
      }
    } catch (e) {
      log('getVendorCategoryByCategoryId error: $e');
    }
    return null;
  }

  static Future<ReviewAttributeModel?> getVendorReviewAttribute(String attributeId) async {
    try {
      final res = await ApiService().get('/catalog/review-attributes/$attributeId', needsAuth: false);
      if (ApiService().isSuccess(res)) {
        return ReviewAttributeModel.fromJson(ApiService().parseResponse(res));
      }
    } catch (e) {
      log('getVendorReviewAttribute error: $e');
    }
    return null;
  }

  static Future<List<AttributesModel>?> getAttributes() async {
    List<AttributesModel> attributeList = [];
    try {
      final res = await ApiService().get('/catalog/vendor-attributes', needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final list = _decodeList(res);
        if (list is List) {
          for (var element in list) {
            attributeList.add(AttributesModel.fromJson(Map<String, dynamic>.from(element)));
          }
        }
      }
    } catch (e) {
      log('getAttributes error: $e');
    }
    return attributeList;
  }

  static Future<DeliveryCharge?> getDeliveryCharge() async {
    try {
      final res = await ApiService().get(ApiConfig.settings, needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        if (data['DeliveryCharge'] is Map) {
          return DeliveryCharge.fromJson(Map<String, dynamic>.from(data['DeliveryCharge']));
        }
      }
    } catch (e) {
      log('getDeliveryCharge error: $e');
    }
    return null;
  }

  static Future<List<DineInBookingModel>> getDineInBooking(bool isUpcoming) async {
    List<DineInBookingModel> list = [];
    try {
      final res = await ApiService().get(
        ApiConfig.dineIn,
        queryParams: {
          'vendorID': Constant.userModel?.vendorID ?? '',
          'upcoming': isUpcoming.toString(),
        },
      );
      if (ApiService().isSuccess(res)) {
        final rawList = _decodeList(res);
        if (rawList is List) {
          for (var element in rawList) {
            list.add(DineInBookingModel.fromJson(Map<String, dynamic>.from(element)));
          }
        }
      }
    } catch (e) {
      log(e.toString());
    }
    return list;
  }

  static Future<List<CouponModel>> getAllVendorCoupons(String vendorId) async {
    List<CouponModel> coupon = [];
    try {
      final res = await ApiService().get(
        ApiConfig.coupons,
        queryParams: {'vendorId': vendorId},
        needsAuth: false,
      );
      if (ApiService().isSuccess(res)) {
        final rawList = _decodeList(res);
        if (rawList is List) {
          for (var element in rawList) {
            coupon.add(CouponModel.fromJson(Map<String, dynamic>.from(element)));
          }
        }
      }
    } catch (e) {
      log(e.toString());
    }
    return coupon;
  }

  static Future<bool?> setOrder(OrderModel orderModel) async {
    try {
      final res = await ApiService().post(ApiConfig.orders, orderModel.toJson());
      return ApiService().isSuccess(res);
    } catch (e) {
      log("Failed to setOrder: $e");
      return false;
    }
  }

  static Future<bool?> setCoupon(CouponModel orderModel) async {
    try {
      final body = Map<String, dynamic>.from(orderModel.toJson())..removeWhere((k, v) => v == null);
      final isUpdate = orderModel.id != null && orderModel.id!.isNotEmpty;
      final res = isUpdate
          ? await ApiService().patch('${ApiConfig.coupons}/${orderModel.id}', body)
          : await ApiService().post(ApiConfig.coupons, body);
      return ApiService().isSuccess(res);
    } catch (e) {
      log("Failed to setCoupon: $e");
      return false;
    }
  }

  static Future<bool?> deleteCoupon(CouponModel orderModel) async {
    try {
      final res = await ApiService().delete('${ApiConfig.coupons}/${orderModel.id}');
      return ApiService().isSuccess(res);
    } catch (e) {
      log("Failed to deleteCoupon: $e");
      return false;
    }
  }

  static Future<List<CouponModel>> getOffer(String vendorId) async {
    List<CouponModel> list = [];
    try {
      final res = await ApiService().get(ApiConfig.couponsMine);
      if (ApiService().isSuccess(res)) {
        final rawList = _decodeList(res);
        if (rawList is List) {
          for (var element in rawList) {
            list.add(CouponModel.fromJson(Map<String, dynamic>.from(element)));
          }
        }
      }
    } catch (e) {
      log(e.toString());
    }
    return list;
  }

  static Future<List<DocumentModel>> getDocumentList() async {
    List<DocumentModel> documentList = [];
    try {
      final res = await ApiService().get(
        '/catalog/document-types',
        queryParams: {'audience': 'vendor'},
        needsAuth: false,
      );
      if (ApiService().isSuccess(res)) {
        final rawList = _decodeList(res);
        if (rawList is List) {
          for (var element in rawList) {
            documentList.add(DocumentModel.fromJson(Map<String, dynamic>.from(element)));
          }
        }
      }
    } catch (e) {
      log(e.toString());
    }
    return documentList;
  }

  static Future<DriverDocumentModel?> getDocumentOfDriver() async {
    try {
      final res = await ApiService().get(ApiConfig.userDocuments);
      if (ApiService().isSuccess(res)) {
        final decoded = jsonDecode(res.body);
        if (decoded is List) {
          return DriverDocumentModel(
            documents: decoded.whereType<Map>().map((e) => Documents.fromJson(Map<String, dynamic>.from(e))).toList(),
          );
        } else if (decoded is Map) {
          return DriverDocumentModel.fromJson(Map<String, dynamic>.from(decoded));
        }
      }
    } catch (e) {
      log('getDocumentOfDriver error: $e');
    }
    return null;
  }

  static Future addRestaurantInbox(InboxModel inboxModel) async {
    await ApiService().post(ApiConfig.chatThreads, inboxModel.toJson());
    return inboxModel;
  }

  static Future addRestaurantChat(ConversationModel conversationModel) async {
    await ApiService().post(
      ApiConfig.chatMessagesById(conversationModel.orderId ?? ''),
      conversationModel.toJson(),
    );
    return conversationModel;
  }

  static Future<bool> uploadDriverDocument(Documents documents) async {
    try {
      final res = await ApiService().post(ApiConfig.userDocuments, documents.toJson());
      return ApiService().isSuccess(res);
    } catch (e) {
      log(e.toString());
      return false;
    }
  }

  static Future<DeliveryCharge?> getDelivery() async {
    return getDeliveryCharge();
  }

  static Map<String, dynamic> _vendorToApiPayload(VendorModel vendor) {
    final payload = <String, dynamic>{
      if ((vendor.title ?? '').isNotEmpty) 'title': vendor.title,
      if (vendor.description != null) 'description': vendor.description,
      if (vendor.phonenumber != null) 'phone': vendor.phonenumber,
      if (vendor.location != null) 'address': vendor.location,
      if (vendor.latitude != null) 'latitude': vendor.latitude,
      if (vendor.longitude != null) 'longitude': vendor.longitude,
      if (vendor.photo != null) 'photo': vendor.photo,
      if (vendor.photos != null) 'photos': vendor.photos!.map((e) => e.toString()).toList(),
      if (vendor.categoryID != null) 'categoryIds': vendor.categoryID!.map((e) => e.toString()).toList(),
      if (vendor.filters != null)
        'filters': vendor.filters!.toJson().map((k, v) => MapEntry(k, v?.toString() ?? 'No')),
      if (vendor.deliveryCharge != null)
        'deliveryCharge': {
          'minimumDeliveryChargesWithinKm': vendor.deliveryCharge!.minimumDeliveryChargesWithinKm ?? 0,
          'minimumDeliveryCharges': vendor.deliveryCharge!.minimumDeliveryCharges ?? 0,
          'deliveryChargesPerKm': vendor.deliveryCharge!.deliveryChargesPerKm ?? 0,
        },
      if (vendor.isSelfDelivery != null) 'isSelfDelivery': vendor.isSelfDelivery,
      if (vendor.packagingCharge != null)
        'packagingCharge': double.tryParse(vendor.packagingCharge.toString()) ?? 0,
      if (vendor.workingHours != null)
        'workingHours': vendor.workingHours!.map((v) => v.toJson()).toList(),
      if (vendor.dineInActive != null) 'dineInActive': vendor.dineInActive,
      if (vendor.openDineTime != null) 'openDineTime': vendor.openDineTime,
      if (vendor.closeDineTime != null) 'closeDineTime': vendor.closeDineTime,
      if (vendor.enabledDiveInFuture != null) 'enabledDineInFuture': vendor.enabledDiveInFuture,
      if (vendor.restaurantCost != null && vendor.restaurantCost!.isNotEmpty)
        'restaurantCost': double.tryParse(vendor.restaurantCost.toString()) ?? 0,
      if (vendor.restaurantMenuPhotos != null)
        'menuPhotos': vendor.restaurantMenuPhotos!.map((e) => e.toString()).toList(),
      if (vendor.specialDiscount != null)
        'specialDiscount': vendor.specialDiscount!
            .map((d) => {
                  'day': d.day,
                  'timeslot': (d.timeslot ?? [])
                      .where((t) => (t.from ?? '').isNotEmpty && (t.to ?? '').isNotEmpty)
                      .map((t) => {
                            'from': t.from ?? '',
                            'to': t.to ?? '',
                            'discount': double.tryParse(t.discount ?? '0') ?? 0,
                            'discountType': (t.type == 'amount' || t.discountType == 'amount')
                                ? 'amount'
                                : 'percentage',
                            'type': (t.discountType?.toLowerCase().contains('dine') == true ||
                                    t.type?.toLowerCase().contains('dine') == true)
                                ? 'dinein'
                                : 'delivery',
                          })
                      .toList(),
                })
            .toList(),
      if (vendor.specialDiscountEnable != null) 'specialDiscountEnabled': vendor.specialDiscountEnable,
    };
    return payload;
  }

  static Future<VendorModel?> firebaseCreateNewVendor(VendorModel vendor) async {
    try {
      final res = await ApiService().post(ApiConfig.vendors, _vendorToApiPayload(vendor));
      if (ApiService().isSuccess(res)) {
        final created = VendorModel.fromJson(ApiService().parseResponse(res));
        vendor.id = created.id ?? vendor.id;
        if ((vendor.id ?? '').isNotEmpty) {
          _vendorSessionCache[vendor.id!] = created;
          await Preferences.setString(Preferences.vendorId, vendor.id!);
        }
        Constant.userModel?.vendorID = vendor.id;
        vendor.fcmToken = Constant.userModel?.fcmToken;
        Constant.vendorAdminCommission = vendor.adminCommission;
        if (Constant.userModel != null) {
          await FireStoreUtils.updateUser(Constant.userModel!);
        }
        return created;
      }
      log('firebaseCreateNewVendor failed: ${res.statusCode} ${res.body}');
    } catch (e) {
      log('firebaseCreateNewVendor error: $e');
    }
    return null;
  }

  static Future<VendorModel?> updateVendor(VendorModel vendor) async {
    try {
      final res = await ApiService().patch('/vendors/me', _vendorToApiPayload(vendor));
      if (ApiService().isSuccess(res)) {
        final updated = VendorModel.fromJson(ApiService().parseResponse(res));
        final vid = updated.id ?? vendor.id ?? '';
        if (vid.isNotEmpty) {
          _vendorSessionCache[vid] = updated;
        }
        Constant.vendorAdminCommission = updated.adminCommission ?? vendor.adminCommission;
        return updated;
      }
      log('updateVendor failed: ${res.statusCode} ${res.body}');
    } catch (e) {
      log('updateVendor error: $e');
    }
    return null;
  }

  static Future<bool?> deleteUser() async {
    return await deleteAuthUser(FireStoreUtils.getCurrentUid());
  }

  static Future<bool> deleteAuthUser(String uid) async {
    try {
      final res = await ApiService().delete(ApiConfig.userMe);
      return ApiService().isSuccess(res);
    } catch (e) {
      log('deleteAuthUser error: $e');
      return false;
    }
  }

  static Future<Url> uploadChatImageToFireStorage(File image, BuildContext context) async {
    ShowToastDialog.showLoader("Please wait");
    var uniqueID = const Uuid().v4();
    final downloadUrl = await Constant.uploadUserImageToFireStorage(image, 'images', '$uniqueID.png');
    final mime = lookupMimeType(image.path) ?? 'image/png';
    ShowToastDialog.closeLoader();
    return Url(mime: mime, url: downloadUrl);
  }

  static Future<ChatVideoContainer?> uploadChatVideoToFireStorage(BuildContext context, File video) async {
    try {
      ShowToastDialog.showLoader("Uploading video...");
      final String uniqueID = const Uuid().v4();
      final String videoUrl = await Constant.uploadUserImageToFireStorage(video, 'videos', '$uniqueID.mp4');
      ShowToastDialog.showLoader("Generating thumbnail...");
      File thumbnail = await VideoCompress.getFileThumbnail(
        video.path,
        quality: 75,
        position: -1,
      );

      final String thumbnailID = const Uuid().v4();
      final String thumbnailUrl = await Constant.uploadUserImageToFireStorage(thumbnail, 'thumbnails', '$thumbnailID.jpg');
      ShowToastDialog.closeLoader();

      return ChatVideoContainer(videoUrl: Url(url: videoUrl, mime: 'video/mp4'), thumbnailUrl: thumbnailUrl);
    } catch (e) {
      ShowToastDialog.closeLoader();
      ShowToastDialog.showToast("Error: ${e.toString()}");
      return null;
    }
  }

  static Future<String> uploadImageOfStory(File image, BuildContext context, String extansion) async {
    return await Constant.uploadUserImageToFireStorage(image, 'Story/images', image.path.split('/').last);
  }

  static Future<File> _compressVideo(File file) async {
    MediaInfo? info = await VideoCompress.compressVideo(file.path, quality: VideoQuality.DefaultQuality, deleteOrigin: false, includeAudio: true, frameRate: 24);
    if (info != null) {
      return File(info.path!);
    } else {
      return file;
    }
  }

  static Future<String?> uploadVideoStory(File video, BuildContext context) async {
    var uniqueID = const Uuid().v4();
    File compressedVideo = await _compressVideo(video);
    return await Constant.uploadUserImageToFireStorage(compressedVideo, 'Story', '$uniqueID.mp4');
  }

  static Future<String> uploadVideoThumbnailToFireStorage(File file) async {
    var uniqueID = const Uuid().v4();
    return await Constant.uploadUserImageToFireStorage(file, 'thumbnails', '$uniqueID.png');
  }

  static Future<StoryModel?> getStory(String vendorId) async {
    try {
      final res = await ApiService().get(ApiConfig.stories, queryParams: {'vendorIds': vendorId}, needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final list = _decodeList(res);
        if (list is List && list.isNotEmpty) {
          return StoryModel.fromJson(Map<String, dynamic>.from(list.first));
        }
      }
    } catch (e) {
      log('getStory error: $e');
    }
    return null;
  }

  static Future addOrUpdateStory(StoryModel storyModel) async {
    try {
      await ApiService().post(ApiConfig.stories, storyModel.toJson());
    } catch (e) {
      ShowToastDialog.closeLoader();
    }
  }

  static Future removeStory(String storyId) async {
    if (storyId.isEmpty) return;
    await ApiService().delete('${ApiConfig.stories}/$storyId');
  }

  static Future<WithdrawMethodModel?> getWithdrawMethod({required String userId}) async {
    try {
      final res = await ApiService().get(ApiConfig.payoutsMethod);
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        if (data.isNotEmpty) {
          return WithdrawMethodModel.fromJson(Map<String, dynamic>.from(data));
        }
      }
    } catch (e) {
      log('getWithdrawMethod error: $e');
    }
    return null;
  }

  static Future<WithdrawMethodModel?> setWithdrawMethod(WithdrawMethodModel withdrawMethodModel) async {
    if (withdrawMethodModel.id == null) {
      withdrawMethodModel.id = const Uuid().v4();
      if (Constant.userModel?.role == Constant.userRoleEmployee) {
        VendorModel? vendorModel = await FireStoreUtils.getVendorById(Constant.userModel!.vendorID!);
        withdrawMethodModel.userId = vendorModel?.author ?? '';
      } else {
        withdrawMethodModel.userId = FireStoreUtils.getCurrentUid();
      }
    }
    await ApiService().put(ApiConfig.payoutsMethod, {'data': withdrawMethodModel.toJson()});
    return withdrawMethodModel;
  }

  static Future<EmailTemplateModel?> getEmailTemplates(String type) async {
    try {
      final res = await ApiService().get('/catalog/email-templates', queryParams: {'type': type}, needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        if (data.isNotEmpty) {
          return EmailTemplateModel.fromJson(Map<String, dynamic>.from(data));
        }
      }
    } catch (e) {
      log('getEmailTemplates error: $e');
    }
    return null;
  }

  static Future<void> sendPayoutMail({required String amount, required String payoutrequestid}) async {
    EmailTemplateModel? emailTemplateModel = await FireStoreUtils.getEmailTemplates(Constant.payoutRequest);
    if (emailTemplateModel == null) return;

    String body = emailTemplateModel.subject.toString();
    body = body.replaceAll("{userid}", Constant.userModel!.id.toString());

    String newString = emailTemplateModel.message.toString();
    newString = newString.replaceAll("{username}", Constant.userModel!.fullName());
    newString = newString.replaceAll("{userid}", Constant.userModel!.id.toString());
    newString = newString.replaceAll("{amount}", Constant.amountShow(amount: amount));
    newString = newString.replaceAll("{payoutrequestid}", payoutrequestid.toString());
    newString = newString.replaceAll("{usercontactinfo}", "${Constant.userModel!.email}\n${Constant.userModel!.phoneNumber}");
    await Constant.sendMail(subject: body, isAdmin: emailTemplateModel.isSendToAdmin, body: newString, recipients: [Constant.userModel!.email]);
  }

  static Future<NotificationModel?> getNotificationContent(String type) async {
    try {
      final res = await ApiService().get('/catalog/notifications', queryParams: {'type': type}, needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        if (data.isNotEmpty) {
          return NotificationModel.fromJson(Map<String, dynamic>.from(data));
        }
      }
    } catch (e) {
      log('getNotificationContent error: $e');
    }
    return NotificationModel(id: "", message: "Notification setup is pending", subject: "setup notification", type: "");
  }

  static Future<bool?> setBookedOrder(DineInBookingModel orderModel) async {
    try {
      final res = await ApiService().patch('${ApiConfig.dineIn}/${orderModel.id}/status', {'status': orderModel.status});
      return ApiService().isSuccess(res);
    } catch (e) {
      log("Failed to setBookedOrder: $e");
      return false;
    }
  }

  static Future<bool?> setProduct(ProductModel orderModel) async {
    return updateProduct(orderModel);
  }

  static Future<String> uploadUserImageToFireStorage(File image, String userID) async {
    return await Constant.uploadUserImageToFireStorage(image, 'images', '$userID.png');
  }

  static Future<List<SubscriptionPlanModel>> getAllSubscriptionPlans() async {
    List<SubscriptionPlanModel> subscriptionPlanModels = [];
    try {
      final res = await ApiService().get(ApiConfig.subscriptionPlans, needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final list = _decodeList(res);
        if (list is List) {
          for (var element in list) {
            final plan = SubscriptionPlanModel.fromJson(Map<String, dynamic>.from(element));
            if (plan.id != Constant.commissionSubscriptionID) {
              subscriptionPlanModels.add(plan);
            }
          }
        }
      }
    } catch (e) {
      log('getAllSubscriptionPlans error: $e');
    }
    return subscriptionPlanModels;
  }

  static Future<SubscriptionPlanModel?> getSubscriptionPlanById({required String planId}) async {
    if (planId.isEmpty) return SubscriptionPlanModel();
    try {
      final res = await ApiService().get('${ApiConfig.subscriptionPlans}/$planId', needsAuth: false);
      if (ApiService().isSuccess(res)) {
        return SubscriptionPlanModel.fromJson(ApiService().parseResponse(res));
      }
    } catch (e) {
      log('getSubscriptionPlanById error: $e');
    }
    return SubscriptionPlanModel();
  }

  static Future<SubscriptionPlanModel> setSubscriptionPlan(SubscriptionPlanModel subscriptionPlanModel) async {
    if (subscriptionPlanModel.id?.isEmpty == true) {
      subscriptionPlanModel.id = const Uuid().v4();
    }
    await ApiService().post(ApiConfig.subscriptionPlans, subscriptionPlanModel.toJson());
    return subscriptionPlanModel;
  }

  static Future<bool?> setSubscriptionTransaction(SubscriptionHistoryModel subscriptionPlan) async {
    try {
      final res = await ApiService().post('${ApiConfig.subscriptions}/purchase', {
        'planId': subscriptionPlan.subscriptionPlan?.id ?? '',
        'paymentMethod': subscriptionPlan.paymentType == 'free' ? 'free' : 'wallet',
      });
      return ApiService().isSuccess(res);
    } catch (e) {
      log("Failed to setSubscriptionTransaction: $e");
      return false;
    }
  }

  static Future<List<SubscriptionHistoryModel>> getSubscriptionHistory() async {
    List<SubscriptionHistoryModel> subscriptionHistoryList = [];
    try {
      final res = await ApiService().get('${ApiConfig.subscriptions}/history');
      if (ApiService().isSuccess(res)) {
        final list = _decodeList(res);
        if (list is List) {
          for (var element in list) {
            subscriptionHistoryList.add(SubscriptionHistoryModel.fromJson(Map<String, dynamic>.from(element)));
          }
        }
      }
    } catch (e) {
      log('getSubscriptionHistory error: $e');
    }
    return subscriptionHistoryList;
  }

  static Future<AdvertisementModel> firebaseCreateAdvertisement(AdvertisementModel model) async {
    try {
      final body = Map<String, dynamic>.from(model.toJson())..removeWhere((k, v) => v == null);
      final res = await ApiService().post(ApiConfig.advertisements, body);
      if (ApiService().isSuccess(res)) {
        return AdvertisementModel.fromJson(ApiService().parseResponse(res));
      }
    } catch (e) {
      log('firebaseCreateAdvertisement error: $e');
    }
    return model;
  }

  static Future<AdvertisementModel> firebaseUpdateAdvertisement(AdvertisementModel model) async {
    if ((model.id ?? '').isEmpty) return model;
    try {
      final body = Map<String, dynamic>.from(model.toJson())..removeWhere((k, v) => v == null);
      final res = await ApiService().patch('${ApiConfig.advertisements}/${model.id}', body);
      if (ApiService().isSuccess(res)) {
        return AdvertisementModel.fromJson(ApiService().parseResponse(res));
      }
    } catch (e) {
      log('firebaseUpdateAdvertisement error: $e');
    }
    return model;
  }

  static Future<AdvertisementModel> removeAdvertisement(AdvertisementModel model) async {
    if ((model.id ?? '').isEmpty) return model;
    try {
      await ApiService().delete('${ApiConfig.advertisements}/${model.id}');
    } catch (e) {
      log('removeAdvertisement error: $e');
    }
    return model;
  }

  static Future<AdvertisementModel> pauseAndResumeAdvertisement(AdvertisementModel model) async {
    if ((model.id ?? '').isEmpty) return model;
    try {
      await ApiService().patch('${ApiConfig.advertisements}/${model.id}', model.toJson());
    } catch (e) {
      log('pauseAndResumeAdvertisement error: $e');
    }
    return model;
  }

  static Future<List<RatingModel>> getOrderReviewsByVenderId({required String venderId}) async {
    List<RatingModel> ratingModelList = [];
    try {
      final res = await ApiService().get(ApiConfig.reviews, queryParams: {'vendorId': venderId});
      if (ApiService().isSuccess(res)) {
        final list = _decodeList(res);
        if (list is List) {
          for (var element in list) {
            ratingModelList.add(RatingModel.fromJson(Map<String, dynamic>.from(element)));
          }
        }
      }
    } catch (e) {
      log(e.toString());
    }
    return ratingModelList;
  }

  static Future<List<UserModel>> getAvalibleDrivers() async {
    List<UserModel> driverList = [];
    try {
      final res = await ApiService().get(ApiConfig.vendorStaffEmployees);
      if (ApiService().isSuccess(res)) {
        final list = _decodeList(res);
        if (list is List) {
          for (var element in list) {
            final user = UserModel.fromJson(Map<String, dynamic>.from(element));
            if (user.role == Constant.userRoleDriver && user.active == true && user.isActive == true) {
              driverList.add(user);
            }
          }
        }
      }
    } catch (e) {
      log("Error fetching drivers: ${e.toString()}");
    }
    return driverList;
  }

  static Future<List<UserModel>> getAllDrivers() async {
    List<UserModel> driverList = [];
    try {
      final res = await ApiService().get(ApiConfig.vendorStaffEmployees);
      if (ApiService().isSuccess(res)) {
        final list = _decodeList(res);
        if (list is List) {
          for (var element in list) {
            final user = UserModel.fromJson(Map<String, dynamic>.from(element));
            if (user.role == Constant.userRoleDriver) {
              driverList.add(user);
            }
          }
        }
      }
    } catch (e) {
      log("Error fetching drivers: ${e.toString()}");
    }
    return driverList;
  }

  static void setSeen() {
    final currentUserId = FireStoreUtils.getCurrentUid();
    if (currentUserId.isEmpty) return;
    ApiService().post(ApiConfig.chatSeenById(currentUserId), {}).catchError((e) {
      log('setSeen error: $e');
      return http.Response('', 500);
    });
  }

  static void stopSeenListener() {}

  static Future<List<InboxModel>> getChatThreads({required String chatType, String? type}) async {
    List<InboxModel> threads = [];
    try {
      final params = <String, String>{'chatType': chatType};
      if (type != null && type.isNotEmpty) {
        params['type'] = type;
      }
      final res = await ApiService().get(ApiConfig.chatThreads, queryParams: params);
      if (ApiService().isSuccess(res)) {
        final list = _decodeList(res, keys: const ['items', 'data', 'threads']);
        if (list is List) {
          for (var element in list) {
            threads.add(InboxModel.fromJson(Map<String, dynamic>.from(element)));
          }
        }
      }
    } catch (e) {
      log('getChatThreads error: $e');
    }
    return threads;
  }

  static Future<String?> openChatThread({required String orderId, String withParty = 'customer'}) async {
    if (orderId.isEmpty) return null;
    try {
      final res = await ApiService().post(ApiConfig.chatThreads, {
        'orderId': orderId,
        'with': withParty,
      });
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        final id = data['id']?.toString();
        if (id != null && id.isNotEmpty) return id;
      }
    } catch (e) {
      log('openChatThread error: $e');
    }
    return null;
  }

  static Future<ConversationModel> addChat(ConversationModel conversationModel, {String? threadId}) async {
    String? targetThreadId = (threadId != null && threadId.isNotEmpty) ? threadId : null;
    if (targetThreadId == null && (conversationModel.orderId ?? '').isNotEmpty) {
      targetThreadId = await openChatThread(orderId: conversationModel.orderId!);
    }
    if (targetThreadId != null && targetThreadId.isNotEmpty) {
      final body = <String, dynamic>{
        'messageType': (conversationModel.messageType ?? '').isNotEmpty ? conversationModel.messageType : 'text',
        if ((conversationModel.message ?? '').isNotEmpty) 'message': conversationModel.message,
        if ((conversationModel.url?.url ?? '').isNotEmpty) 'url': conversationModel.url!.url,
        if ((conversationModel.url?.mime ?? '').isNotEmpty) 'mime': conversationModel.url!.mime,
        if ((conversationModel.videoThumbnail ?? '').isNotEmpty) 'videoThumbnail': conversationModel.videoThumbnail,
        if (conversationModel.recordingTimer != null) 'recordingTimer': conversationModel.recordingTimer.toString(),
      };
      await ApiService().post(ApiConfig.chatMessagesById(targetThreadId), body);
    }
    return conversationModel;
  }

  static Future<InboxModel> addInbox(InboxModel inboxModel) async {
    if ((inboxModel.orderId ?? '').isNotEmpty) {
      final withParty = inboxModel.chatType == Constant.userRoleDriver ? 'driver' : 'customer';
      await openChatThread(orderId: inboxModel.orderId!, withParty: withParty);
    }
    return inboxModel;
  }

  static Future<bool?> setEmployeeRole(EmployeeRoleModel employeeRoleModel) async {
    try {
      final isUpdate = employeeRoleModel.id != null && employeeRoleModel.id!.isNotEmpty;
      final res = isUpdate
          ? await ApiService().patch('${ApiConfig.vendorStaffRoles}/${employeeRoleModel.id}', employeeRoleModel.toJson())
          : await ApiService().post(ApiConfig.vendorStaffRoles, employeeRoleModel.toJson());
      return ApiService().isSuccess(res);
    } catch (e) {
      log("Failed to setEmployeeRole: $e");
      return false;
    }
  }

  static Future<List<EmployeeRoleModel>> getAllEmployeeRoles({bool isActive = false}) async {
    try {
      final res = await ApiService().get(ApiConfig.vendorStaffRoles);
      if (ApiService().isSuccess(res)) {
        final list = _decodeList(res);
        if (list is List) {
          final roles = list.map((doc) => EmployeeRoleModel.fromJson(Map<String, dynamic>.from(doc))).toList();
          if (isActive) {
            return roles.where((r) => r.isEnable == true).toList();
          }
          return roles;
        }
      }
    } catch (error) {
      log("Failed to get employee roles: $error");
    }
    return [];
  }

  static Future<EmployeeRoleModel?> getEmployeeRoleById(String id) async {
    try {
      final roles = await getAllEmployeeRoles();
      for (final role in roles) {
        if (role.id == id) return role;
      }
    } catch (error) {
      log("Failed to get employee role by ID: $error");
    }
    return null;
  }

  static Future<bool> deleteEmployeeRole(String id) async {
    if (id.isEmpty) return false;
    try {
      final res = await ApiService().delete('${ApiConfig.vendorStaffRoles}/$id');
      return ApiService().isSuccess(res);
    } catch (error) {
      log("Failed to delete employee role: $error");
      return false;
    }
  }

  static Future<List<UserModel>> getAllEmployee() async {
    List<UserModel> employeeList = [];
    try {
      final res = await ApiService().get(ApiConfig.vendorStaffEmployees);
      if (ApiService().isSuccess(res)) {
        final list = _decodeList(res);
        if (list is List) {
          for (var element in list) {
            final user = UserModel.fromJson(Map<String, dynamic>.from(element));
            if (user.role == Constant.userRoleEmployee) {
              employeeList.add(user);
            }
          }
        }
      }
    } catch (e) {
      log("Error fetching employees: ${e.toString()}");
    }
    return employeeList;
  }

  static Future<UserModel?> getUserByPhoneNumber(
      {required String countryCode, required String phoneNumber}) async {
    try {
      final token = Preferences.getString(Preferences.accessToken);
      if (token.isEmpty) return null;
      final res = await ApiService().get(ApiConfig.me);
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        if (data['id'] != null) {
          final user = UserModel.fromJson(Map<String, dynamic>.from(data));
          if (user.phoneNumber == phoneNumber) {
            return user;
          }
        }
      }
    } catch (error) {
      log("Failed to get user by phone: $error");
    }
    return null;
  }

  static Future<UserModel?> getUserByEmail(String email) async {
    final normalizedEmail = email.trim().toLowerCase();
    try {
      final token = Preferences.getString(Preferences.accessToken);
      if (token.isEmpty) return null;
      final res = await ApiService().get(ApiConfig.me);
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        if (data['id'] != null) {
          final user = UserModel.fromJson(Map<String, dynamic>.from(data));
          if (user.email?.toLowerCase() == normalizedEmail) {
            return user;
          }
        }
      }
    } catch (error) {
      log("Failed to get user by email: $error");
    }
    return null;
  }

  static void setSeenChatForOrder({required String orderId, String? threadId}) {
    final targetId = (threadId != null && threadId.isNotEmpty) ? threadId : orderId;
    if (targetId.isEmpty) return;
    ApiService().post(ApiConfig.chatSeenById(targetId), {}).catchError((e) {
      log('setSeenChatForOrder error: $e');
      return http.Response('', 500);
    });
  }

  static Future<UserModel?> getUserByEmailRole(String email) async {
    return getUserByEmail(email);
  }

  static void stopSeenForOrderListener() {}
}
