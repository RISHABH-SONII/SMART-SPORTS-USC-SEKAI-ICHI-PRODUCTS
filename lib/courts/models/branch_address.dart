import 'package:json_annotation/json_annotation.dart';

part 'branch_address.g.dart';

@JsonSerializable()
class BranchAddress {
  // Fixed JSON key mapping
  @JsonKey(name: 'zip_code')
  final String? zipCode;
  final String? city;
  final String? state;
  final String? country;

  @JsonKey(name: 'address_line_1')
  final String? addressLine1;

  @JsonKey(name: 'address_line_2')
  final String? addressLine2;

  @JsonKey(name: 'address_line_3')
  final String? addressLine3;

  BranchAddress({
    this.zipCode,
    this.city,
    this.state,
    this.country,
    this.addressLine1,
    this.addressLine2,
    this.addressLine3,
  });

  factory BranchAddress.fromJson(Map<String, dynamic> json) =>
      _$BranchAddressFromJson(json);

  Map<String, dynamic> toJson() => _$BranchAddressToJson(this);

  // Optional helper getters

  String get fullAddress {
    return [
      addressLine1,
      addressLine2,
      addressLine3,
      city,
      state,
      zipCode,
      country,
    ]
        .whereType<String>()
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .join(', ');
  }

  String get shortAddress {
    return [
      city,
      state,
      country,
    ]
        .whereType<String>()
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .join(', ');
  }

  bool get hasAddress => fullAddress.isNotEmpty;
}
