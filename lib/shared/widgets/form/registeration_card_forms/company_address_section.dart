import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/core/utils/validators.dart';
import 'package:smart_sports/shared/widgets/form/city_search_field.dart';
import 'package:smart_sports/shared/widgets/form/rounded_text_field.dart';

/// A self-contained Company Address card used across all registration forms.
///
/// Rendered using the unified card form design system matching [ContactDetailsSection]
/// and [RoundedTextField] pill-badge form fields.
class CompanyAddressSection extends StatefulWidget {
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

  // ── Validation guard & callbacks ──────────────────────────────────────────
  final bool Function()? skipValidation;
  final VoidCallback? onChanged;

  const CompanyAddressSection({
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
    this.address1Validator,
    this.cityValidator,
    this.zipValidator,
    this.skipValidation,
    this.onChanged,
  });

  @override
  State<CompanyAddressSection> createState() => _CompanyAddressSectionState();
}

class _CompanyAddressSectionState extends State<CompanyAddressSection> {
  late final TextEditingController _timeZoneController;

  @override
  void initState() {
    super.initState();
    _timeZoneController = TextEditingController(
      text: widget.selectedTimeZone?.displayName ?? '',
    );
  }

  @override
  void didUpdateWidget(covariant CompanyAddressSection oldWidget) {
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

  // ── Section card shell ────────────────────────────────────────────────────

  Widget _buildCard({required Widget child}) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 14),
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: AppTheme.selectionGradient,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(8, 28, 8, 16),
          child: child,
        ),
        Positioned(
          left: 16,
          top: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF1B263B),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.white, width: 1.0),
            ),
            child: const Text(
              'Company Address',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ),
      ],
    );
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
                    const Text(
                      'Select Time Zone',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF233547),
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
                              widget.selectedTimeZone?.timeZone ==
                              item.timeZone;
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
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF233547),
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

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Row 1: Address 1 ─────────────────────────────────────────────
          RoundedTextField(
            controller: widget.address1Controller,
            label: 'Address 1',
            hint: 'Address line 1',
            isRequired: true,
            validator: (v) {
              if (_shouldSkipValidation()) return null;
              if (widget.address1Validator != null) {
                return widget.address1Validator!(v);
              }
              return Validators.addressLine(v);
            },
          ),
          const SizedBox(height: 16),

          // ── Row 2: Address 2 ─────────────────────────────────────────────
          RoundedTextField(
            controller: widget.address2Controller,
            label: 'Address 2',
            hint: 'Address line 2',
            isRequired: false,
          ),
          const SizedBox(height: 16),

          // ── Row 3: City & State ──────────────────────────────────────────
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: CitySearchField(
                  cityController: widget.cityController,
                  stateController: widget.stateController,
                  countryController: widget.countryController,
                  label: 'City',
                  isRequired: true,
                  showDropdownIcon: false,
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
                child: RoundedTextField(
                  controller: widget.stateController,
                  label: 'State',
                  hint: 'State',
                  readOnly: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ── Row 4: Zip Code & Country ────────────────────────────────────
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: RoundedTextField(
                  controller: widget.zipController,
                  label: 'Zip Code',
                  hint: 'Enter zip code',
                  isRequired: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (v) {
                    if (_shouldSkipValidation()) return null;
                    if (widget.zipValidator != null) {
                      return widget.zipValidator!(v);
                    }
                    return (v == null || v.trim().isEmpty)
                        ? 'Please enter zip code'
                        : null;
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: RoundedTextField(
                  controller: widget.countryController,
                  label: 'Country',
                  hint: 'Country',
                  readOnly: true,
                ),
              ),
            ],
          ),
          if (widget.showTimeZone) ...[
            const SizedBox(height: 16),

            // ── Row 5: Time Zone ─────────────────────────────────────────────
            GestureDetector(
              onTap: widget.timeZonesLoading
                  ? null
                  : () {
                      FocusScope.of(context).unfocus();
                      _showTimeZoneBottomSheet(context);
                    },
              child: AbsorbPointer(
                child: RoundedTextField(
                  controller: _timeZoneController,
                  label: 'Time Zone',
                  hint: 'Select timezone...',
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
                          padding: EdgeInsets.only(right: 12),
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : null,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
