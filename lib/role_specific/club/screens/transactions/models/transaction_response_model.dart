import 'package:json_annotation/json_annotation.dart';
import 'transaction_pagination_model.dart';

part 'transaction_response_model.g.dart';

@JsonSerializable()
class TransactionResponseModel {
  final bool success;
  final String message;

  @JsonKey(name: 'data')
  final TransactionDataWrapper data;

  TransactionResponseModel({
    required this.success,
    required this.message,
    required this.data,
  });

  factory TransactionResponseModel.fromJson(
      Map<String, dynamic> json) =>
      _$TransactionResponseModelFromJson(json);

  Map<String, dynamic> toJson() =>
      _$TransactionResponseModelToJson(this);
}

@JsonSerializable()
class TransactionDataWrapper {
  @JsonKey(name: 'data')
  final TransactionPaginationModel pagination;

  TransactionDataWrapper({
    required this.pagination,
  });

  factory TransactionDataWrapper.fromJson(
      Map<String, dynamic> json) =>
      _$TransactionDataWrapperFromJson(json);

  Map<String, dynamic> toJson() =>
      _$TransactionDataWrapperToJson(this);
}