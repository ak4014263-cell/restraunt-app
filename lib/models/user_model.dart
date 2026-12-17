import 'package:restaurant/utils/timestamp.dart';
import 'package:restaurant/constant/constant.dart';
import 'package:restaurant/models/subscription_plan_model.dart';

class UserModel {
  String? id;
  String? firstName;
  String? lastName;
  String? email;
  String? profilePictureURL;
  String? fcmToken;
  String? countryCode;
  String? countryISOCode;
  String? phoneNumber;
  num? walletAmount;
  bool? active;
  bool? isActive;
  bool? isDocumentVerify;
  Timestamp? createdAt;
  String? role;
  UserLocation? location;
  UserBankDetails? userBankDetails;
  List<ShippingAddress>? shippingAddress;
  String? carName;
  String? carNumber;
  String? carPictureURL;
  List<dynamic>? inProgressOrderID;
  List<dynamic>? orderRequestData;
  String? vendorID;
  String? zoneId;
  num? rotation;
  String? appIdentifier;
  String? provider;
  String? subscriptionPlanId;
  Timestamp? subscriptionExpiryDate;
  SubscriptionPlanModel? subscriptionPlan;
  String? employeePermissionId;
  bool? isAutoVerify;
  bool? isTermsAccepted;
  Timestamp? termsAcceptedAt;

  UserModel(
      {this.id,
      this.firstName,
      this.lastName,
      this.active,
      this.isActive,
      this.isDocumentVerify,
      this.email,
      this.profilePictureURL,
      this.fcmToken,
      this.countryCode,
      this.countryISOCode,
      this.phoneNumber,
      this.walletAmount,
      this.createdAt,
      this.role,
      this.location,
      this.shippingAddress,
      this.carName,
      this.carNumber,
      this.carPictureURL,
      this.inProgressOrderID,
      this.orderRequestData,
      this.vendorID,
      this.zoneId,
      this.rotation,
      this.appIdentifier,
      this.provider,
      this.subscriptionPlanId,
      this.subscriptionExpiryDate,
      this.subscriptionPlan,
      this.employeePermissionId,
      this.isAutoVerify,
      this.isTermsAccepted,
      this.termsAcceptedAt});

  String fullName() {
    return "${firstName ?? ''} ${lastName ?? ''}";
  }

  static num? _parseNum(dynamic value) {
    if (value == null) return null;
    if (value is num) return value;
    if (value is String) return num.tryParse(value);
    return null;
  }

  UserModel.fromJson(Map<String, dynamic> json) {
    id = json['id']?.toString();
    zoneId = json['zoneId']?.toString() ?? '';
    email = json['email'];
    firstName = json['firstName'];
    lastName = json['lastName'];
    profilePictureURL = json['profilePictureURL'] ?? json['profilePictureUrl'];
    fcmToken = json['fcmToken'];
    countryCode = json['countryCode'];
    countryISOCode = json['countryISOCode'] ?? json['countryIsoCode'];
    phoneNumber = json['phoneNumber'];
    walletAmount = _parseNum(
          json['vendorWalletAmount'] ??
              (json['ownedVendor'] is Map ? json['ownedVendor']['walletAmount'] : null) ??
              json['wallet_amount'] ??
              json['walletAmount'],
        ) ??
        0;
    createdAt = Timestamp.parse(json['createdAt']);
    active = json['active'];
    isActive = json['isActive'] ?? json['isOnline'];
    isDocumentVerify =
        json['isDocumentVerify'] ?? json['isDocumentVerified'] ?? false;
    role = json['role'] ?? 'user';
    location = json['location'] is Map
        ? UserLocation.fromJson(Map<String, dynamic>.from(json['location']))
        : null;
    final rawBank = json['userBankDetails'] ?? json['bankDetails'];
    userBankDetails = rawBank is Map
        ? UserBankDetails.fromJson(Map<String, dynamic>.from(rawBank))
        : null;
    // Migrate legacy top-level GST/PAN (admin) into userBankDetails used by the restaurant app.
    final topGst = (json['gstNumber'] ?? '').toString().trim();
    final topPan = (json['panNumber'] ?? '').toString().trim();
    if (topGst.isNotEmpty || topPan.isNotEmpty) {
      userBankDetails ??= UserBankDetails();
      if (userBankDetails!.gstNumber.trim().isEmpty && topGst.isNotEmpty) {
        userBankDetails!.gstNumber = topGst;
        userBankDetails!.isGstAvailable = true;
      }
      if (userBankDetails!.panNumber.trim().isEmpty && topPan.isNotEmpty) {
        userBankDetails!.panNumber = topPan;
        if (topGst.isNotEmpty) userBankDetails!.isGstAvailable = true;
      }
    }
    final rawAddr = json['shippingAddress'] ?? json['addresses'];
    if (rawAddr is List) {
      shippingAddress = <ShippingAddress>[];
      for (final v in rawAddr) {
        if (v is Map) {
          shippingAddress!
              .add(ShippingAddress.fromJson(Map<String, dynamic>.from(v)));
        }
      }
    }
    carName = json['carName'];
    carNumber = json['carNumber'];
    carPictureURL = json['carPictureURL'] ?? json['carPictureUrl'];
    inProgressOrderID = json['inProgressOrderID'];
    orderRequestData = json['orderRequestData'];
    vendorID = (json['vendorID'] ?? json['vendorId'] ?? '').toString();
    rotation = _parseNum(json['rotation']);
    appIdentifier = json['appIdentifier'];
    provider = json['provider'];
    subscriptionPlanId = json['subscriptionPlanId']?.toString();
    subscriptionExpiryDate = Timestamp.parse(
        json['subscriptionExpiryDate'] ?? json['subscriptionExpiresAt']);
    final rawPlan = json['subscription_plan'] ?? json['subscriptionPlan'];
    subscriptionPlan = rawPlan is Map
        ? SubscriptionPlanModel.fromJson(Map<String, dynamic>.from(rawPlan))
        : null;
    employeePermissionId =
        (json['employeePermissionId'] ?? json['employeeRoleId'])?.toString();
    isAutoVerify = json['isAutoVerify'];
    isTermsAccepted = json['isTermsAccepted'] ?? false;
    termsAcceptedAt = Timestamp.parse(json['termsAcceptedAt']);
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['email'] = email;
    data['zoneId'] = zoneId;
    data['firstName'] = firstName;
    data['lastName'] = lastName;
    data['profilePictureURL'] = profilePictureURL;
    data['fcmToken'] = fcmToken;
    data['countryCode'] = countryCode;
    data['countryISOCode'] = countryISOCode;
    data['phoneNumber'] = phoneNumber;
    data['wallet_amount'] = walletAmount ?? 0;
    data['createdAt'] = createdAt;
    data['active'] = active;
    data['role'] = role;
    data['isDocumentVerify'] = isDocumentVerify;
    if (location != null) {
      data['location'] = location!.toJson();
    }
    if (userBankDetails != null) {
      data['userBankDetails'] = userBankDetails!.toJson();
      // Mirror for admin vendor edit screens that still read top-level fields.
      data['gstNumber'] = userBankDetails!.gstNumber;
      data['panNumber'] = userBankDetails!.panNumber;
    }
    if (shippingAddress != null) {
      data['shippingAddress'] =
          shippingAddress!.map((v) => v.toJson()).toList();
    }
    if (role == Constant.userRoleDriver) {
      data['vendorID'] = vendorID;
      data['isActive'] = isActive;
      data['carName'] = carName;
      data['carNumber'] = carNumber;
      data['carPictureURL'] = carPictureURL;
      data['inProgressOrderID'] = inProgressOrderID;
      data['orderRequestData'] = orderRequestData;
      data['rotation'] = rotation;
    }
    if (role == Constant.userRoleVendor) {
      data['vendorID'] = vendorID;
      data['subscriptionPlanId'] = subscriptionPlanId;
      data['subscriptionExpiryDate'] = subscriptionExpiryDate;
      data['subscription_plan'] = subscriptionPlan?.toJson();
    }
    if (role == Constant.userRoleEmployee) {
      data['vendorID'] = vendorID;
      data['employeePermissionId'] = employeePermissionId;
    }
    data['appIdentifier'] = appIdentifier;
    data['provider'] = provider;
    data['isAutoVerify'] = isAutoVerify;
    data['isTermsAccepted'] = isTermsAccepted ?? false;
    data['termsAcceptedAt'] = termsAcceptedAt;
    return data;
  }
}

class UserLocation {
  double? latitude;
  double? longitude;

  UserLocation({this.latitude, this.longitude});

  UserLocation.fromJson(Map<String, dynamic> json) {
    latitude = json['latitude'] is num
        ? (json['latitude'] as num).toDouble()
        : double.tryParse(json['latitude']?.toString() ?? '');
    longitude = json['longitude'] is num
        ? (json['longitude'] as num).toDouble()
        : double.tryParse(json['longitude']?.toString() ?? '');
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['latitude'] = latitude;
    data['longitude'] = longitude;
    return data;
  }
}

class ShippingAddress {
  String? id;
  String? address;
  String? addressAs;
  String? landmark;
  String? locality;
  UserLocation? location;
  bool? isDefault;

  ShippingAddress(
      {this.address,
      this.landmark,
      this.locality,
      this.location,
      this.isDefault,
      this.addressAs,
      this.id});

  ShippingAddress.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    address = json['address'];
    landmark = json['landmark'];
    locality = json['locality'];
    isDefault = json['isDefault'];
    addressAs = json['addressAs'];
    location = json['location'] == null
        ? null
        : UserLocation.fromJson(json['location']);
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['address'] = address;
    data['landmark'] = landmark;
    data['locality'] = locality;
    data['isDefault'] = isDefault;
    data['addressAs'] = addressAs;
    if (location != null) {
      data['location'] = location!.toJson();
    }
    return data;
  }

  String getFullAddress() {
    return '${address == null || address!.isEmpty ? "" : address} $locality ${landmark == null || landmark!.isEmpty ? "" : landmark.toString()}';
  }
}

class UserBankDetails {
  String bankName;
  String branchName;
  String holderName;
  String accountNumber;
  String otherDetails;
  bool isGstAvailable;
  String gstNumber;
  String panNumber;

  UserBankDetails({
    this.bankName = '',
    this.otherDetails = '',
    this.branchName = '',
    this.accountNumber = '',
    this.holderName = '',
    this.isGstAvailable = false,
    this.gstNumber = '',
    this.panNumber = '',
  });

  factory UserBankDetails.fromJson(Map<String, dynamic> parsedJson) {
    return UserBankDetails(
      bankName: parsedJson['bankName'] ?? '',
      branchName: parsedJson['branchName'] ?? '',
      holderName: parsedJson['holderName'] ?? '',
      accountNumber: parsedJson['accountNumber'] ?? '',
      otherDetails: parsedJson['otherDetails'] ?? '',
      isGstAvailable: parsedJson['isGstAvailable'] ?? false,
      gstNumber: parsedJson['gstNumber'] ?? '',
      panNumber: parsedJson['panNumber'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'bankName': bankName,
      'branchName': branchName,
      'holderName': holderName,
      'accountNumber': accountNumber,
      'otherDetails': otherDetails,
      'isGstAvailable': isGstAvailable,
      'gstNumber': gstNumber,
      'panNumber': panNumber,
    };
  }
}
