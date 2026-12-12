import 'package:restaurant/utils/timestamp.dart';
import 'package:restaurant/models/subscription_plan_model.dart';

class SubscriptionHistoryModel {
  String? id;
  String? userId;
  Timestamp? expiryDate;
  Timestamp? createdAt;
  SubscriptionPlanModel? subscriptionPlan;
  String? paymentType;

  SubscriptionHistoryModel({
    this.id,
    this.userId,
    this.expiryDate,
    this.createdAt,
    this.subscriptionPlan,
    this.paymentType,
  });

  factory SubscriptionHistoryModel.fromJson(Map<String, dynamic> json) {
    final rawPlan = json['subscription_plan'] ?? json['planSnapshot'];
    return SubscriptionHistoryModel(
      id: json['id']?.toString(),
      userId: (json['user_id'] ?? json['userId'])?.toString(),
      expiryDate: Timestamp.parse(json['expiry_date'] ?? json['expiresAt']),
      createdAt: Timestamp.parse(json['createdAt']),
      subscriptionPlan: rawPlan is Map ? SubscriptionPlanModel.fromJson(Map<String, dynamic>.from(rawPlan)) : null,
      paymentType: (json['payment_type'] ?? json['paymentType'])?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'expiry_date': expiryDate,
      'createdAt': createdAt,
      'subscription_plan': subscriptionPlan?.toJson(),
      'payment_type': paymentType.toString(),
    };
  }
}
