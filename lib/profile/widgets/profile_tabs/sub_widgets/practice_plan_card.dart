import 'package:flutter/material.dart';
import 'package:smart_sports/core/images/images.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/core/utils/practice_plan_validation.dart';
import 'package:smart_sports/shared/widgets/form/time_picker_helper.dart';
import 'package:smart_sports/shared/widgets/snack_bar_utils.dart';

class PracticePlanCard extends StatefulWidget {
  final Color roleColor;
  final Map<String, dynamic> plan;
  final ValueChanged<Map<String, dynamic>> onUpdate;
  final VoidCallback onRemove;
  final int planIndex;
  final List<String> availableDays;
  final List<String> excludedDays;
  final List<Map<String, dynamic>> allPlans;

  const PracticePlanCard({
    super.key,
    required this.roleColor,
    required this.plan,
    required this.onUpdate,
    required this.onRemove,
    this.planIndex = 0,
    this.availableDays = const [],
    this.excludedDays = const [],
    this.allPlans = const [],
  });

  @override
  State<PracticePlanCard> createState() => _PracticePlanCardState();
}

class _PracticePlanCardState extends State<PracticePlanCard> {
  late Map<String, dynamic> _plan;

  List<String> get _displayDays {
    if (widget.availableDays.isNotEmpty) return widget.availableDays;
    final current = _plan['practiceDays'] as String?;
    if (current != null && current.isNotEmpty) {
      return [current];
    }
    return [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
  }

  @override
  void initState() {
    super.initState();
    _plan = Map<String, dynamic>.from(widget.plan);
  }

  @override
  void didUpdateWidget(PracticePlanCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.plan != widget.plan) {
      _plan = Map<String, dynamic>.from(widget.plan);
    }
  }

  void _updatePlan() {
    widget.onUpdate(_plan);
  }

  Future<void> _selectTime(BuildContext context, bool isStartTime) async {
    final preError = PracticePlanValidation.validateBeforePickingTime(
      day: _plan['practiceDays'] as String?,
      startTime: _plan['startTime'],
      endTime: _plan['endTime'],
      isStartTime: isStartTime,
    );
    if (preError != null) {
      SnackBarUtils.showWarning(context, message: preError);
      return;
    }

    final initialTime = isStartTime
        ? (_plan['startTime'] as TimeOfDay? ??
              const TimeOfDay(hour: 9, minute: 0))
        : (_plan['endTime'] as TimeOfDay? ??
              const TimeOfDay(hour: 10, minute: 0));

    final picked = await showAppTimePicker(
      context: context,
      initialTime: initialTime,
    );

    if (picked != null && mounted) {
      final candidateStart = isStartTime ? picked : _plan['startTime'];
      final candidateEnd = isStartTime ? _plan['endTime'] : picked;
      final error = PracticePlanValidation.validateCandidate(
        allPlans: widget.allPlans,
        planIndex: widget.planIndex,
        day: _plan['practiceDays'] as String?,
        startTime: candidateStart,
        endTime: candidateEnd,
      );
      if (error != null) {
        SnackBarUtils.showWarning(context, message: error);
        return;
      }
      setState(() {
        if (isStartTime) {
          _plan['startTime'] = picked;
        } else {
          _plan['endTime'] = picked;
        }
        _updatePlan();
      });
    }
  }

  String _formatTimeOfDay(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  void _showDaysSelectionSheet() {
    final selectedDay =
        _plan['practiceDays'] as String? ??
        (_displayDays.isNotEmpty ? _displayDays.first : 'Monday');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.6,
          ),
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Select Practice Day',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF22284F),
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: Builder(
                  builder: (context) {
                    final selectableDays = _displayDays;
                    return ListView.builder(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 16,
                      ),
                      itemCount: selectableDays.length,
                      itemBuilder: (context, index) {
                        final day = selectableDays[index];
                    final isSelected = selectedDay == day;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppTheme.roleChipActiveStart.withValues(
                                alpha: 0.08,
                              )
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? AppTheme.roleChipActiveStart
                              : Colors.grey.shade200,
                          width: 1,
                        ),
                      ),
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        title: Text(
                          day,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 14,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: isSelected
                                ? AppTheme.roleChipActiveStart
                                : Colors.black87,
                          ),
                        ),
                        trailing: isSelected
                            ? const Icon(
                                Icons.check_circle,
                                color: AppTheme.roleChipActiveStart,
                              )
                            : const Icon(
                                Icons.circle_outlined,
                                color: Colors.grey,
                              ),
                        onTap: () {
                          final error = PracticePlanValidation.validateCandidate(
                            allPlans: widget.allPlans,
                            planIndex: widget.planIndex,
                            day: day,
                            startTime: _plan['startTime'],
                            endTime: _plan['endTime'],
                          );
                          if (error != null) {
                            Navigator.pop(context);
                            SnackBarUtils.showWarning(context, message: error);
                            return;
                          }
                          setState(() {
                            _plan['practiceDays'] = day;
                            _updatePlan();
                          });
                          Navigator.pop(context);
                        },
                      ),
                    );
                  },
                );
                  },
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFloatingBadgeLabel(String text) {
    return Positioned(
      left: 10,
      top: 0,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              AppTheme.roleChipInactiveStart,
              AppTheme.roleChipInactiveMiddle,
              AppTheme.roleChipInactiveEnd,
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: Colors.white, width: 0.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Color(0xFF22284F),
          ),
        ),
      ),
    );
  }

  Widget _buildPracticeDaysSection() {
    final selectedDay = _plan['practiceDays'] as String?;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        GestureDetector(
          onTap: _showDaysSelectionSheet,
          child: Container(
            margin: const EdgeInsets.only(top: 16),
            width: double.infinity,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFCBD5E1)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  selectedDay ?? 'Select a day',
                  style: TextStyle(
                    color: selectedDay != null
                        ? Colors.black87
                        : Colors.grey[400],
                    fontSize: 13,
                    fontWeight: selectedDay != null
                        ? FontWeight.w500
                        : FontWeight.w400,
                  ),
                ),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: Colors.black54,
                ),
              ],
            ),
          ),
        ),
        _buildFloatingBadgeLabel('Practice Days'),
      ],
    );
  }

  Widget _buildPracticeTimeSection(TimeOfDay? startTime, TimeOfDay? endTime) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 16),
          width: double.infinity,
          height: 48,
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => _selectTime(context, true),
                  child: Container(
                    height: 24,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      startTime != null
                          ? _formatTimeOfDay(startTime).replaceAll(':', ' : ')
                          : '00 : 00',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: startTime != null
                            ? Colors.black
                            : Colors.grey[500],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 18,
                height: 18,
                decoration: const BoxDecoration(
                  color: Color(0xFF0284C7),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.arrow_forward,
                  color: Colors.white,
                  size: 10,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: GestureDetector(
                  onTap: () => _selectTime(context, false),
                  child: Container(
                    height: 24,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      endTime != null
                          ? _formatTimeOfDay(endTime).replaceAll(':', ' : ')
                          : '00 : 00',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: endTime != null
                            ? Colors.black
                            : Colors.grey[500],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        _buildFloatingBadgeLabel('Practice Time'),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final startTime = _plan['startTime'] as TimeOfDay?;
    final endTime = _plan['endTime'] as TimeOfDay?;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Plan ${widget.planIndex + 1}',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Color(0xFF22284F),
              ),
            ),
            if (widget.planIndex > 0)
              GestureDetector(
                onTap: widget.onRemove,
                child: Image.asset(Images.deleteIcon, height: 20, width: 20),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _buildPracticeDaysSection()),
            const SizedBox(width: 12),
            Expanded(child: _buildPracticeTimeSection(startTime, endTime)),
          ],
        ),
      ],
    );
  }
}
