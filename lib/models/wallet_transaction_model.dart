import 'package:restaurant/utils/timestamp.dart';

class WalletTransactionModel {
  String? userId;
  String? paymentMethod;
  double? amount;
  bool? isTopup;
  String? orderId;
  String? subscriptionId;
  String? paymentStatus;
  Timestamp? date;
  String? id;
  String? transactionUser;
  String? note;
  double? balanceAfter;

  WalletTransactionModel({
    this.userId,
    this.paymentMethod,
    this.amount,
    this.isTopup,
    this.orderId,
    this.subscriptionId,
    this.paymentStatus,
    this.date,
    this.id,
    this.transactionUser,
    this.note,
    this.balanceAfter,
  });

  WalletTransactionModel.fromJson(Map<String, dynamic> json) {
    id = json['id']?.toString();
    userId = (json['user_id'] ?? json['userId'])?.toString();
    paymentMethod = (json['payment_method'] ?? json['paymentMethod'])?.toString();
    final rawAmount = double.tryParse("${json['amount'] ?? 0.0}") ?? 0.0;
    amount = rawAmount.abs();
    balanceAfter = double.tryParse("${json['balanceAfter'] ?? ''}");
    if (rawAmount < 0) {
      isTopup = false;
    } else if (json['isTopUp'] is bool) {
      isTopup = json['isTopUp'] as bool;
      // Backend order/refund credits previously omitted isTopUp and stored balanceAfter >= 0.
      if (isTopup == false && rawAmount > 0 && balanceAfter != null) {
        isTopup = true;
      }
    } else {
      isTopup = rawAmount > 0;
    }
    orderId = (json['order_id'] ?? json['orderId'])?.toString();
    subscriptionId = (json['subscription_id'] ?? json['subscriptionId'])?.toString();
    paymentStatus = (json['payment_status'] ?? json['paymentStatus'])?.toString();
    date = Timestamp.parse(json['date'] ?? json['createdAt']);
    transactionUser = json['transactionUser'] ?? 'customer';
    note = json['note'] ?? 'Order Amount credited';
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['user_id'] = userId;
    data['payment_method'] = paymentMethod;
    data['amount'] = amount;
    data['isTopUp'] = isTopup;
    data['order_id'] = orderId;
    data['subscription_id'] = subscriptionId;
    data['payment_status'] = paymentStatus;
    data['date'] = date;
    data['transactionUser'] = transactionUser;
    data['note'] = note;
    return data;
  }
}
