import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:smart_sports/shared/widgets/custom_app_bar.dart';

import '../models/court_specific_models/court_schedule_response_model.dart';

class BookedByDetailsPage extends StatelessWidget {
  final String courtLabel;
  final String slotType;
  final DateTime selectedDate;
  final List<({String? time, CourtSlotOccupancy occupancy})> slots;

  const BookedByDetailsPage({
    super.key,
    required this.courtLabel,
    required this.slotType,
    required this.selectedDate,
    required this.slots,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: const CustomAppBar(
        title: 'BOOKED BY DETAILS',
        backgroundColor: Color(0xFFE6F0F5),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
        children: [
          _buildCourtHeader(),
          for (final slot in slots) ...[
            const SizedBox(height: 16),
            if (_isEmptyAvailableSlot(slot.occupancy))
              _AvailableSlotCard(time: slot.time)
            else if (slot.occupancy.bookedBy case final bookedUser?)
              if (slot.occupancy.waitingBy case final waitingUser?)
                _BookedAndWaitingCard(
                  time: slot.time,
                  bookedUser: bookedUser,
                  waitingUser: waitingUser,
                )
              else
                _BookedSlotCard(time: slot.time, bookedUser: bookedUser)
            else
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (slot.time != null) ...[
                        Text(slot.time!, style: theme.textTheme.titleMedium),
                        const SizedBox(height: 12),
                      ],
                      Text('Booked by', style: theme.textTheme.labelLarge),
                      Text(
                        slot.occupancy.bookedBy?.displayName ??
                            'No booking details provided.',
                      ),
                      const SizedBox(height: 12),
                      Text('Waiting by', style: theme.textTheme.labelLarge),
                      Text(
                        slot.occupancy.waitingBy?.displayName ??
                            'No waitlist details provided.',
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  bool _isEmptyAvailableSlot(CourtSlotOccupancy occupancy) =>
      occupancy.status == 0 &&
      occupancy.bookedBy == null &&
      occupancy.waitingBy == null;

  Widget _buildCourtHeader() => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFF7F8FB),
      border: Border.all(color: const Color(0xFFE4E9F2)),
      borderRadius: BorderRadius.circular(14),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0D263A5A),
          blurRadius: 6,
          offset: Offset(0, 2),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFFDEE9F7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.calendar_month_outlined,
                color: Color(0xFF28507F),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    courtLabel,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    slotType,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF617491),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: const Color(0xFFDAE3EF)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 14,
                color: Color(0xFF40516A),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  DateFormat.yMMMMEEEEd().format(selectedDate),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF35455D),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _BookedSlotCard extends StatelessWidget {
  final String? time;
  final CourtSlotPerson bookedUser;

  const _BookedSlotCard({required this.time, required this.bookedUser});

  @override
  Widget build(BuildContext context) {
    final name = bookedUser.displayName;
    final initials = _initialsFor(bookedUser);

    const sectionStyle = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      color: Color(0xFF617491),
    );

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFDAE3EF)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SlotStatusHeader(time: time, status: _SlotHeaderStatus.booked),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('BOOKED BY', style: sectionStyle),
                const SizedBox(height: 12),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 23,
                      backgroundColor: const Color(0xFFE1EAF9),
                      foregroundColor: const Color(0xFF28507F),
                      child: initials.isEmpty
                          ? const Icon(Icons.person_outline)
                          : Text(
                              initials,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name ?? 'Booked User',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                          if (name != null) ...[
                            const SizedBox(height: 4),
                            const Text('Booked User', style: sectionStyle),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.check_circle_outline_rounded,
                      size: 16,
                      color: Color(0xFF15803D),
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Divider(height: 1, color: Color(0xFFDAE3EF)),
                ),
                const Text('WAITING BY', style: sectionStyle),
                const SizedBox(height: 12),
                const Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: Color(0xFFF0F4F8),
                      foregroundColor: Color(0xFF91A4BF),
                      child: Icon(Icons.people_outline, size: 18),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'No Waitlist Details',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF40516A),
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'No waiting user information provided.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF7389A6),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AvailableSlotCard extends StatelessWidget {
  final String? time;

  const _AvailableSlotCard({required this.time});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFBBEBCD)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SlotStatusHeader(time: time, status: _SlotHeaderStatus.available),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 18),
            child: Column(
              children: [
                Icon(
                  Icons.event_available_outlined,
                  size: 24,
                  color: Color(0xFF009B43),
                ),
                SizedBox(height: 10),
                Text(
                  'No Bookings',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF101814),
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'This slot has no booked users.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: Color(0xFF617491)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum _SlotHeaderStatus { available, booked, notAvailable }

class _SlotStatusHeader extends StatelessWidget {
  final String? time;
  final _SlotHeaderStatus status;

  const _SlotStatusHeader({required this.time, required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, icon, background, badgeColor, accent) = switch (status) {
      _SlotHeaderStatus.available => (
        'Available',
        Icons.access_time_outlined,
        const Color(0xFFD9FBE8),
        const Color(0xFFBDF0D2),
        const Color(0xFF087638),
      ),
      _SlotHeaderStatus.booked => (
        'Booked',
        Icons.error_outline_rounded,
        const Color(0xFFFCEBEB),
        const Color(0xFFFFD0D2),
        const Color(0xFFC51F29),
      ),
      _SlotHeaderStatus.notAvailable => (
        'Not Available',
        Icons.error_outline_rounded,
        const Color(0xFFFCE8ED),
        const Color(0xFFFFD3DF),
        const Color(0xFFC51639),
      ),
    };

    return Container(
      color: background,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(
        children: [
          Icon(
            icon,
            size: 16,
            color: status == _SlotHeaderStatus.booked
                ? const Color(0xFFB91C1C)
                : accent,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              time ?? label,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1E293B),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: badgeColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: accent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BookedAndWaitingCard extends StatelessWidget {
  final String? time;
  final CourtSlotPerson bookedUser;
  final CourtSlotPerson waitingUser;

  const _BookedAndWaitingCard({
    required this.time,
    required this.bookedUser,
    required this.waitingUser,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: _SlotStatusHeader(
            time: time,
            status: _SlotHeaderStatus.notAvailable,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: const Color(0xFFE4E9F2)),
            borderRadius: BorderRadius.circular(14),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0D263A5A),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SlotPersonRow(
                label: 'BOOKED BY',
                person: bookedUser,
                fallbackName: 'Booked User',
                avatarBackground: const Color(0xFFE6E3FF),
                avatarForeground: const Color(0xFF502BC5),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Divider(height: 1, color: Color(0xFFE4E9F2)),
              ),
              _SlotPersonRow(
                label: 'WAITING BY',
                person: waitingUser,
                fallbackName: 'Waiting User',
                avatarBackground: const Color(0xFFFFF2CE),
                avatarForeground: const Color(0xFF8C4B11),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SlotPersonRow extends StatelessWidget {
  final String label;
  final CourtSlotPerson person;
  final String fallbackName;
  final Color avatarBackground;
  final Color avatarForeground;

  const _SlotPersonRow({
    required this.label,
    required this.person,
    required this.fallbackName,
    required this.avatarBackground,
    required this.avatarForeground,
  });

  @override
  Widget build(BuildContext context) {
    final initials = _initialsFor(person);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Color(0xFF515B6D),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: avatarBackground,
              foregroundColor: avatarForeground,
              child: initials.isEmpty
                  ? const Icon(Icons.person_outline, size: 18)
                  : Text(
                      initials,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                person.displayName ?? fallbackName,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E293B),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

String _initialsFor(CourtSlotPerson person) {
  final nameParts = [person.firstName, person.lastName]
      .whereType<String>()
      .expand((part) => part.trim().split(RegExp(r'\s+')))
      .where((part) => part.isNotEmpty)
      .toList();
  if (nameParts.isEmpty) return '';
  final first = nameParts.first.characters.first;
  final last = nameParts.length > 1 ? nameParts.last.characters.first : '';
  return '$first$last'.toUpperCase();
}
