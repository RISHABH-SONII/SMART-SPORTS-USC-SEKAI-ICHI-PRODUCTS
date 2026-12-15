import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/core/utils/app_date_utils.dart';
import 'package:smart_sports/core/utils/validators.dart';
import 'package:smart_sports/shared/widgets/form/phone_code_dropdown.dart';

/// A specialized Contact Details card for Profile screens (such as [BranchesTab]).
///
/// Rendered using individual form field cards without an outer container wrapper,
/// matching the profile section header pill divider design system.
class ProfileContactDetailsSection extends StatelessWidget {
  // ── Controllers ──────────────────────────────────────────────────────────
  final TextEditingController? designationController;
  final TextEditingController? departmentController;
  final TextEditingController officePhoneCodeController;
  final TextEditingController officeNumberController;
  final TextEditingController mobilePhoneCodeController;
  final TextEditingController mobileNumberController;
  final TextEditingController websiteController;
  final TextEditingController dateFormatController;
  final bool isFromProfile;

  // ── Validation guard ─────────────────────────────────────────────────────
  final bool Function()? skipValidation;

  // ── Section header visibility ─────────────────────────────────────────────
  final bool showSectionHeader;

  // ── State callbacks ───────────────────────────────────────────────────────
  final VoidCallback? onChanged;

  const ProfileContactDetailsSection({
    super.key,
    this.designationController,
    this.departmentController,
    required this.officePhoneCodeController,
    required this.officeNumberController,
    required this.mobilePhoneCodeController,
    required this.mobileNumberController,
    required this.websiteController,
    required this.dateFormatController,
    this.isFromProfile = false,
    this.showSectionHeader = true,
    this.skipValidation,
    this.onChanged,
  });

  bool _shouldSkipValidation() {
    return skipValidation?.call() ?? false;
  }

  String _formatPhoneForTooltip(String rawCode, String number) {
    final trimmedNum = number.trim();
    if (trimmedNum.isEmpty) return '';
    String code = rawCode.trim();
    if (code.contains('_')) {
      final parts = code.split('_');
      code = parts.length >= 2 && parts[1].isNotEmpty ? '+${parts[1]}' : code;
    } else if (code.isNotEmpty && !code.startsWith('+')) {
      code = '+$code';
    }
    return code.isNotEmpty ? '$code $trimmedNum' : trimmedNum;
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
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 3),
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
                          gradient: AppTheme.sectionHeaderPillInnerShadowGradient,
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

  // ── Date-format bottom sheet ─────────────────────────────────────────────

  Future<void> _showDateFormatSelection(BuildContext context, StateSetter setCardState) async {
    final selected = await AppDateUtils.showDateFormatSelectionSheet(
      context: context,
      currentFormat: dateFormatController.text,
    );
    if (selected != null) {
      dateFormatController.text = AppDateUtils.getApiFormat(selected);
      setCardState(() {});
      onChanged?.call();
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return StatefulBuilder(
      builder: (context, setCardState) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showSectionHeader) ...[
              // ── Section Header with horizontal line and Contact Details pill badge ──────
              _buildPillSectionDivider('Contact Details'),
              const SizedBox(height: 12),
            ],

            if (designationController != null || departmentController != null) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (designationController != null)
                    Expanded(
                      child: _ContactFormFieldCard(
                        controller: designationController!,
                        label: 'Designation',
                        hintText: 'Enter designation',
                        isRequired: true,
                        onChanged: (_) => onChanged?.call(),
                        validator: (v) {
                          if (_shouldSkipValidation()) return null;
                          return Validators.required(v, field: 'Designation');
                        },
                      ),
                    ),
                  if (designationController != null && departmentController != null)
                    const SizedBox(width: 8),
                  if (departmentController != null)
                    Expanded(
                      child: _ContactFormFieldCard(
                        controller: departmentController!,
                        label: 'Department',
                        hintText: 'Enter department',
                        isRequired: true,
                        onChanged: (_) => onChanged?.call(),
                        validator: (v) {
                          if (_shouldSkipValidation()) return null;
                          return Validators.required(v, field: 'Department');
                        },
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
            ],

            // ── Row 1: Office Number & Mobile Number ─────────────────────────
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _ContactFormFieldCard(
                    controller: officeNumberController,
                    label: 'Office Number',
                    hintText: 'Office number',
                    keyboardType: TextInputType.phone,
                    onChanged: (_) => onChanged?.call(),
                    validator: (v) {
                      if (_shouldSkipValidation()) return null;
                      if (officeNumberController.text.trim().isNotEmpty &&
                          officePhoneCodeController.text.trim().isEmpty) {
                        return 'Please select country code';
                      }
                      return Validators.phone(
                        v,
                        countryCode: officePhoneCodeController.text,
                      );
                    },
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(12),
                    ],
                    prefixIcon: PhoneCodeDropdown(
                      isFromProfile: isFromProfile,
                      value: officePhoneCodeController.text.isNotEmpty
                          ? officePhoneCodeController.text
                          : null,
                      isPrefix: true,
                      onChanged: (value) {
                        officePhoneCodeController.text = value ?? '';
                        onChanged?.call();
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ContactFormFieldCard(
                    controller: mobileNumberController,
                    label: 'Mobile Number',
                    hintText: 'Mobile number',
                    isRequired: true,
                    keyboardType: TextInputType.phone,
                    onChanged: (_) => onChanged?.call(),
                    validator: (v) {
                      if (_shouldSkipValidation()) return null;
                      if (v == null || v.trim().isEmpty) {
                        return 'Please enter mobile number';
                      }
                      if (mobilePhoneCodeController.text.trim().isEmpty) {
                        return 'Please select country code';
                      }
                      return Validators.requiredPhone(
                        v,
                        field: 'Mobile number',
                        countryCode: mobilePhoneCodeController.text,
                      );
                    },
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(12),
                    ],
                    prefixIcon: PhoneCodeDropdown(
                      isFromProfile: isFromProfile,
                      value: mobilePhoneCodeController.text.isNotEmpty
                          ? mobilePhoneCodeController.text
                          : null,
                      isPrefix: true,
                      onChanged: (value) {
                        mobilePhoneCodeController.text = value ?? '';
                        onChanged?.call();
                      },
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // ── Row 2: Company Website & Default Date Format ───────────────
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Tooltip(
                    message: websiteController.text.trim(),
                    triggerMode: TooltipTriggerMode.longPress,
                    showDuration: const Duration(seconds: 3),
                    child: _ContactFormFieldCard(
                      controller: websiteController,
                      label: 'Company Website',
                      hintText: 'Enter website URL',
                      isRequired: true,
                      keyboardType: TextInputType.url,
                      onChanged: (_) => onChanged?.call(),
                      validator: (v) {
                        if (_shouldSkipValidation()) return null;
                        final reqErr = Validators.required(v, field: 'Company website');
                        if (reqErr != null) return reqErr;
                        return Validators.url(v);
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      FocusScope.of(context).unfocus();
                      _showDateFormatSelection(context, setCardState);
                    },
                    child: AbsorbPointer(
                      child: _ContactFormFieldCard(
                        controller: dateFormatController,
                        displayText: AppDateUtils.getDisplayLabel(dateFormatController.text),
                        label: 'Date Format',
                        hintText: AppDateUtils.defaultFormatString,
                        readOnly: true,
                        suffix: const Padding(
                          padding: EdgeInsets.only(right: 4),
                          child: Icon(
                            Icons.calendar_month_rounded,
                            size: 16,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

// ── Shared Card Form Field Component ──────────────────────────────────────────

class _ContactFormFieldCard extends StatefulWidget {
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
  final Widget? prefixIcon;
  final String? displayText;

  const _ContactFormFieldCard({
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
    this.prefixIcon,
    this.displayText,
  });

  @override
  State<_ContactFormFieldCard> createState() => _ContactFormFieldCardState();
}

class _ContactFormFieldCardState extends State<_ContactFormFieldCard> {
  final FocusNode _focusNode = FocusNode();
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showAsterisk = widget.isRequired;

    return FormField<String>(
      initialValue: widget.controller.text,
      validator: widget.validator,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      builder: (fieldState) {
        final hasError = fieldState.hasError;
        final errorText = fieldState.errorText;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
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
                    key: widget.displayText != null
                        ? ValueKey(widget.displayText)
                        : null,
                    controller: widget.displayText != null
                        ? TextEditingController(text: widget.displayText)
                        : widget.controller,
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
                        fontSize: 11.5,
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
                      prefixIcon: widget.prefixIcon,
                      prefixIconConstraints:
                          const BoxConstraints(minWidth: 0, minHeight: 0),
                      suffixIcon: widget.suffix,
                      suffixIconConstraints:
                          const BoxConstraints(minWidth: 16, minHeight: 16),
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
