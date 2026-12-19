import 'package:json_annotation/json_annotation.dart';

part 'global_subscribers_response.g.dart';

@JsonSerializable()
class GlobalSubscribersResponse {
  final bool success;
  final GlobalSubscribersData? data;

  GlobalSubscribersResponse({
    required this.success,
    this.data,
  });

  factory GlobalSubscribersResponse.fromJson(Map<String, dynamic> json) => 
      _$GlobalSubscribersResponseFromJson(json);

  Map<String, dynamic> toJson() => _$GlobalSubscribersResponseToJson(this);
}

@JsonSerializable()
class GlobalSubscribersData {
  @JsonKey(name: 'total_subscribers')
  final int totalSubscribers;
  final List<GlobalSubscriberRole> roles;
  final List<String> labels;

  GlobalSubscribersData({
    required this.totalSubscribers,
    required this.roles,
    required this.labels,
  });

  factory GlobalSubscribersData.fromJson(Map<String, dynamic> json) => 
      _$GlobalSubscribersDataFromJson(json);

  Map<String, dynamic> toJson() => _$GlobalSubscribersDataToJson(this);
}

@JsonSerializable()
class GlobalSubscriberRole {
  final String role;
  final int count;
  final double percentage;

  GlobalSubscriberRole({
    required this.role,
    required this.count,
    required this.percentage,
  });

  factory GlobalSubscriberRole.fromJson(Map<String, dynamic> json) => 
      _$GlobalSubscriberRoleFromJson(json);

  Map<String, dynamic> toJson() => _$GlobalSubscriberRoleToJson(this);
}
