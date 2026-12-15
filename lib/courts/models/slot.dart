import 'package:json_annotation/json_annotation.dart';

part 'slot.g.dart';

@JsonSerializable(explicitToJson: true)
class SlotDetail {
  @JsonKey(name: 'slot_start_date')
  final String slotStartDate;

  @JsonKey(name: 'slot_end_date')
  final String? slotEndDate;

  @JsonKey(defaultValue: [])
  final List<Slot> slots;

  SlotDetail({
    required this.slotStartDate,
    this.slotEndDate,
    required this.slots,
  });

  factory SlotDetail.fromJson(Map<String, dynamic> json) =>
      _$SlotDetailFromJson(json);

  Map<String, dynamic> toJson() => _$SlotDetailToJson(this);
}

@JsonSerializable()
class Slot {
  final int id;

  @JsonKey(name: 'slot_start_time')
  final String slotStartTime;

  @JsonKey(name: 'slot_end_time')
  final String slotEndTime;

  @JsonKey(name: 'schedule_day')
  final String scheduleDay;

  @JsonKey(name: 'is_privilege_slot')
  final int isPrivilegeSlot;

  @JsonKey(name: 'privilege_start_time')
  final String? privilegeStartTime;

  @JsonKey(name: 'privilege_end_time')
  final String? privilegeEndTime;

  Slot({
    required this.id,
    required this.slotStartTime,
    required this.slotEndTime,
    required this.scheduleDay,
    required this.isPrivilegeSlot,
    this.privilegeStartTime,
    this.privilegeEndTime,
  });

  factory Slot.fromJson(Map<String, dynamic> json) => _$SlotFromJson(json);

  Map<String, dynamic> toJson() => _$SlotToJson(this);
}
