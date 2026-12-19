import 'dart:convert';
import 'dart:io';

import 'lib/bookings/models/schedule_response_model.dart';

void main() async {
  try {
    final file = File('response.json');
    final jsonString = await file.readAsString();
    final jsonMap = jsonDecode(jsonString);

    final model = ScheduleResponseModel.fromJson(jsonMap);
    final schedules = model.schedules ?? const <ScheduleModel>[];

    stdout.writeln('SUCCESS: Parsed ${schedules.length} schedules.');
    stdout.writeln('isMultipleRepeatedSlot: ${model.isMultipleRepeatedSlot}');

    for (final s in schedules) {
      final courts = s.courts ?? const <CourtModel>[];
      stdout.writeln(
        '  Schedule branchId: ${s.branchId}, courts: ${courts.length}',
      );
      for (final c in courts) {
        stdout.writeln(
          '    Court ${c.courtNo}: general=${c.generalSlots?.length ?? 0}, privilege=${c.privilegeSlots?.length ?? 0}',
        );
      }
    }

    // Verify general/privilege parsing
    final general = model.general;
    stdout.writeln('\n--- general.available ---');
    for (final g in general?.available ?? []) {
      stdout.writeln('  group: ${g.startDate} → ${g.endDate}');
      for (final s in g.slots ?? []) {
        stdout.writeln(
          '    courtId=${s.courtId} noSlots=${s.noSlots} perSlotAmt=${s.perSlotAmt} totalAmt=${s.totalAmt}',
        );
      }
    }
    stdout.writeln('general.waiting count: ${general?.waiting?.length ?? 0}');

    final privilege = model.privilege;
    stdout.writeln('\n--- privilege.available ---');
    stdout.writeln('count: ${privilege?.available?.length ?? 0}');

  } catch (e, stack) {
    stdout.writeln('ERROR: $e');
    stdout.writeln(stack);
  }
}
