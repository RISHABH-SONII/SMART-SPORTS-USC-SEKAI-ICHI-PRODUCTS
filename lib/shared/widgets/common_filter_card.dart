import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:smart_sports/shared/widgets/form/time_picker_helper.dart';

/// Shared horizontal filter card matching the Club List screen design:
/// Top row: Filter | Date Range | Time | Days | Status | Reset (with scroll arrows)
/// Bottom row: full-width white search input.
class CommonFilterCard extends StatefulWidget {
  final List<String> filterOptions;
  final List<String> daysOptions;
  final List<String> statusOptions;
  final ValueChanged<String>? onFilterTypeChanged;
  final ValueChanged<String> onFilterValueChanged;
  final ValueChanged<DateTimeRange?> onDateRangeChanged;
  final Function(TimeOfDay? startTime, TimeOfDay? endTime) onTimeRangeChanged;
  final ValueChanged<String> onDaysChanged;
  final ValueChanged<String> onStatusChanged;
  final VoidCallback? onReset;

  const CommonFilterCard({
    super.key,
    this.filterOptions = const ['Sports', 'Club', 'Coach', 'Rating', 'Location'],
    this.daysOptions = const [
      'select',
      'all days',
      'weekdays',
      'weekends',
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
      'saturday',
      'sunday',
    ],
    this.statusOptions = const [
      'select',
      'confirmed',
      'waiting',
      'waiting_list_confirmed',
      'cancelled',
    ],
    this.onFilterTypeChanged,
    required this.onFilterValueChanged,
    required this.onDateRangeChanged,
    required this.onTimeRangeChanged,
    required this.onDaysChanged,
    required this.onStatusChanged,
    this.onReset,
  });

  @override
  State<CommonFilterCard> createState() => _CommonFilterCardState();
}

class _CommonFilterCardState extends State<CommonFilterCard> {
  final ScrollController _filterScrollController = ScrollController();
  final TextEditingController _filterInputController = TextEditingController();

  bool _canScrollLeft = false;
  bool _canScrollRight = true;

  late String _filterType;
  DateTime? _fromDate;
  DateTime? _toDate;
  TimeOfDay? _fromTime;
  TimeOfDay? _toTime;
  String _selectedDays = 'select';
  String _selectedStatus = 'select';

  @override
  void initState() {
    super.initState();
    _filterType = widget.filterOptions.isNotEmpty
        ? widget.filterOptions.first
        : 'Sports';
    WidgetsBinding.instance.addPostFrameCallback((_) => _onFilterScroll());
  }

  @override
  void didUpdateWidget(covariant CommonFilterCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.statusOptions.contains(_selectedStatus)) {
      _selectedStatus = 'select';
    }
  }

  @override
  void dispose() {
    _filterScrollController.dispose();
    _filterInputController.dispose();
    super.dispose();
  }

  void _onFilterScroll() {
    if (!_filterScrollController.hasClients) return;
    final pos = _filterScrollController.position;
    final canLeft = pos.pixels > 2;
    final canRight = pos.pixels < pos.maxScrollExtent - 2;
    if (canLeft != _canScrollLeft || canRight != _canScrollRight) {
      if (mounted) {
        setState(() {
          _canScrollLeft = canLeft;
          _canScrollRight = canRight;
        });
      }
    }
  }

  void _scrollFilter(bool forward) {
    if (!_filterScrollController.hasClients) return;
    final current = _filterScrollController.offset;
    final max = _filterScrollController.position.maxScrollExtent;
    final target = forward ? (current + 140).clamp(0.0, max) : (current - 140).clamp(0.0, max);
    _filterScrollController.animateTo(
      target,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  bool get _hasActiveFilters =>
      _fromDate != null ||
      _toDate != null ||
      _fromTime != null ||
      _toTime != null ||
      _selectedDays != 'select' ||
      _selectedStatus != 'select' ||
      _filterInputController.text.trim().isNotEmpty;

  void _clearAllFilters() {
    setState(() {
      _filterType = widget.filterOptions.isNotEmpty
          ? widget.filterOptions.first
          : 'Sport';
      _filterInputController.clear();
      _fromDate = null;
      _toDate = null;
      _fromTime = null;
      _toTime = null;
      _selectedDays = 'select';
      _selectedStatus = 'select';
    });
    widget.onFilterValueChanged('');
    widget.onDateRangeChanged(null);
    widget.onTimeRangeChanged(null, null);
    widget.onDaysChanged('Select');
    widget.onStatusChanged('Select');
    widget.onReset?.call();
  }

  Future<void> _pickDate(bool isFrom) async {
    final initial = isFrom
        ? (_fromDate ?? DateTime.now())
        : (_toDate ?? _fromDate ?? DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked == null) return;
    setState(() {
      if (isFrom) {
        _fromDate = picked;
        if (_toDate != null && _toDate!.isBefore(picked)) {
          _toDate = picked;
        }
      } else {
        _toDate = picked;
        if (_fromDate != null && _fromDate!.isAfter(picked)) {
          _fromDate = picked;
        }
      }
    });
    if (_fromDate != null || _toDate != null) {
      widget.onDateRangeChanged(
        DateTimeRange(
          start: _fromDate ?? _toDate!,
          end: _toDate ?? _fromDate!,
        ),
      );
    }
  }

  Future<void> _pickTime(bool isFrom) async {
    final initial = isFrom
        ? (_fromTime ?? const TimeOfDay(hour: 9, minute: 0))
        : (_toTime ?? _fromTime ?? const TimeOfDay(hour: 17, minute: 0));
    final picked = await showAppTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked == null) return;
    setState(() {
      if (isFrom) {
        _fromTime = picked;
      } else {
        _toTime = picked;
      }
    });
    widget.onTimeRangeChanged(_fromTime, _toTime);
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s.replaceAll('_', ' ').split(' ').map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1);
    }).join(' ');
  }

  String _getFilterInputHint() {
    switch (_filterType) {
      case 'Club':
      case 'Club Name':
        return 'Enter Club Name';
      case 'Sport':
      case 'Sports':
        return 'Enter Sport Name';
      case 'Booking ID':
        return 'Enter Booking ID';
      case 'Coach':
        return 'Enter Coach Name';
      case 'Rating':
        return 'Enter Rating (1-5)';
      case 'Location':
        return 'Enter Location City';
      default:
        return 'Enter $_filterType';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF22284F), Color(0xFF2C3F52)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.18),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(10, 5, 10, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_canScrollLeft)
                Padding(
                  padding: const EdgeInsets.only(right: 1),
                  child: _buildScrollArrowButton(
                    isRight: false,
                    onTap: () => _scrollFilter(false),
                  ),
                ),
              Expanded(
                child: NotificationListener<ScrollNotification>(
                  onNotification: (_) {
                    _onFilterScroll();
                    return false;
                  },
                  child: SingleChildScrollView(
                    controller: _filterScrollController,
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          _buildFilterHeaderColumn(
                            title: 'Filter',
                            child: _buildThemedDropdown(
                              value: widget.filterOptions.contains(_filterType)
                                  ? _filterType
                                  : widget.filterOptions.first,
                              items: widget.filterOptions,
                              onChanged: (val) {
                                setState(() {
                                  _filterType = val;
                                  _filterInputController.clear();
                                });
                                widget.onFilterTypeChanged?.call(val);
                                widget.onFilterValueChanged('');
                              },
                            ),
                          ),
                          _buildColumnDivider(),
                          _buildFilterHeaderColumn(
                            title: 'Date Range',
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildDateTriggerBox(
                                  date: _fromDate,
                                  placeholder: 'Start Date',
                                  onTap: () => _pickDate(true),
                                ),
                                const SizedBox(width: 5),
                                _buildDateTriggerBox(
                                  date: _toDate,
                                  placeholder: 'End Date',
                                  onTap: () => _pickDate(false),
                                ),
                              ],
                            ),
                          ),
                          _buildColumnDivider(),
                          _buildFilterHeaderColumn(
                            title: 'Time',
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildTimeTriggerBox(
                                  time: _fromTime,
                                  placeholder: 'HH:MM',
                                  onTap: () => _pickTime(true),
                                ),
                                const SizedBox(width: 5),
                                _buildTimeTriggerBox(
                                  time: _toTime,
                                  placeholder: 'HH:MM',
                                  onTap: () => _pickTime(false),
                                ),
                              ],
                            ),
                          ),
                          _buildColumnDivider(),
                          _buildFilterHeaderColumn(
                            title: 'Days',
                            child: _buildThemedDropdown(
                              value: _selectedDays,
                              items: widget.daysOptions,
                              labelBuilder: _capitalize,
                              onChanged: (val) {
                                setState(() => _selectedDays = val);
                                widget.onDaysChanged(val == 'select' ? '' : val);
                              },
                            ),
                          ),
                          _buildColumnDivider(),
                          _buildFilterHeaderColumn(
                            title: 'Status',
                            child: _buildThemedDropdown(
                              value: widget.statusOptions.contains(_selectedStatus)
                                  ? _selectedStatus
                                  : 'select',
                              items: widget.statusOptions,
                              labelBuilder: _capitalize,
                              onChanged: (val) {
                                setState(() => _selectedStatus = val);
                                widget.onStatusChanged(
                                  val == 'select' ? '' : val,
                                );
                              },
                            ),
                          ),
                          if (_hasActiveFilters) ...[
                            _buildColumnDivider(),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                const Visibility(
                                  visible: false,
                                  maintainSize: true,
                                  maintainAnimation: true,
                                  maintainState: true,
                                  child: Text(
                                    'Filter',
                                    style: TextStyle(
                                      fontFamily: 'Montserrat',
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Tooltip(
                                  message: 'Clear Filters',
                                  child: InkWell(
                                    onTap: _clearAllFilters,
                                    borderRadius: BorderRadius.circular(6),
                                    child: Container(
                                      height: 28,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(
                                          alpha: 0.2,
                                        ),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: Colors.white.withValues(
                                            alpha: 0.4,
                                          ),
                                          width: 0.8,
                                        ),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.refresh_rounded,
                                            size: 15,
                                            color: Colors.white,
                                          ),
                                          SizedBox(width: 4),
                                          Text(
                                            'Reset',
                                            style: TextStyle(
                                              fontFamily: 'Montserrat',
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (_canScrollRight)
                Padding(
                  padding: const EdgeInsets.only(left: 1),
                  child: _buildScrollArrowButton(
                    isRight: true,
                    onTap: () => _scrollFilter(true),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            height: 30,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFCBD5E1), width: 0.8),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                const Icon(
                  Icons.search_rounded,
                  size: 16,
                  color: Color(0xFF64748B),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Theme(
                    data: Theme.of(context).copyWith(
                      inputDecorationTheme: const InputDecorationTheme(
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                      ),
                    ),
                    child: TextField(
                      controller: _filterInputController,
                      onChanged: (v) {
                        setState(() {});
                        widget.onFilterValueChanged(v);
                      },
                      textCapitalization: TextCapitalization.words,
                      style: const TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF1E293B),
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        hintText: _getFilterInputHint(),
                        hintStyle: const TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 11,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ),
                  ),
                ),
                if (_filterInputController.text.isNotEmpty)
                  GestureDetector(
                    onTap: () {
                      setState(() => _filterInputController.clear());
                      widget.onFilterValueChanged('');
                    },
                    child: const Padding(
                      padding: EdgeInsets.only(left: 6),
                      child: Icon(
                        Icons.close_rounded,
                        size: 15,
                        color: Color(0xFF64748B),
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

  Widget _buildFilterHeaderColumn({
    required String title,
    required Widget child,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 4),
        child,
      ],
    );
  }

  Widget _buildColumnDivider() {
    return Container(
      width: 1,
      height: 38,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      color: Colors.white.withValues(alpha: 0.2),
    );
  }

  Widget _buildScrollArrowButton({
    required bool isRight,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: 14,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(
            width: 14,
            child: Visibility(
              visible: false,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: Text(
                'Filter',
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(6),
            child: Container(
              width: 14,
              height: 28,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              alignment: Alignment.center,
              child: Icon(
                isRight
                    ? Icons.chevron_right_rounded
                    : Icons.chevron_left_rounded,
                size: 14,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThemedDropdown({
    required String value,
    required List<String> items,
    required ValueChanged<String> onChanged,
    String Function(String item)? labelBuilder,
  }) {
    final displayLabel = labelBuilder != null ? labelBuilder(value) : value;

    return PopupMenuButton<String>(
      tooltip: '',
      offset: const Offset(0, 32),
      elevation: 6,
      shadowColor: Colors.black.withValues(alpha: 0.25),
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: Color(0xFFCBD5E1), width: 0.8),
      ),
      onSelected: onChanged,
      itemBuilder: (BuildContext context) {
        return items.map((item) {
          final isSelected = item.toLowerCase() == value.toLowerCase();
          final itemLabel = labelBuilder != null ? labelBuilder(item) : item;

          return PopupMenuItem<String>(
            value: item,
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color:
                    isSelected ? const Color(0xFFEAF1F8) : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    itemLabel,
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 11,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected
                          ? const Color(0xFF1B263B)
                          : const Color(0xFF334155),
                    ),
                  ),
                  if (isSelected) ...[
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.check_rounded,
                      size: 14,
                      color: Color(0xFF1B263B),
                    ),
                  ],
                ],
              ),
            ),
          );
        }).toList();
      },
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFFCBD5E1), width: 0.8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              displayLabel,
              style: const TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: Color(0xFF475569),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateTriggerBox({
    required DateTime? date,
    required String placeholder,
    required VoidCallback onTap,
  }) {
    final hasValue = date != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color:
                hasValue ? const Color(0xFF22284F) : const Color(0xFFCBD5E1),
            width: 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              hasValue
                  ? DateFormat('EEE, MMMM d, yyyy').format(date)
                  : placeholder,
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 10,
                color: hasValue
                    ? const Color(0xFF1E293B)
                    : const Color(0xFF888888),
                fontWeight: hasValue ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.calendar_month_outlined,
              size: 14,
              color: hasValue
                  ? const Color(0xFF22284F)
                  : const Color(0xFF475569),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeTriggerBox({
    required TimeOfDay? time,
    required String placeholder,
    required VoidCallback onTap,
  }) {
    final hasValue = time != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color:
                hasValue ? const Color(0xFF22284F) : const Color(0xFFCBD5E1),
            width: 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              hasValue ? _formatTime(time) : placeholder,
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 10,
                color: hasValue
                    ? const Color(0xFF1E293B)
                    : const Color(0xFF888888),
                fontWeight: hasValue ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.access_time_rounded,
              size: 14,
              color: hasValue
                  ? const Color(0xFF22284F)
                  : const Color(0xFF475569),
            ),
          ],
        ),
      ),
    );
  }
}

