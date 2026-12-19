import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/core/utils/app_date_utils.dart';
import 'package:smart_sports/core/utils/validators.dart';
import 'package:smart_sports/shared/widgets/form/phone_code_dropdown.dart';
import 'package:smart_sports/shared/widgets/form/rounded_text_field.dart';

/// A self-contained Contact Details card used across all registration forms.
///
/// Callers supply controllers and an optional guard callback ([skipValidation]) that
/// returns `true` when the "same as sign-up" checkbox is ticked and all
/// validation should be skipped. The date-format bottom-sheet is handled
/// internally so every registration form looks identical.
class ContactDetailsSection extends StatelessWidget {
  // ── Controllers ──────────────────────────────────────────────────────────
  final TextEditingController designationController;
  final TextEditingController departmentController;
  final TextEditingController officePhoneCodeController;
  final TextEditingController officeNumberController;
  final TextEditingController mobilePhoneCodeController;
  final TextEditingController mobileNumberController;
  final TextEditingController websiteController;
  final TextEditingController dateFormatController;

  // ── Validation guard ─────────────────────────────────────────────────────
  /// Return `true` to skip all validation (i.e. "same as sign-up" is checked).
  final bool Function()? skipValidation;

  // ── State callbacks ───────────────────────────────────────────────────────
  /// Called when a phone-code or date-format value changes so the parent
  /// can call setState if needed.
  final VoidCallback? onChanged;

  const ContactDetailsSection({
    super.key,
    required this.designationController,
    required this.departmentController,
    required this.officePhoneCodeController,
    required this.officeNumberController,
    required this.mobilePhoneCodeController,
    required this.mobileNumberController,
    required this.websiteController,
    required this.dateFormatController,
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
              'Contact Details',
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
    return _buildCard(
      child: StatefulBuilder(
        builder: (context, setCardState) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Row 1: Designation & Department ───────────────────────────
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: RoundedTextField(
                      controller: designationController,
                      label: 'Designation',
                      hint: 'Designation',
                      isRequired: true,
                      validator: (v) {
                        if (_shouldSkipValidation()) return null;
                        return Validators.required(v, field: 'Designation');
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: RoundedTextField(
                      controller: departmentController,
                      label: 'Department',
                      hint: 'Department',
                      isRequired: true,
                      validator: (v) {
                        if (_shouldSkipValidation()) return null;
                        return Validators.required(v, field: 'Department');
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ── Row 2: Office Number & Mobile Number ───────────────────────
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: RoundedTextField(
                      controller: officeNumberController,
                      label: 'Office Number',
                      hint: 'Office number',
                      keyboardType: TextInputType.phone,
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
                        value: officePhoneCodeController.text.isNotEmpty
                            ? officePhoneCodeController.text
                            : null,
                        isPrefix: true,
                        padding: const EdgeInsets.only(
                          left: 10,
                          right: 4,
                          top: 2,
                          bottom: 2,
                        ),
                        onChanged: (value) {
                          officePhoneCodeController.text = value ?? '';
                          onChanged?.call();
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: RoundedTextField(
                      controller: mobileNumberController,
                      label: 'Mobile Number',
                      hint: 'Mobile number',
                      isRequired: true,
                      keyboardType: TextInputType.phone,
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
                        value: mobilePhoneCodeController.text.isNotEmpty
                            ? mobilePhoneCodeController.text
                            : null,
                        isPrefix: true,
                        padding: const EdgeInsets.only(
                          left: 10,
                          right: 4,
                          top: 2,
                          bottom: 2,
                        ),
                        onChanged: (value) {
                          mobilePhoneCodeController.text = value ?? '';
                          onChanged?.call();
                        },
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ── Row 3: Company Website & Default Date Format ───────────────
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Tooltip(
                      message: websiteController.text.trim(),
                      triggerMode: TooltipTriggerMode.longPress,
                      showDuration: const Duration(seconds: 3),
                      child: RoundedTextField(
                        controller: websiteController,
                        label: 'Company Website',
                        hint: 'Enter website URL',
                        isRequired: true,
                        keyboardType: TextInputType.url,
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
                        child: RoundedTextField(
                          controller: dateFormatController,
                          label: 'Default Date Format',
                          hint: AppDateUtils.defaultFormatString,
                          readOnly: true,
                          suffix: const Padding(
                            padding: EdgeInsets.only(right: 10),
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
      ),
    );
  }
}
