import 'package:restaurant/constant/constant.dart';
import 'package:restaurant/utils/timestamp.dart';
import 'package:restaurant/models/cart_product_model.dart';
import 'package:restaurant/models/cashback_model.dart';
import 'package:restaurant/models/driver_cashback_model.dart';
import 'package:restaurant/models/tax_model.dart';
import 'package:restaurant/models/user_model.dart';
import 'package:restaurant/models/vendor_model.dart';

class OrderModel {
  ShippingAddress? address;
  String? status;
  String? couponId;
  String? vendorID;
  String? driverID;
  num? discount;
  String? authorID;
  String? estimatedTimeToPrepare;
  Timestamp? createdAt;
  Timestamp? triggerDelivery;
  List<TaxModel>? taxSetting;
  List<TaxModel>? driverDeliveryTax;
  List<TaxModel>? packagingTax;
  List<TaxModel>? platformTax;
  String? paymentMethod;
  List<CartProductModel>? products;
  String? adminCommissionType;
  VendorModel? vendor;
  String? id;
  String? adminCommission;
  String? couponCode;
  Map<String, dynamic>? specialDiscount;
  String? deliveryCharge;
  Timestamp? scheduleTime;
  String? tipAmount;
  String? notes;
  UserModel? author;
  UserModel? driver;
  bool? takeAway;
  List<dynamic>? rejectedByDrivers;
  CashbackModel? cashback;
  DriverCashbackModel? driverCashback;
  bool? isFreeDelivery;
  bool? isPosOrder;
  String? taxScope;
  String? platformFee;
  /// e.g. shiprocket / shiprocket_pending
  String? deliveryPartner;
  /// Finer step text from the backend (Order Ready, Driver at Restaurant, ...). status is unchanged.
  String? stageLabel;
  ShiprocketInfo? shiprocket;
  OrderModel(
      {this.address,
      this.status,
      this.couponId,
      this.vendorID,
      this.driverID,
      this.discount,
      this.authorID,
      this.estimatedTimeToPrepare,
      this.createdAt,
      this.triggerDelivery,
      this.taxSetting,
      this.paymentMethod,
      this.products,
      this.adminCommissionType,
      this.vendor,
      this.id,
      this.adminCommission,
      this.couponCode,
      this.specialDiscount,
      this.deliveryCharge,
      this.scheduleTime,
      this.tipAmount,
      this.notes,
      this.author,
      this.driver,
      this.takeAway,
      this.rejectedByDrivers,
      this.cashback,
      this.driverCashback,
      this.isFreeDelivery,
      this.driverDeliveryTax,
      this.packagingTax,
      this.platformTax,
      this.taxScope,
      this.platformFee,
      this.isPosOrder,
      this.deliveryPartner,
      this.shiprocket});

  bool get isShiprocketPartner {
    final p = deliveryPartner ?? '';
    return p == 'shiprocket' || p == 'shiprocket_pending' || p.startsWith('shiprocket');
  }

  String? get shiprocketPickupOtp {
    final otp = shiprocket?.pickupOtp?.trim();
    if (otp == null || otp.isEmpty) return null;
    return otp;
  }

  /// Dialable phone for Tangzo / Shiprocket rider (restaurant → driver call).
  String? get deliveryPartnerCallPhone {
    final srPhone = shiprocket?.rider?.phone?.trim();
    if (srPhone != null && srPhone.isNotEmpty) return srPhone;
    final d = driver;
    if (d == null) return null;
    final phone = (d.phoneNumber ?? '').trim();
    if (phone.isEmpty) return null;
    if (phone.startsWith('+')) return phone;
    final cc = (d.countryCode ?? '').trim();
    if (cc.isEmpty) return phone;
    return '$cc$phone';
  }

  String get deliveryPartnerDisplayName {
    final srName = shiprocket?.rider?.name?.trim();
    if (srName != null && srName.isNotEmpty) return srName;
    final name = driver?.fullName().trim() ?? '';
    if (name.isNotEmpty) return name;
    if (isShiprocketPartner) return 'Shiprocket Rider';
    return 'Delivery Partner';
  }

  bool get hasDeliveryPartnerToCall {
    final phone = deliveryPartnerCallPhone;
    return phone != null && phone.isNotEmpty;
  }

  static String? _normalizeStatus(dynamic raw) {
    final s = raw?.toString();
    if (s == null || s.isEmpty) return s;
    const map = <String, String>{
      'ORDER_PLACED': Constant.orderPlaced,
      'ORDER_ACCEPTED': Constant.orderAccepted,
      'ORDER_REJECTED': Constant.orderRejected,
      'ORDER_CANCELLED': Constant.orderCancelled,
      'DRIVER_PENDING': Constant.driverPending,
      'DRIVER_ACCEPTED': Constant.driverAccepted,
      'DRIVER_REJECTED': Constant.driverRejected,
      'ORDER_SHIPPED': Constant.orderShipped,
      'IN_TRANSIT': Constant.orderInTransit,
      'ORDER_COMPLETED': Constant.orderCompleted,
      'NO_RIDER': Constant.noRiderAvailable,
    };
    return map[s] ?? s;
  }

  OrderModel.fromJson(Map<String, dynamic> json) {
    address = json['address'] is Map ? ShippingAddress.fromJson(Map<String, dynamic>.from(json['address'])) : null;
    status = _normalizeStatus(json['statusLabel'] ?? json['status']);
    couponId = json['couponId']?.toString();
    vendorID = (json['vendorID'] ?? json['vendorId'])?.toString();
    driverID = (json['driverID'] ?? json['driverId'])?.toString();
    discount = json['discount'] is num ? json['discount'] : num.tryParse(json['discount']?.toString() ?? '');
    authorID = (json['authorID'] ?? json['customerId'])?.toString();
    estimatedTimeToPrepare = json['estimatedTimeToPrepare']?.toString();
    createdAt = Timestamp.parse(json['createdAt']);
    triggerDelivery = Timestamp.parse(json['triggerDelevery'] ?? json['triggerDelivery'] ?? json['dispatchStartedAt']) ?? Timestamp.now();
    paymentMethod = (json['payment_method'] ?? json['paymentMethod'])?.toString();
    final rawProducts = json['products'] ?? json['items'];
    if (rawProducts is List) {
      products = <CartProductModel>[];
      for (final v in rawProducts) {
        if (v is Map) {
          products!.add(CartProductModel.fromJson(Map<String, dynamic>.from(v)));
        }
      }
    }
    adminCommissionType = json['adminCommissionType']?.toString();
    vendor = json['vendor'] is Map ? VendorModel.fromJson(Map<String, dynamic>.from(json['vendor'])) : null;
    id = json['id']?.toString();
    adminCommission = json['adminCommission']?.toString();
    couponCode = json['couponCode']?.toString();
    specialDiscount = json['specialDiscount'] is Map ? Map<String, dynamic>.from(json['specialDiscount']) : null;
    final rawDelivery = json['deliveryCharge']?.toString() ?? '';
    deliveryCharge = rawDelivery.isEmpty ? '0.0' : rawDelivery;
    scheduleTime = Timestamp.parse(json['scheduleTime']);
    final rawTip = (json['tip_amount'] ?? json['tipAmount'])?.toString() ?? '';
    tipAmount = rawTip.isEmpty ? '0.0' : rawTip;
    notes = json['notes']?.toString();
    final rawAuthor = json['author'] ?? json['customer'];
    author = rawAuthor is Map ? UserModel.fromJson(Map<String, dynamic>.from(rawAuthor)) : null;
    driver = json['driver'] is Map ? UserModel.fromJson(Map<String, dynamic>.from(json['driver'])) : null;
    takeAway = json['takeAway'];
    rejectedByDrivers = json['rejectedByDrivers'] is List ? json['rejectedByDrivers'] : [];
    cashback = json['cashback'] is Map ? CashbackModel.fromJson(Map<String, dynamic>.from(json['cashback'])) : null;
    driverCashback = json['driverCashback'] is Map ? DriverCashbackModel.fromJson(Map<String, dynamic>.from(json['driverCashback'])) : null;
    isFreeDelivery = json['isFreeDelivery'] ?? false;
    final rawTaxSetting = json['taxSetting'] ?? json['taxLines'];
    if (rawTaxSetting is List) {
      taxSetting = <TaxModel>[];
      for (final v in rawTaxSetting) {
        if (v is Map) {
          taxSetting!.add(TaxModel.fromJson(Map<String, dynamic>.from(v)));
        }
      }
    }
    if (json['platformTax'] is List) {
      platformTax = <TaxModel>[];
      for (final v in json['platformTax']) {
        if (v is Map) {
          platformTax!.add(TaxModel.fromJson(Map<String, dynamic>.from(v)));
        }
      }
    }
    if (json['packagingTax'] is List) {
      packagingTax = <TaxModel>[];
      for (final v in json['packagingTax']) {
        if (v is Map) {
          packagingTax!.add(TaxModel.fromJson(Map<String, dynamic>.from(v)));
        }
      }
    }

    if (json['driverDeliveryTax'] is List) {
      driverDeliveryTax = <TaxModel>[];
      for (final v in json['driverDeliveryTax']) {
        if (v is Map) {
          driverDeliveryTax!.add(TaxModel.fromJson(Map<String, dynamic>.from(v)));
        }
      }
    }
    taxScope = json['taxScope']?.toString();
    platformFee = json['platformFee']?.toString();
    isPosOrder = json['isPosOrder'] ?? false;
    deliveryPartner = json['deliveryPartner']?.toString();
    stageLabel = json['stageLabel']?.toString();
    final rawShiprocket = json['shiprocket'] ?? json['partnerData'];
    shiprocket = rawShiprocket is Map
        ? ShiprocketInfo.fromJson(Map<String, dynamic>.from(rawShiprocket))
        : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (address != null) {
      data['address'] = address!.toJson();
    }
    data['status'] = status;
    data['couponId'] = couponId;
    data['vendorID'] = vendorID;
    data['driverID'] = driverID;
    data['discount'] = discount;
    data['authorID'] = authorID;
    data['estimatedTimeToPrepare'] = estimatedTimeToPrepare;
    data['createdAt'] = createdAt;
    data['triggerDelivery'] = triggerDelivery;
    data['payment_method'] = paymentMethod;
    if (products != null) {
      data['products'] = products!.map((v) => v.toJson()).toList();
    }
    data['adminCommissionType'] = adminCommissionType;
    if (vendor != null) {
      data['vendor'] = vendor!.toJson();
    }
    data['id'] = id;
    data['adminCommission'] = adminCommission;
    data['couponCode'] = couponCode;
    data['specialDiscount'] = specialDiscount;
    data['deliveryCharge'] = deliveryCharge;
    data['scheduleTime'] = scheduleTime;
    data['tip_amount'] = tipAmount;
    data['notes'] = notes;
    if (author != null) {
      data['author'] = author!.toJson();
    }
    if (driver != null) {
      data['driver'] = driver!.toJson();
    }
    data['takeAway'] = takeAway;
    data['rejectedByDrivers'] = rejectedByDrivers;
    data['cashback'] = cashback?.toJson();
    data['driverCashback'] = driverCashback?.toJson();
    data['isFreeDelivery'] = isFreeDelivery ?? false;
    if (taxSetting != null) {
      data['taxSetting'] = taxSetting!.map((v) => v.toJson()).toList();
    }
    if (platformTax != null) {
      data['platformTax'] = platformTax!.map((v) => v.toJson()).toList();
    }
    if (packagingTax != null) {
      data['packagingTax'] = packagingTax!.map((v) => v.toJson()).toList();
    }
    if (driverDeliveryTax != null) {
      data['driverDeliveryTax'] = driverDeliveryTax!.map((v) => v.toJson()).toList();
    }
    data['taxScope'] = taxScope;
    data['platformFee'] = platformFee;
    data['isPosOrder'] = isPosOrder ?? false;
    data['deliveryPartner'] = deliveryPartner;
    if (shiprocket != null) {
      data['shiprocket'] = shiprocket!.toJson();
    }
    return data;
  }
}

class ShiprocketInfo {
  String? status;
  String? mode;
  dynamic shipmentId;
  dynamic srOrderId;
  String? awb;
  String? trackingUrl;
  String? pickupOtp;
  String? dropOtp;
  String? currentStatus;
  String? courierHint;
  ShiprocketRider? rider;

  ShiprocketInfo({
    this.status,
    this.mode,
    this.shipmentId,
    this.srOrderId,
    this.awb,
    this.trackingUrl,
    this.pickupOtp,
    this.dropOtp,
    this.currentStatus,
    this.courierHint,
    this.rider,
  });

  factory ShiprocketInfo.fromJson(Map<String, dynamic> json) {
    return ShiprocketInfo(
      status: json['status']?.toString(),
      mode: json['mode']?.toString(),
      shipmentId: json['shipmentId'],
      srOrderId: json['srOrderId'],
      awb: json['awb']?.toString(),
      trackingUrl: json['trackingUrl']?.toString() ?? json['tracking_url']?.toString(),
      pickupOtp: json['pickupOtp']?.toString() ?? json['pickup_otp']?.toString(),
      dropOtp: json['dropOtp']?.toString() ?? json['drop_otp']?.toString(),
      currentStatus: json['currentStatus']?.toString() ?? json['current_status']?.toString(),
      courierHint: json['courierHint']?.toString() ?? json['courierName']?.toString(),
      rider: json['rider'] != null
          ? ShiprocketRider.fromJson(Map<String, dynamic>.from(json['rider'] as Map))
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'status': status,
      'mode': mode,
      'shipmentId': shipmentId,
      'srOrderId': srOrderId,
      'awb': awb,
      'trackingUrl': trackingUrl,
      'pickupOtp': pickupOtp,
      'dropOtp': dropOtp,
      'currentStatus': currentStatus,
      'courierHint': courierHint,
      if (rider != null) 'rider': rider!.toJson(),
    };
  }
}

class ShiprocketRider {
  String? name;
  String? phone;
  double? lat;
  double? lng;
  String? vehicleNumber;

  ShiprocketRider({this.name, this.phone, this.lat, this.lng, this.vehicleNumber});

  factory ShiprocketRider.fromJson(Map<String, dynamic> json) {
    return ShiprocketRider(
      name: json['name']?.toString(),
      phone: json['phone']?.toString(),
      lat: json['lat'] != null ? double.tryParse(json['lat'].toString()) : null,
      lng: json['lng'] != null ? double.tryParse(json['lng'].toString()) : null,
      vehicleNumber: json['vehicleNumber']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'phone': phone,
      'lat': lat,
      'lng': lng,
      'vehicleNumber': vehicleNumber,
    };
  }
}
