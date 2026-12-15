// class ClubAddress {
//   final String city;
//   final String state;
//   final String country;
//   final String zipCode;
//
//   ClubAddress({
//     required this.city,
//     required this.state,
//     required this.country,
//     required this.zipCode,
//   });
//
//   factory ClubAddress.fromJson(Map<String, dynamic> json) {
//     return ClubAddress(
//       city: json['city'] ?? '',
//       state: json['state'] ?? '',
//       country: json['country'] ?? '',
//       zipCode: json['zip_code'] ?? '',
//     );
//   }
// }

import 'package:json_annotation/json_annotation.dart';

part 'club_address.g.dart';

String _safeString(dynamic value) {
  if (value == null) return '';
  final text = value.toString().trim();
  if (text.toLowerCase() == 'null') return '';
  return text;
}

@JsonSerializable()
class ClubAddress {
  @JsonKey(fromJson: _safeString)
  final String city;

  @JsonKey(fromJson: _safeString)
  final String state;

  @JsonKey(fromJson: _safeString)
  final String country;

  @JsonKey(name: 'zip_code', fromJson: _safeString)
  final String zipCode;

  ClubAddress({
    required this.city,
    required this.state,
    required this.country,
    required this.zipCode,
  });

  factory ClubAddress.fromJson(Map<String, dynamic> json) =>
      _$ClubAddressFromJson(json);

  Map<String, dynamic> toJson() => _$ClubAddressToJson(this);
}