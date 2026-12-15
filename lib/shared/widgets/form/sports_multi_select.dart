import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smart_sports/auth/repository/auth_repository.dart';

class SportsMultiSelect extends StatefulWidget {
  final List<Sport>? allSports;
  final List<String> initialSelected;
  final bool asBottomSheet;

  const SportsMultiSelect({
    super.key,
    this.allSports,
    required this.initialSelected,
    this.asBottomSheet = true,
  });

  @override
  State<SportsMultiSelect> createState() => _SportsMultiSelectState();
}

class _SportsMultiSelectState extends State<SportsMultiSelect> {
  late List<String> _selected;
  String _search = '';
  bool _expanded = false;
  List<Sport>? _sportsList;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selected = List.from(widget.initialSelected);
    if (widget.allSports != null) {
      _sportsList = widget.allSports;
    } else {
      _loadSportsFromApi();
    }
  }

  Future<void> _loadSportsFromApi() async {
    if (mounted) setState(() => _isLoading = true);
    try {
      final response = await AuthRepository().getSportsList(isActive: 1);
      if (mounted) {
        setState(() {
          _sportsList = response.data;
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<Sport> get _filteredSports {
    final list = _sportsList ?? [];
    if (_search.isEmpty) return list;
    return list
        .where(
          (sport) =>
              sport.sportsName.toLowerCase().contains(_search.toLowerCase()),
        )
        .toList();
  }

  String _getSportEmoji(String sportName) {
    final name = sportName.toLowerCase();
    if (name.contains('football') || name.contains('soccer')) return '⚽';
    if (name.contains('tennis')) return '🎾';
    if (name.contains('basketball')) return '🏀';
    if (name.contains('rugby') || name.contains('football american'))
      return '🏈';
    if (name.contains('baseball')) return '⚾';
    if (name.contains('cricket')) return '🏏';
    if (name.contains('badminton')) return '🏸';
    if (name.contains('volleyball')) return '🏐';
    if (name.contains('ping pong') || name.contains('table tennis'))
      return '🏓';
    if (name.contains('hockey')) return '🏑';
    if (name.contains('golf')) return '⛳';
    if (name.contains('boxing')) return '🥊';
    if (name.contains('swimming')) return '🏊';
    return '🏆'; // Fallback
  }

  @override
  Widget build(BuildContext context) {
    final displayList =
        _search.isEmpty && !_expanded && _filteredSports.length > 6
        ? _filteredSports.take(6).toList()
        : _filteredSports;
    final hiddenCount =
        _search.isEmpty && !_expanded && _filteredSports.length > 6
        ? _filteredSports.length - 6
        : 0;

    if (widget.asBottomSheet) {
      return AnimatedPadding(
        padding: MediaQuery.of(context).viewInsets,
        duration: const Duration(milliseconds: 100),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85,
          ),
          decoration: const BoxDecoration(
            gradient: AppTheme.collapseArrowGradient,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Drag handle
                const SizedBox(height: 12),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 8),
                // Header with selection counter
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      const Text(
                        'Select Sports',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1F2937),
                        ),
                      ),
                      const Spacer(),
                      if (_selected.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF233547),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${_selected.length} selected',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                // Search bar
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  child: TextField(
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87,
                    ),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(
                        Icons.search,
                        size: 20,
                        color: Colors.black54,
                      ),
                      hintText: 'Search sports...',
                      hintStyle: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: Colors.grey.shade300,
                          width: 1.0,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: Colors.grey.shade300,
                          width: 1.0,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: Color(0xFF233547),
                          width: 1.5,
                        ),
                      ),
                      filled: true,
                      fillColor: Colors.grey.shade50,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r"[a-zA-Z\s\-']"),
                      ),
                    ],
                    onChanged: (v) => setState(() => _search = v),
                  ),
                ),
                // Select All / Deselect All
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      InkWell(
                        onTap: () {
                          setState(() {
                            if (_filteredSports.every(
                                  (s) => _selected.contains(s.sportsName),
                                ) &&
                                _filteredSports.isNotEmpty) {
                              _selected.removeWhere(
                                (s) => _filteredSports.any(
                                  (sport) => sport.sportsName == s,
                                ),
                              );
                            } else {
                              for (final sport in _filteredSports) {
                                if (!_selected.contains(sport.sportsName)) {
                                  _selected.add(sport.sportsName);
                                }
                              }
                            }
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color:
                                _filteredSports.every(
                                      (s) => _selected.contains(s.sportsName),
                                    ) &&
                                    _filteredSports.isNotEmpty
                                ? const Color(0xFF233547).withValues(alpha: 0.1)
                                : Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color:
                                  _filteredSports.every(
                                        (s) => _selected.contains(s.sportsName),
                                      ) &&
                                      _filteredSports.isNotEmpty
                                  ? const Color(0xFF233547)
                                  : Colors.grey.shade300,
                              width: 1.0,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _filteredSports.every(
                                          (s) =>
                                              _selected.contains(s.sportsName),
                                        ) &&
                                        _filteredSports.isNotEmpty
                                    ? Icons.check_box
                                    : Icons.check_box_outline_blank,
                                size: 18,
                                color:
                                    _filteredSports.every(
                                          (s) =>
                                              _selected.contains(s.sportsName),
                                        ) &&
                                        _filteredSports.isNotEmpty
                                    ? const Color(0xFF233547)
                                    : Colors.black54,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _filteredSports.every(
                                          (s) =>
                                              _selected.contains(s.sportsName),
                                        ) &&
                                        _filteredSports.isNotEmpty
                                    ? 'Deselect All'
                                    : 'Select All',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color:
                                      _filteredSports.every(
                                            (s) => _selected.contains(
                                              s.sportsName,
                                            ),
                                          ) &&
                                          _filteredSports.isNotEmpty
                                      ? const Color(0xFF233547)
                                      : Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (_selected.isNotEmpty)
                        TextButton.icon(
                          onPressed: () {
                            setState(() {
                              _selected.clear();
                            });
                          },
                          icon: const Icon(Icons.clear, size: 16),
                          label: const Text('Clear All'),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.red,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                // Sports List
                Flexible(
                  child: _isLoading || _sportsList == null
                      ? _buildShimmerList()
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount:
                              displayList.length + (hiddenCount > 0 ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index == displayList.length &&
                                hiddenCount > 0) {
                              return InkWell(
                                onTap: () => setState(() => _expanded = true),
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  child: const Center(
                                    child: Text(
                                      "+ More \u25BC",
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF233547),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }

                            final sport = displayList[index];
                            final isSelected = _selected.contains(
                              sport.sportsName,
                            );

                            return InkWell(
                              onTap: () {
                                setState(() {
                                  if (isSelected) {
                                    _selected.remove(sport.sportsName);
                                  } else {
                                    _selected.add(sport.sportsName);
                                  }
                                });
                              },
                              child: Container(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 4,
                                ),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? const Color(
                                          0xFF233547,
                                        ).withValues(alpha: 0.08)
                                      : Colors.grey.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isSelected
                                        ? const Color(0xFF233547)
                                        : Colors.grey.shade200,
                                    width: isSelected ? 1.5 : 1.0,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    // Sport Image / Emoji
                                    Container(
                                      width: 50,
                                      height: 50,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(8),
                                        color: Colors.white,
                                        border: Border.all(
                                          color: Colors.grey.shade200,
                                        ),
                                      ),
                                      child: Center(
                                        child: Text(
                                          _getSportEmoji(sport.sportsName),
                                          style: const TextStyle(fontSize: 24),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    // Sport Name
                                    Expanded(
                                      child: Text(
                                        sport.sportsName,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: isSelected
                                              ? FontWeight.w600
                                              : FontWeight.normal,
                                          color: isSelected
                                              ? const Color(0xFF233547)
                                              : Colors.black87,
                                        ),
                                      ),
                                    ),
                                    // Checkbox
                                    Container(
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: isSelected
                                            ? const Color(0xFF233547)
                                            : Colors.transparent,
                                        border: Border.all(
                                          color: isSelected
                                              ? const Color(0xFF233547)
                                              : Colors.grey.shade400,
                                          width: 2,
                                        ),
                                      ),
                                      child: isSelected
                                          ? const Icon(
                                              Icons.check,
                                              color: Colors.white,
                                              size: 16,
                                            )
                                          : null,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
                const SizedBox(height: 14),
                // Action Buttons
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        style: TextButton.styleFrom(
                          backgroundColor: Colors.grey.shade100,
                          foregroundColor: Colors.black87,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                            side: BorderSide(color: Colors.grey.shade300),
                          ),
                        ),
                        onPressed: () => Navigator.of(context).pop(null),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF233547),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                        onPressed: () => Navigator.of(context).pop(_selected),
                        child: Text(
                          _selected.isEmpty
                              ? 'Apply'
                              : 'Apply (${_selected.length})',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      backgroundColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        constraints: const BoxConstraints(maxHeight: 600),
        decoration: BoxDecoration(
          gradient: AppTheme.collapseArrowGradient,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.4),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header with selection counter
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
                border: Border(
                  bottom: BorderSide(
                    color: Colors.white.withValues(alpha: 0.2),
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                children: [
                  const Text(
                    'Select Sports',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.onboardingActiveNavy,
                    ),
                  ),
                  const Spacer(),
                  if (_selected.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF233547),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${_selected.length} selected',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            // Search bar
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: TextField(
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.black,
                ),
                decoration: InputDecoration(
                  prefixIcon: const Icon(
                    Icons.search,
                    size: 20,
                    color: Colors.black54,
                  ),
                  hintText: 'Search sports...',
                  hintStyle: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(
                      color: Colors.white,
                      width: 1.0,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(
                      color: Colors.white,
                      width: 1.0,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(
                      color: Colors.white,
                      width: 1.5,
                    ),
                  ),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.4),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r"[a-zA-Z\s\-']")),
                ],
                onChanged: (v) => setState(() => _search = v),
              ),
            ),
            // Select All / Deselect All
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  InkWell(
                    onTap: () {
                      setState(() {
                        if (_filteredSports.every(
                              (s) => _selected.contains(s.sportsName),
                            ) &&
                            _filteredSports.isNotEmpty) {
                          _selected.removeWhere(
                            (s) => _filteredSports.any(
                              (sport) => sport.sportsName == s,
                            ),
                          );
                        } else {
                          for (final sport in _filteredSports) {
                            if (!_selected.contains(sport.sportsName)) {
                              _selected.add(sport.sportsName);
                            }
                          }
                        }
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color:
                            _filteredSports.every(
                                  (s) => _selected.contains(s.sportsName),
                                ) &&
                                _filteredSports.isNotEmpty
                            ? const Color(0xFF233547).withValues(alpha: 0.1)
                            : Colors.white.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color:
                              _filteredSports.every(
                                    (s) => _selected.contains(s.sportsName),
                                  ) &&
                                  _filteredSports.isNotEmpty
                              ? const Color(0xFF233547)
                              : Colors.white,
                          width: 1.0,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _filteredSports.every(
                                      (s) => _selected.contains(s.sportsName),
                                    ) &&
                                    _filteredSports.isNotEmpty
                                ? Icons.check_box
                                : Icons.check_box_outline_blank,
                            size: 18,
                            color:
                                _filteredSports.every(
                                      (s) => _selected.contains(s.sportsName),
                                    ) &&
                                    _filteredSports.isNotEmpty
                                ? const Color(0xFF233547)
                                : Colors.black54,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _filteredSports.every(
                                      (s) => _selected.contains(s.sportsName),
                                    ) &&
                                    _filteredSports.isNotEmpty
                                ? 'Deselect All'
                                : 'Select All',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color:
                                  _filteredSports.every(
                                        (s) => _selected.contains(s.sportsName),
                                      ) &&
                                      _filteredSports.isNotEmpty
                                  ? const Color(0xFF233547)
                                  : Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (_selected.isNotEmpty)
                    TextButton.icon(
                      onPressed: () {
                        setState(() {
                          _selected.clear();
                        });
                      },
                      icon: const Icon(Icons.clear, size: 16),
                      label: const Text('Clear All'),
                      style: TextButton.styleFrom(foregroundColor: Colors.red),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // Sports List with images
            Flexible(
              child: Material(
                color: Colors.transparent,
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: displayList.length + (hiddenCount > 0 ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == displayList.length && hiddenCount > 0) {
                      return InkWell(
                        onTap: () => setState(() => _expanded = true),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          child: Center(
                            child: Text(
                              "+ $hiddenCount More \u25BC",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF233547),
                              ),
                            ),
                          ),
                        ),
                      );
                    }

                    final sport = displayList[index];
                    final isSelected = _selected.contains(sport.sportsName);

                    return InkWell(
                      onTap: () {
                        setState(() {
                          if (isSelected) {
                            _selected.remove(sport.sportsName);
                          } else {
                            _selected.add(sport.sportsName);
                          }
                        });
                      },
                      child: Container(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFF233547).withValues(alpha: 0.1)
                              : Colors.white.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? const Color(0xFF233547)
                                : Colors.white.withValues(alpha: 0.5),
                            width: isSelected ? 1.5 : 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            // Sport Image
                            Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                color: Colors.white.withValues(alpha: 0.3),
                              ),
                              child: Center(
                                child: Text(
                                  _getSportEmoji(sport.sportsName),
                                  style: const TextStyle(fontSize: 24),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Sport Name
                            Expanded(
                              child: Text(
                                sport.sportsName,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: isSelected
                                      ? FontWeight.w600
                                      : FontWeight.normal,
                                  color: isSelected
                                      ? const Color(0xFF233547)
                                      : Colors.black87,
                                ),
                              ),
                            ),
                            // Checkbox
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isSelected
                                    ? const Color(0xFF233547)
                                    : Colors.transparent,
                                border: Border.all(
                                  color: isSelected
                                      ? const Color(0xFF233547)
                                      : Colors.grey.shade400,
                                  width: 2,
                                ),
                              ),
                              child: isSelected
                                  ? const Icon(
                                      Icons.check,
                                      color: Colors.white,
                                      size: 16,
                                    )
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 14),
            // Action Buttons
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.3),
                      foregroundColor: Colors.black87,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.5),
                        ),
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop(null),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF233547),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop(_selected),
                    child: Text(
                      _selected.isEmpty
                          ? 'Apply'
                          : 'Apply (${_selected.length})',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmerList() {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 4,
        itemBuilder: (context, index) {
          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                // Sport Image skeleton
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                // Sport Name skeleton
                Expanded(
                  child: Container(
                    height: 14,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Checkbox skeleton
                Container(
                  width: 24,
                  height: 24,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
