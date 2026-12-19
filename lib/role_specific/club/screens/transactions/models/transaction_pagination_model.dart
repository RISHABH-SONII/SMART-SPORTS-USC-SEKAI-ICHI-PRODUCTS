import 'package:json_annotation/json_annotation.dart';
import 'transaction_model.dart';

part 'transaction_pagination_model.g.dart';

@JsonSerializable()
class TransactionPaginationModel {
  @JsonKey(name: 'current_page')
  final int currentPage;

  final List<TransactionModel> data;

  @JsonKey(name: 'last_page')
  final int lastPage;

  @JsonKey(name: 'per_page')
  final int perPage;

  final int total;

  TransactionPaginationModel({
    required this.currentPage,
    required this.data,
    required this.lastPage,
    required this.perPage,
    required this.total,
  });

  factory TransactionPaginationModel.fromJson(
      Map<String, dynamic> json) =>
      _$TransactionPaginationModelFromJson(json);

  Map<String, dynamic> toJson() =>
      _$TransactionPaginationModelToJson(this);
}