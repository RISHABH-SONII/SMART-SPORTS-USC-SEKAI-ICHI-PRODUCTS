import 'package:json_annotation/json_annotation.dart';

part 'transaction_model.g.dart';

@JsonSerializable()
class TransactionModel {
  final int? id;

  @JsonKey(name: 'transaction_id')
  final int? transactionId;

  @JsonKey(name: 'subscription_id')
  final int? subscriptionId;

  @JsonKey(name: 'subscription_amount')
  final String? subscriptionAmount;

  @JsonKey(name: 'item_qty')
  final int? itemQty;

  final int? quantity;

  @JsonKey(name: 'net_total_amount')
  final String? netTotalAmount;

  final String? amount;

  @JsonKey(name: 'subscription_status')
  final String? subscriptionStatus;

  @JsonKey(name: 'item_subscription_status')
  final String? itemSubscriptionStatus;

  @JsonKey(name: 'subscription_start_date')
  final String? subscriptionStartDate;

  @JsonKey(name: 'subscription_end_date')
  final String? subscriptionEndDate;

  @JsonKey(name: 'payment_method')
  final String? paymentMethod;

  @JsonKey(name: 'payment_type')
  final String? paymentType;

  @JsonKey(name: 'payment_status')
  final String? paymentStatus;

  @JsonKey(name: 'payment_date')
  final String? paymentDate;

  TransactionModel({
    this.id,
    this.transactionId,
    this.subscriptionId,
    this.subscriptionAmount,
    this.itemQty,
    this.quantity,
    this.netTotalAmount,
    this.amount,
    this.subscriptionStatus,
    this.itemSubscriptionStatus,
    this.subscriptionStartDate,
    this.subscriptionEndDate,
    this.paymentMethod,
    this.paymentType,
    this.paymentStatus,
    this.paymentDate,
  });

  int? get displayQuantity => quantity ?? itemQty;

  String? get displaySubscriptionStatus =>
      (subscriptionStatus != null && subscriptionStatus!.trim().isNotEmpty)
          ? subscriptionStatus
          : itemSubscriptionStatus;

  factory TransactionModel.fromJson(Map<String, dynamic> json) =>
      _$TransactionModelFromJson(json);

  Map<String, dynamic> toJson() => _$TransactionModelToJson(this);
}