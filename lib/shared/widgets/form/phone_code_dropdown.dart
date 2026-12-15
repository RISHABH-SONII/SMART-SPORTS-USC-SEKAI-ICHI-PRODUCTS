import 'package:flutter/material.dart';
import 'package:smart_sports/auth/repository/auth_repository.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/core/theme/app_theme.dart';

class PhoneCodeDropdown extends StatefulWidget {
  final String? value;
  final ValueChanged<String?>? onChanged;
  final bool enabled;
  final bool hasError;
  final bool isPrefix;
  final bool isFlat;
  final double fontSize;
  final EdgeInsetsGeometry? padding;
  final String hint;
  final bool isFromProfile;

  const PhoneCodeDropdown({
    super.key,
    this.value,
    this.onChanged,
    this.enabled = true,
    this.hasError = false,
    this.isPrefix = false,
    this.isFlat = false,
    this.fontSize = 12.0,
    this.padding,
    this.hint = 'Country ...',
    this.isFromProfile = false,
  });

  @override
  State<PhoneCodeDropdown> createState() => _PhoneCodeDropdownState();
}

class _PhoneCodeDropdownState extends State<PhoneCodeDropdown> {
  final AuthRepository _authRepository = AuthRepository();
  List<PhoneCode> _phoneCodes = [];
  bool _isLoading = true;
  String? _selectedValue;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedValue = widget.value;
    _loadPhoneCodes();
  }

  @override
  void didUpdateWidget(PhoneCodeDropdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) {
      _selectedValue = widget.value;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadPhoneCodes() async {
    try {
      final response = await _authRepository.getPhoneCodes();
      if (mounted) {
        setState(() {
          _phoneCodes = response.data;
          _isLoading = false;
          // If we have an initial value that needs to be normalized to our ID format
          if (_selectedValue != null) {
            final matchedCode = _getPhoneCodeFromValue(_selectedValue);
            if (matchedCode != null) {
              _selectedValue = _getUniqueValue(matchedCode);
            }
          }
        });
      }
    } catch (e) {
      debugPrint('Error loading phone codes: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load phone codes: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  String _getUniqueValue(PhoneCode phoneCode) {
    // Use id_phonecode format to ensure uniqueness
    return '${phoneCode.id}_${phoneCode.phonecode}';
  }

  PhoneCode? _getPhoneCodeFromValue(String? value) {
    if (value == null || value.trim().isEmpty) return null;

    // First try to parse as id_phonecode format
    try {
      final parts = value.split('_');
      if (parts.length >= 2) {
        final id = int.parse(parts[0]);
        return _phoneCodes.firstWhere((pc) => pc.id == id);
      }
    } catch (e) {
      // Ignore parsing errors, might be raw code
    }

    // Extract digits from string (handles "+91", "91", "INDIA (+91)", etc.)
    final match = RegExp(r'\+?(\d+)').firstMatch(value);
    if (match != null) {
      final code = int.tryParse(match.group(1)!);
      if (code != null) {
        try {
          return _phoneCodes.firstWhere((pc) => pc.phonecode == code);
        } catch (_) {
          // No match found
        }
      }
    }

    return null;
  }

  String _formatPhoneCode(PhoneCode phoneCode) {
    return '+${phoneCode.phonecode}';
  }

  List<PhoneCode> _getFilteredPhoneCodes(String query) {
    if (query.isEmpty) return _phoneCodes;
    final lowerQuery = query.toLowerCase();
    final codeQuery = query.startsWith('+') ? query.substring(1) : query;

    final matches = _phoneCodes.where((phoneCode) {
      return phoneCode.countryName.toLowerCase().contains(lowerQuery) ||
          phoneCode.phonecode.toString().contains(codeQuery) ||
          (phoneCode.countryShortName?.toLowerCase().contains(lowerQuery) ?? false);
    }).toList();

    if (query.startsWith('+')) {
      final exact = matches.where((pc) => pc.phonecode.toString() == codeQuery).toList();
      final partial = matches
          .where((pc) => pc.phonecode.toString() != codeQuery)
          .toList();
      return [...exact, ...partial];
    }

    return matches;
  }

  void _showSearchableDialog() {
    _searchController.clear();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      backgroundColor: Colors.white,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.9,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        builder: (context, scrollController) => StatefulBuilder(
          builder: (context, setModalState) {
            final filteredCodes = _getFilteredPhoneCodes(_searchController.text);
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: EdgeInsets.fromLTRB(
                16,
                8,
                16,
                16 + MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.max,
                children: [
                  // Pull-down handle indicator
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  // Dialog Title
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Select Country Code',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 20,
                          color: Color(0xFF64748B),
                        ),
                        onPressed: () => Navigator.pop(context),
                        splashRadius: 20,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Search field
                  TextField(
                    controller: _searchController,
                    autofocus: true,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      color: Color(0xFF1E293B),
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search by country or code...',
                      hintStyle: const TextStyle(
                        fontFamily: 'Poppins',
                        color: Color(0xFF94A3B8),
                        fontSize: 14,
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: Color(0xFF64748B),
                        size: 20,
                      ),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 18),
                              onPressed: () {
                                setModalState(() {
                                  _searchController.clear();
                                });
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                          color: Color(0xFF233547),
                          width: 1.5,
                        ),
                      ),
                    ),
                    onChanged: (value) {
                      setModalState(() {});
                    },
                  ),
                  const SizedBox(height: 12),
                  // List of phone codes
                  Expanded(
                    child: _isLoading
                        ? const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFF233547),
                                ),
                                SizedBox(height: 12),
                                Text(
                                  'Loading country codes...',
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 13,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : filteredCodes.isEmpty
                        ? const Center(
                            child: Text(
                              'No results found',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                color: Color(0xFF64748B),
                              ),
                            ),
                          )
                        : ListView.builder(
                            controller: scrollController,
                            itemCount: filteredCodes.length,
                            itemBuilder: (context, index) {
                              final phoneCode = filteredCodes[index];
                              final uniqueValue = _getUniqueValue(phoneCode);
                              final isSelected = _selectedValue == uniqueValue;

                              return Container(
                                margin: const EdgeInsets.only(bottom: 6),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? const Color(0xFF233547).withValues(alpha: 0.05)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isSelected
                                        ? const Color(0xFF233547).withValues(alpha: 0.1)
                                        : Colors.transparent,
                                    width: 1,
                                  ),
                                ),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 2,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  leading: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? const Color(0xFF233547).withValues(alpha: 0.1)
                                          : const Color(0xFFF1F5F9),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      _formatPhoneCode(phoneCode),
                                      style: TextStyle(
                                        fontFamily: 'Poppins',
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: isSelected
                                            ? const Color(0xFF233547)
                                            : const Color(0xFF334155),
                                      ),
                                    ),
                                  ),
                                  title: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          phoneCode.countryName,
                                          style: TextStyle(
                                            fontFamily: 'Poppins',
                                            fontWeight: isSelected
                                                ? FontWeight.w600
                                                : FontWeight.w500,
                                            fontSize: 14,
                                            color: const Color(0xFF1E293B),
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      if (phoneCode.countryShortName != null) ...[
                                        const SizedBox(width: 8),
                                        Text(
                                          phoneCode.countryShortName!.toUpperCase(),
                                          style: const TextStyle(
                                            fontFamily: 'Poppins',
                                            fontWeight: FontWeight.w500,
                                            fontSize: 11,
                                            color: Color(0xFF94A3B8),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  trailing: isSelected
                                      ? const Icon(
                                          Icons.check_circle_rounded,
                                          color: Color(0xFF233547),
                                          size: 20,
                                        )
                                      : null,
                                  onTap: () {
                                    setState(() {
                                      _selectedValue = uniqueValue;
                                    });
                                    widget.onChanged?.call(uniqueValue);
                                    Navigator.pop(context);
                                  },
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  PhoneCode? _getSelectedPhoneCode() {
    if (_selectedValue == null) return null;
    return _getPhoneCodeFromValue(_selectedValue);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isPrefix) {
      final selectedPhoneCode = _getSelectedPhoneCode();
      String prefixText = '+91';
      bool isHint = false;

      if (selectedPhoneCode != null) {
        prefixText = _formatPhoneCode(selectedPhoneCode);
      } else if (widget.value != null && widget.value!.isNotEmpty) {
        final val = widget.value!;
        if (val.contains('_')) {
          final parts = val.split('_');
          if (parts.length >= 2 && parts[1].isNotEmpty) {
            prefixText = '+${parts[1]}';
          } else {
            prefixText = val.startsWith('+') ? val : '+$val';
          }
        } else if (val.contains('(') && val.contains(')')) {
          prefixText = val.substring(val.indexOf('(') + 1, val.indexOf(')'));
        } else {
          prefixText = val.startsWith('+') ? val : '+$val';
        }
      } else {
        isHint = true;
      }

      return InkWell(
        onTap: widget.enabled ? _showSearchableDialog : null,
        child: Padding(
          padding:
              widget.padding ??
              EdgeInsets.only(
                left: widget.isFromProfile ? 0 : 4,
                right: 4,
                top: 2,
                bottom: 2,
              ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                prefixText,
                style: TextStyle(
                  fontSize: 12,
                  color: isHint
                      ? widget.isFromProfile
                            ? const Color(0xFF718096)
                            : Colors.grey.shade400
                      : const Color(0xFF1F2937),
                  fontWeight: isHint ? FontWeight.w400 : FontWeight.w500,
                ),
              ),
              const SizedBox(width: 2),
              const Icon(Icons.arrow_drop_down, size: 14, color: Colors.black54),
            ],
          ),
        ),
      );
    }

    if (_isLoading) {
      if (widget.isFlat) {
        return const SizedBox(
          width: 14,
          height: 14,
          child: CircularProgressIndicator(strokeWidth: 1.5, color: Color(0xFF97BAD6)),
        );
      }
      return Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppTheme.white, width: 1.5),
        ),
        padding:
            widget.padding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 1.5,
                color: Color(0xFF97BAD6),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Loading...',
              style: TextStyle(
                color: Colors.grey,
                fontSize: widget.fontSize,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      );
    }

    if (_phoneCodes.isEmpty) {
      if (widget.isFlat) {
        return Text(
          '—',
          style: TextStyle(
            color: Colors.grey,
            fontSize: widget.fontSize,
            fontWeight: FontWeight.w400,
          ),
        );
      }
      return Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppTheme.white, width: 1.5),
        ),
        padding:
            widget.padding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Text(
          'No phone codes available',
          style: TextStyle(
            color: Colors.grey,
            fontSize: widget.fontSize,
            fontWeight: FontWeight.w400,
          ),
        ),
      );
    }

    final selectedPhoneCode = _getSelectedPhoneCode();
    final displayText = selectedPhoneCode != null
        ? _formatPhoneCode(selectedPhoneCode)
        : (widget.value != null &&
              widget.value!.contains('_') &&
              widget.value!.split('_').length >= 2)
        ? '+${widget.value!.split('_')[1]}'
        : widget.hint;

    if (widget.isFlat) {
      return InkWell(
        onTap: widget.enabled ? _showSearchableDialog : null,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.only(left: 8, right: 0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                selectedPhoneCode != null
                    ? _formatPhoneCode(selectedPhoneCode)
                    : (widget.value != null &&
                          widget.value!.contains('_') &&
                          widget.value!.split('_').length >= 2)
                    ? '+${widget.value!.split('_')[1]}'
                    : '+91', // default placeholder or code
                style: TextStyle(
                  fontSize: widget.fontSize,
                  fontWeight: FontWeight.w500,
                  color: !widget.enabled
                      ? Colors.grey.shade600
                      : selectedPhoneCode != null
                      ? Colors.black
                      : Colors.grey.shade400,
                ),
              ),
              const Icon(Icons.arrow_drop_down, size: 12, color: Colors.black),
            ],
          ),
        ),
      );
    }

    return InkWell(
      onTap: widget.enabled ? _showSearchableDialog : null,
      child: Container(
        decoration: BoxDecoration(
          color: widget.enabled
              ? Colors.white.withValues(alpha: 0.5)
              : Colors.grey.shade100.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: widget.hasError ? Colors.red : AppTheme.white,
            width: widget.hasError ? 1.5 : 1.5,
          ),
        ),
        padding:
            widget.padding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Text(
                displayText,
                style: TextStyle(
                  fontSize: widget.fontSize,
                  fontWeight: FontWeight.w500,
                  color: !widget.enabled
                      ? Colors.grey.shade600
                      : selectedPhoneCode != null
                      ? Colors.black
                      : Colors.grey.shade400,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(Icons.arrow_drop_down, size: 20, color: Colors.black),
          ],
        ),
      ),
    );
  }
}
