import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/auth/repository/auth_repository.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/core/utils/validators.dart';
import 'package:smart_sports/core/widgets/loading_widget.dart';

/// A specialized Company Address card for Profile screens (such as [BranchesTab]).
///
/// Rendered using individual form field cards without an outer container wrapper,
/// matching the section header divider design system.
class ProfileCompanyAddressSection extends StatefulWidget {
  // ── Controllers ──────────────────────────────────────────────────────────
  final TextEditingController address1Controller;
  final TextEditingController address2Controller;
  final TextEditingController cityController;
  final TextEditingController stateController;
  final TextEditingController countryController;
  final TextEditingController zipController;

  // ── Validators ───────────────────────────────────────────────────────────
  final String? Function(String?)? address1Validator;
  final String? Function(String?)? cityValidator;
  final String? Function(String?)? zipValidator;

  // ── Timezone state ────────────────────────────────────────────────────────
  final List<TimeZoneItem> timeZones;
  final TimeZoneItem? selectedTimeZone;
  final bool timeZonesLoading;
  final ValueChanged<TimeZoneItem>? onTimeZoneSelected;
  final bool showTimeZone;
  final bool showSectionHeader;

  // ── Validation guard & callbacks ──────────────────────────────────────────
  final bool Function()? skipValidation;
  final VoidCallback? onChanged;

  const ProfileCompanyAddressSection({
    super.key,
    required this.address1Controller,
    required this.address2Controller,
    required this.cityController,
    required this.stateController,
    required this.countryController,
    required this.zipController,
    this.timeZones = const [],
    this.selectedTimeZone,
    this.timeZonesLoading = false,
    this.onTimeZoneSelected,
    this.showTimeZone = true,
    this.showSectionHeader = true,
    this.address1Validator,
    this.cityValidator,
    this.zipValidator,
    this.skipValidation,
    this.onChanged,
  });

  @override
  State<ProfileCompanyAddressSection> createState() =>
      _ProfileCompanyAddressSectionState();
}

class _ProfileCompanyAddressSectionState
    extends State<ProfileCompanyAddressSection> {
  late final TextEditingController _timeZoneController;

  @override
  void initState() {
    super.initState();
    _timeZoneController = TextEditingController(
      text: widget.selectedTimeZone?.displayName ?? '',
    );
  }

  @override
  void didUpdateWidget(covariant ProfileCompanyAddressSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedTimeZone != oldWidget.selectedTimeZone) {
      _timeZoneController.text = widget.selectedTimeZone?.displayName ?? '';
    }
  }

  @override
  void dispose() {
    _timeZoneController.dispose();
    super.dispose();
  }

  bool _shouldSkipValidation() {
    return widget.skipValidation?.call() ?? false;
  }

  // ── Timezone bottom sheet ─────────────────────────────────────────────────

  void _showTimeZoneBottomSheet(BuildContext context) {
    final searchController = TextEditingController();
    List<TimeZoneItem> filtered = List.from(widget.timeZones);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      backgroundColor: Colors.white,
      builder: (_) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            void onSearch(String query) {
              final q = query.trim().toLowerCase();
              setSheetState(() {
                filtered = q.isEmpty
                    ? List.from(widget.timeZones)
                    : widget.timeZones
                        .where(
                          (tz) =>
                              tz.displayName.toLowerCase().contains(q) ||
                              tz.currentUtcOffset.toLowerCase().contains(q),
                        )
                        .toList();
              });
            }

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.85,
              minChildSize: 0.5,
              maxChildSize: 0.95,
              builder: (ctx, scrollController) {
                return Column(
                  children: [
                    const SizedBox(height: 12),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Select Time Zone',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF233547),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: TextField(
                        controller: searchController,
                        onChanged: onSearch,
                        autofocus: true,
                        decoration: InputDecoration(
                          hintText: 'Search timezone...',
                          hintStyle: TextStyle(
                            color: Colors.grey[400],
                            fontSize: 14,
                          ),
                          prefixIcon: const Icon(
                            Icons.search,
                            color: Colors.black,
                          ),
                          filled: true,
                          fillColor: Colors.grey[50],
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: Colors.grey[300]!),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: Colors.grey[300]!),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: Color(0xFF233547),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.builder(
                        controller: scrollController,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (ctx, index) {
                          final item = filtered[index];
                          final isSelected =
                              widget.selectedTimeZone?.timeZone == item.timeZone;
                          final offset = item.currentUtcOffset;
                          return ListTile(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            leading: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE3F2FD),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                offset,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1565C0),
                                ),
                              ),
                            ),
                            title: Text(
                              item.displayName,
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF233547),
                              ),
                            ),
                            trailing: isSelected
                                ? const Icon(
                                    Icons.check_circle,
                                    color: Color(0xFF1565C0),
                                    size: 20,
                                  )
                                : null,
                            onTap: () {
                              widget.onTimeZoneSelected?.call(item);
                              setState(() {
                                _timeZoneController.text = item.displayName;
                              });
                              widget.onChanged?.call();
                              Navigator.pop(ctx);
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  // ── Section divider with pill badge ──────────────────────────────────────

  Widget _buildPillSectionDivider(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14.0),
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          Container(
            height: 3.0,
            decoration: const BoxDecoration(
              gradient: AppTheme.sectionDividerLineGradient,
            ),
          ),
          Container(
            margin: const EdgeInsets.only(left: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(50),
              boxShadow: const [AppTheme.sectionHeaderPillShadow],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(50),
              child: Stack(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 3,
                    ),
                    decoration: const BoxDecoration(
                      gradient: AppTheme.sectionHeaderPillGradient,
                    ),
                    child: Text(
                      title,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.profileCardText,
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient:
                              AppTheme.sectionHeaderPillInnerShadowGradient,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.showSectionHeader) ...[
          // ── Section Header with horizontal line and Address pill badge ──────
          _buildPillSectionDivider('Address'),
          const SizedBox(height: 12),
        ],

        // ── Row 1: Address Line 1 ────────────────────────────────────────
        _AddressFormFieldCard(
          controller: widget.address1Controller,
          label: 'Address Line 1',
          hintText: 'Enter address line 1',
          isRequired: true,
          onChanged: (_) => widget.onChanged?.call(),
          validator: (v) {
            if (_shouldSkipValidation()) return null;
            if (widget.address1Validator != null) {
              return widget.address1Validator!(v);
            }
            return Validators.addressLine(v);
          },
        ),
        const SizedBox(height: 12),

        // ── Row 2: Address Line 2 ────────────────────────────────────────
        _AddressFormFieldCard(
          controller: widget.address2Controller,
          label: 'Address Line 2',
          hintText: 'Enter address line 2',
          isRequired: false,
          onChanged: (_) => widget.onChanged?.call(),
        ),
        const SizedBox(height: 12),

        // ── Row 3: City & State ──────────────────────────────────────────
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _CardCitySearchField(
                cityController: widget.cityController,
                stateController: widget.stateController,
                countryController: widget.countryController,
                label: 'City',
                isRequired: true,
                onChanged: widget.onChanged,
                validator: (v) {
                  if (_shouldSkipValidation()) return null;
                  if (widget.cityValidator != null) {
                    return widget.cityValidator!(v);
                  }
                  return (v == null || v.trim().isEmpty)
                      ? 'Please select city'
                      : null;
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _AddressFormFieldCard(
                controller: widget.stateController,
                label: 'State',
                hintText: 'State',
                readOnly: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // ── Row 4: Pin Code & Country ────────────────────────────────────
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _AddressFormFieldCard(
                controller: widget.zipController,
                label: 'Pin Code',
                hintText: 'Enter pin code',
                isRequired: true,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) => widget.onChanged?.call(),
                validator: (v) {
                  if (_shouldSkipValidation()) return null;
                  if (widget.zipValidator != null) {
                    return widget.zipValidator!(v);
                  }
                  return Validators.zipCode(
                    v,
                    isRequired: true,
                    field: 'Pin Code',
                  );
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _AddressFormFieldCard(
                controller: widget.countryController,
                label: 'Country',
                hintText: 'Country',
                readOnly: true,
              ),
            ),
          ],
        ),
        if (widget.showTimeZone) ...[
          const SizedBox(height: 12),

          // ── Row 5: Time Zone ─────────────────────────────────────────────
          GestureDetector(
            onTap: widget.timeZonesLoading
                ? null
                : () {
                    FocusScope.of(context).unfocus();
                    _showTimeZoneBottomSheet(context);
                  },
            child: AbsorbPointer(
              child: _AddressFormFieldCard(
                controller: _timeZoneController,
                label: 'Time Zone',
                hintText: 'Select timezone...',
                isRequired: true,
                readOnly: true,
                validator: (v) {
                  if (_shouldSkipValidation()) return null;
                  if (widget.selectedTimeZone == null &&
                      _timeZoneController.text.trim().isEmpty) {
                    return 'Please select time zone';
                  }
                  return null;
                },
                suffix: widget.timeZonesLoading
                    ? const Padding(
                        padding: EdgeInsets.only(right: 4),
                        child: ThemeRotatingLoader(size: 14, strokeWidth: 2),
                      )
                    : null,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ── Shared Card Form Field Component ──────────────────────────────────────────

class _AddressFormFieldCard extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final bool isRequired;
  final String? hintText;
  final ValueChanged<String>? onChanged;
  final bool readOnly;
  final TextInputType keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final Widget? suffix;

  const _AddressFormFieldCard({
    required this.label,
    required this.controller,
    this.validator,
    this.isRequired = false,
    this.hintText,
    this.onChanged,
    this.readOnly = false,
    this.keyboardType = TextInputType.text,
    this.inputFormatters,
    this.suffix,
  });

  @override
  State<_AddressFormFieldCard> createState() => _AddressFormFieldCardState();
}

class _AddressFormFieldCardState extends State<_AddressFormFieldCard> {
  final FocusNode _focusNode = FocusNode();
  bool _isFocused = false;
  final GlobalKey<FormFieldState<String>> _fieldKey =
      GlobalKey<FormFieldState<String>>();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
    widget.controller.addListener(_handleControllerChanged);
  }

  @override
  void didUpdateWidget(_AddressFormFieldCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleControllerChanged);
      widget.controller.addListener(_handleControllerChanged);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    widget.controller.removeListener(_handleControllerChanged);
    super.dispose();
  }

  void _handleControllerChanged() {
    void update() {
      final fieldState = _fieldKey.currentState;
      if (fieldState != null && fieldState.value != widget.controller.text) {
        fieldState.didChange(widget.controller.text);
      }
    }

    if (WidgetsBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) update();
      });
    } else {
      update();
    }
  }

  void _onFocusChange() {
    if (_focusNode.hasFocus != _isFocused) {
      setState(() {
        _isFocused = _focusNode.hasFocus;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final showAsterisk = widget.isRequired;

    return FormField<String>(
      key: _fieldKey,
      initialValue: widget.controller.text,
      validator: (v) => widget.validator?.call(widget.controller.text),
      autovalidateMode: AutovalidateMode.onUserInteraction,
      builder: (fieldState) {
        if (fieldState.value != widget.controller.text) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && fieldState.value != widget.controller.text) {
              fieldState.didChange(widget.controller.text);
            }
          });
        }

        final validationError =
            widget.validator?.call(widget.controller.text);
        final hasError = fieldState.hasError && validationError != null;
        final errorText =
            hasError ? (fieldState.errorText ?? validationError) : null;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.profileCardBackground,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: hasError
                      ? Colors.red
                      : (_isFocused ? const Color(0xFF1D9BF0) : Colors.white),
                  width: (hasError || _isFocused) ? 1.5 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  RichText(
                    text: TextSpan(
                      text: widget.label,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF22284F),
                      ),
                      children: [
                        if (showAsterisk)
                          const TextSpan(
                            text: ' *',
                            style: TextStyle(
                              color: Colors.red,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  TextFormField(
                    controller: widget.controller,
                    focusNode: _focusNode,
                    readOnly: widget.readOnly,
                    keyboardType: widget.keyboardType,
                    inputFormatters: widget.inputFormatters,
                    onChanged: (val) {
                      fieldState.didChange(val);
                      widget.onChanged?.call(val);
                    },
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF2D3748),
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: widget.hintText,
                      hintStyle: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: const Color(0xFF718096),
                      ),
                      errorStyle: const TextStyle(height: 0, fontSize: 0),
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      suffixIcon: widget.suffix,
                      suffixIconConstraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (hasError && errorText != null && errorText.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 4, top: 4),
                child: Text(
                  errorText,
                  style: GoogleFonts.poppins(
                    color: Colors.red.shade700,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

// ── Shared Card City Search Component ────────────────────────────────────────

class _CardCitySearchField extends StatefulWidget {
  final TextEditingController cityController;
  final TextEditingController stateController;
  final TextEditingController countryController;
  final String label;
  final bool isRequired;
  final String? Function(String?)? validator;
  final VoidCallback? onChanged;

  const _CardCitySearchField({
    required this.cityController,
    required this.stateController,
    required this.countryController,
    this.label = 'City',
    this.isRequired = true,
    this.validator,
    this.onChanged,
  });

  @override
  State<_CardCitySearchField> createState() => _CardCitySearchFieldState();
}

class _CardCitySearchFieldState extends State<_CardCitySearchField> {
  final AuthRepository _authRepository = AuthRepository();
  final FocusNode _focusNode = FocusNode();
  bool _isFocused = false;
  bool _isLoading = false;
  final GlobalKey<FormFieldState<String>> _fieldKey =
      GlobalKey<FormFieldState<String>>();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
    widget.cityController.addListener(_handleCityControllerChanged);
  }

  @override
  void didUpdateWidget(_CardCitySearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cityController != widget.cityController) {
      oldWidget.cityController.removeListener(_handleCityControllerChanged);
      widget.cityController.addListener(_handleCityControllerChanged);
    }
  }

  void _onFocusChange() {
    if (_focusNode.hasFocus != _isFocused) {
      setState(() {
        _isFocused = _focusNode.hasFocus;
      });
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    widget.cityController.removeListener(_handleCityControllerChanged);
    super.dispose();
  }

  void _handleCityControllerChanged() {
    void update() {
      final fieldState = _fieldKey.currentState;
      if (fieldState != null &&
          fieldState.value != widget.cityController.text) {
        fieldState.didChange(widget.cityController.text);
      }
    }

    if (WidgetsBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) update();
      });
    } else {
      update();
    }
  }

  Future<List<City>> _getCitySuggestions(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return [];

    try {
      final response = await _authRepository.searchCities(trimmed);
      return response.data;
    } catch (e) {
      debugPrint('Error fetching cities: $e');
      return [];
    }
  }

  Future<void> _onCitySelected(City city) async {
    widget.cityController.text = city.name;
    _fieldKey.currentState?.didChange(city.name);
    try {
      setState(() => _isLoading = true);
      final details = await _authRepository.getCityDetails(city.id);
      if (mounted) {
        setState(() {
          widget.stateController.text = details.data.stateName;
          widget.countryController.text = details.data.countryName;
          _isLoading = false;
        });
        widget.onChanged?.call();
      }
    } catch (e) {
      debugPrint('Error fetching city details: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      key: _fieldKey,
      initialValue: widget.cityController.text,
      validator: (v) => widget.validator?.call(widget.cityController.text),
      autovalidateMode: AutovalidateMode.onUserInteraction,
      builder: (fieldState) {
        if (fieldState.value != widget.cityController.text) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && fieldState.value != widget.cityController.text) {
              fieldState.didChange(widget.cityController.text);
            }
          });
        }

        final validationError =
            widget.validator?.call(widget.cityController.text);
        final hasError = fieldState.hasError && validationError != null;
        final errorText =
            hasError ? (fieldState.errorText ?? validationError) : null;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.profileCardBackground,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: hasError
                      ? Colors.red
                      : (_isFocused ? const Color(0xFF1D9BF0) : Colors.white),
                  width: (hasError || _isFocused) ? 1.5 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  RichText(
                    text: TextSpan(
                      text: widget.label,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF22284F),
                      ),
                      children: [
                        if (widget.isRequired)
                          const TextSpan(
                            text: ' *',
                            style: TextStyle(
                              color: Colors.red,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  TypeAheadField<City>(
                    direction: VerticalDirection.up,
                    controller: widget.cityController,
                    builder: (context, controller, focusNode) {
                      return TextFormField(
                        controller: controller,
                        focusNode: focusNode,
                        onChanged: (val) {
                          fieldState.didChange(val);
                          widget.onChanged?.call();
                        },
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r"[a-zA-Z\s\-']"),
                          ),
                        ],
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF2D3748),
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: 'Enter city',
                          hintStyle: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                            color: const Color(0xFF718096),
                          ),
                          errorStyle:
                              const TextStyle(height: 0, fontSize: 0),
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          errorBorder: InputBorder.none,
                          focusedErrorBorder: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                          suffixIconConstraints: const BoxConstraints(
                            minWidth: 16,
                            minHeight: 16,
                          ),
                          suffixIcon: _isLoading
                              ? const ThemeRotatingLoader(size: 14, strokeWidth: 2)
                              : null,
                        ),
                      );
                    },
                    decorationBuilder: (context, child) {
                      return Material(
                        type: MaterialType.card,
                        elevation: 4,
                        borderRadius: BorderRadius.circular(12),
                        color: Colors.white,
                        child: child,
                      );
                    },
                    suggestionsCallback: _getCitySuggestions,
                    itemBuilder: (context, City city) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: Color(0xFFF1F5F9),
                              width: 1,
                            ),
                          ),
                        ),
                        child: Text(
                          city.name,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF22284F),
                          ),
                        ),
                      );
                    },
                    onSelected: _onCitySelected,
                    hideOnEmpty: widget.cityController.text.trim().isEmpty,
                    hideOnLoading: widget.cityController.text.trim().isEmpty,
                    emptyBuilder: (context) => Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Text(
                        'No city found',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (hasError && errorText != null && errorText.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 4, top: 4),
                child: Text(
                  errorText,
                  style: GoogleFonts.poppins(
                    color: Colors.red.shade700,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
