import 'package:restaurant/utils/timestamp.dart';
import 'package:restaurant/models/user_model.dart';
import 'package:restaurant/models/vendor_model.dart';

class DineInBookingModel {
  String? discount;
  String? id;
  String? guestPhone;
  String? guestFirstName;
  String? status;
  UserModel? author;
  String? guestEmail;
  String? vendorID;
  String? occasion;
  String? authorID;
  String? specialRequest;
  Timestamp? date;
  String? totalGuest;
  VendorModel? vendor;
  bool? firstVisit;
  Timestamp? createdAt;
  String? guestLastName;
  String? discountType;

  DineInBookingModel(
      {this.discount,
        this.id,
        this.guestPhone,
        this.guestFirstName,
        this.status,
        this.author,
        this.guestEmail,
        this.vendorID,
        this.occasion,
        this.authorID,
        this.specialRequest,
        this.date,
        this.totalGuest,
        this.vendor,
        this.firstVisit,
        this.createdAt,
        this.guestLastName,
        this.discountType});

  DineInBookingModel.fromJson(Map<String, dynamic> json) {
    discount = (json['discount'] ?? "0").toString();
    id = json['id']?.toString();
    guestPhone = json['guestPhone'];
    guestFirstName = json['guestFirstName'];
    status = json['status'];
    final rawAuthor = json['author'] ?? json['customer'];
    author = rawAuthor is Map ? UserModel.fromJson(Map<String, dynamic>.from(rawAuthor)) : null;
    guestEmail = json['guestEmail'];
    vendorID = (json['vendorID'] ?? json['vendorId'])?.toString();
    occasion = json['occasion'];
    authorID = (json['authorID'] ?? json['customerId'])?.toString();
    specialRequest = json['specialRequest'];
    date = Timestamp.parse(json['date']);
    totalGuest = (json['totalGuest'] ?? json['totalGuests'] ?? '').toString();
    vendor = json['vendor'] is Map ? VendorModel.fromJson(Map<String, dynamic>.from(json['vendor'])) : null;
    firstVisit = json['firstVisit'];
    createdAt = Timestamp.parse(json['createdAt']);
    guestLastName = json['guestLastName'];
    discountType = json['discountType'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['discount'] = discount;
    data['id'] = id;
    data['guestPhone'] = guestPhone;
    data['guestFirstName'] = guestFirstName;
    data['status'] = status;
    if (author != null) {
      data['author'] = author!.toJson();
    }
    data['guestEmail'] = guestEmail;
    data['vendorID'] = vendorID;
    data['occasion'] = occasion;
    data['authorID'] = authorID;
    data['specialRequest'] = specialRequest;
    data['date'] = date;
    data['totalGuest'] = totalGuest;
    if (vendor != null) {
      data['vendor'] = vendor!.toJson();
    }
    data['firstVisit'] = firstVisit;
    data['createdAt'] = createdAt;
    data['guestLastName'] = guestLastName;
    data['discountType'] = discountType;
    return data;
  }
}