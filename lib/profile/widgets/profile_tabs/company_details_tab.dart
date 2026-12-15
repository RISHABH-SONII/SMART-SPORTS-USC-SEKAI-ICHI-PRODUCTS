import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/auth/providers/auth_provider.dart';
import 'package:smart_sports/core/providers/company_details_provider.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/profile/widgets/profile_tabs/sub_widgets/profile_company_address_section.dart';
import 'package:smart_sports/profile/widgets/profile_tabs/sub_widgets/profile_contact_details_section.dart';
import 'package:smart_sports/shared/widgets/form/registeration_card_forms/same_as_signup_checkbox.dart';
import 'package:smart_sports/shared/widgets/snack_bar_utils.dart';
import 'package:smart_sports/core/utils/app_date_utils.dart';
import 'package:smart_sports/core/widgets/loading_widget.dart';

class CompanyDetailsTab extends ConsumerStatefulWidget {
  final Color roleColor;
  final bool isMobile;
  final bool isEditMode;

  const CompanyDetailsTab({
    super.key,
    required this.roleColor,
    required this.isMobile,
    this.isEditMode = true,
  });

  @override
  ConsumerState<CompanyDetailsTab> createState() => _CompanyDetailsTabState();
}

class _CompanyDetailsTabState extends ConsumerState<CompanyDetailsTab> {
  final _formKey = GlobalKey<FormState>();
  final _noOfUsersController = TextEditingController();

  // Address
  bool _addressSameAsSignup = true;
  final _addressLine1Controller = TextEditingController();
  final _addressLine2Controller = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _zipController = TextEditingController();
  final _countryController = TextEditingController();

  // Contact details
  bool _contactSameAsSignup = true;
  final _designationController = TextEditingController();
  final _departmentController = TextEditingController();
  final _officePhoneCodeController = TextEditingController();
  final _officePhoneController = TextEditingController();
  final _mobilePhoneCodeController = TextEditingController();
  final _mobilePhoneController = TextEditingController();
  final _websiteController = TextEditingController();
  final _dateFormatController = TextEditingController();

  // Doc-listed fields (commented out as not present in current GET/UPDATE API)
  // final _companyNameController = TextEditingController();
  // final _registrationNumberController = TextEditingController();
  // final _taxIdController = TextEditingController();

  bool _hasPopulated = false;
  bool _isPopulating = false;
  bool _isSaving = false;
  Timer? _autosaveDebounce;

  int? _companyDetailsId;
  int? _addressId;
  String _timeZone = '';

  @override
  void initState() {
    super.initState();
    _noOfUsersController.addListener(_scheduleAutoSave);
    _addressLine1Controller.addListener(_scheduleAutoSave);
    _addressLine2Controller.addListener(_scheduleAutoSave);
    _cityController.addListener(_scheduleAutoSave);
    _stateController.addListener(_scheduleAutoSave);
    _zipController.addListener(_scheduleAutoSave);
    _countryController.addListener(_scheduleAutoSave);
    _designationController.addListener(_scheduleAutoSave);
    _departmentController.addListener(_scheduleAutoSave);
    _officePhoneCodeController.addListener(_scheduleAutoSave);
    _officePhoneController.addListener(_scheduleAutoSave);
    _mobilePhoneCodeController.addListener(_scheduleAutoSave);
    _mobilePhoneController.addListener(_scheduleAutoSave);
    _websiteController.addListener(_scheduleAutoSave);
    _dateFormatController.addListener(_scheduleAutoSave);
  }

  @override
  void dispose() {
    _autosaveDebounce?.cancel();
    _noOfUsersController.removeListener(_scheduleAutoSave);
    _addressLine1Controller.removeListener(_scheduleAutoSave);
    _addressLine2Controller.removeListener(_scheduleAutoSave);
    _cityController.removeListener(_scheduleAutoSave);
    _stateController.removeListener(_scheduleAutoSave);
    _zipController.removeListener(_scheduleAutoSave);
    _countryController.removeListener(_scheduleAutoSave);
    _designationController.removeListener(_scheduleAutoSave);
    _departmentController.removeListener(_scheduleAutoSave);
    _officePhoneCodeController.removeListener(_scheduleAutoSave);
    _officePhoneController.removeListener(_scheduleAutoSave);
    _mobilePhoneCodeController.removeListener(_scheduleAutoSave);
    _mobilePhoneController.removeListener(_scheduleAutoSave);
    _websiteController.removeListener(_scheduleAutoSave);
    _dateFormatController.removeListener(_scheduleAutoSave);

    _noOfUsersController.dispose();
    _addressLine1Controller.dispose();
    _addressLine2Controller.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _zipController.dispose();
    _countryController.dispose();
    _designationController.dispose();
    _departmentController.dispose();
    _officePhoneCodeController.dispose();
    _officePhoneController.dispose();
    _mobilePhoneCodeController.dispose();
    _mobilePhoneController.dispose();
    _websiteController.dispose();
    _dateFormatController.dispose();
    // _companyNameController.dispose();
    // _registrationNumberController.dispose();
    // _taxIdController.dispose();
    super.dispose();
  }

  void _scheduleAutoSave() {
    if (!_hasPopulated || _isPopulating || !widget.isEditMode || _isSaving) return;
    _autosaveDebounce?.cancel();
    _autosaveDebounce = Timer(const Duration(milliseconds: 1500), _saveCompanyDetails);
  }

  Future<void> _saveCompanyDetails() async {
    if (!mounted || !widget.isEditMode || _isSaving) return;

    final isFormValid = _formKey.currentState?.validate() ?? true;

    bool isAddressSectionInvalid = false;
    if (!_addressSameAsSignup) {
      if (_addressLine1Controller.text.trim().isEmpty ||
          _cityController.text.trim().isEmpty ||
          _zipController.text.trim().isEmpty) {
        isAddressSectionInvalid = true;
      }
    }

    bool isContactSectionInvalid = false;
    if (!_contactSameAsSignup) {
      if (_mobilePhoneController.text.trim().isEmpty ||
          _websiteController.text.trim().isEmpty) {
        isContactSectionInvalid = true;
      }
    }

    if (!isFormValid || isAddressSectionInvalid || isContactSectionInvalid) {
      if (mounted) {
        _formKey.currentState?.validate();
        SnackBarUtils.showWarning(
          context,
          message: 'Please fill all the required details',
        );
      }
      return;
    }

    _isSaving = true;
    try {
      final authService = ref.read(authServiceProvider);

      final addressMap = <String, dynamic>{
        if (_addressId != null) 'id': _addressId,
        'zip_code': _zipController.text.trim(),
        'city': _cityController.text.trim(),
        'state': _stateController.text.trim(),
        'country': _countryController.text.trim(),
        'time_zone': _timeZone.isNotEmpty ? _timeZone : 'Asia/Calcutta',
        'address_line_1': _addressLine1Controller.text.trim(),
        'address_line_2': _addressLine2Controller.text.trim().isNotEmpty
            ? _addressLine2Controller.text.trim()
            : null,
        'address_line_3': null,
        'is_address_is_same_as_user': _addressSameAsSignup ? 1 : 0,
      };

      final companyDetailsMap = <String, dynamic>{
        if (_companyDetailsId != null) 'id': _companyDetailsId,
        'designation': _designationController.text.trim().isNotEmpty
            ? _designationController.text.trim()
            : null,
        'department': _departmentController.text.trim().isNotEmpty
            ? _departmentController.text.trim()
            : null,
        'office_phone_ext': _officePhoneCodeController.text.trim().isNotEmpty
            ? _officePhoneCodeController.text.trim()
            : null,
        'office_phone': _officePhoneController.text.trim().isNotEmpty
            ? _officePhoneController.text.trim()
            : null,
        'mobile_phone_ext': _mobilePhoneCodeController.text.trim().isNotEmpty
            ? _mobilePhoneCodeController.text.trim()
            : null,
        'mobile_phone': _mobilePhoneController.text.trim().isNotEmpty
            ? _mobilePhoneController.text.trim()
            : null,
        'fax_code_ext': null,
        'fax_number': null,
        'company_website': _websiteController.text.trim().isNotEmpty
            ? _websiteController.text.trim()
            : null,
        'is_contact_details_is_same_user': _contactSameAsSignup ? 1 : 0,
        'is_address_is_same_as_user': _addressSameAsSignup ? 1 : 0,
        'address': [addressMap],
      };

      final body = <String, dynamic>{
        'no_of_users': int.tryParse(_noOfUsersController.text.trim()) ?? 1,
        'company_details': companyDetailsMap,
      };

      final success = await authService.saveCompanyDetails(body);
      if (mounted) {
        if (success) {
          SnackBarUtils.showSuccess(
            context,
            message: 'Company details updated successfully',
          );
        } else {
          SnackBarUtils.showError(
            context,
            message: 'Failed to update company details',
          );
        }
      }
    } catch (e) {
      debugPrint('Error auto-saving company details: $e');
      if (mounted) {
        SnackBarUtils.showError(
          context,
          message: 'Failed to update: ${e.toString()}',
        );
      }
    } finally {
      if (mounted) {
        _isSaving = false;
      }
    }
  }

  int? _intOrNull(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }

  String _string(dynamic v) => v == null ? '' : v.toString();

  bool _boolFromInt(dynamic v, {bool defaultValue = true}) {
    final i = _intOrNull(v);
    if (i == null) return defaultValue;
    return i == 1;
  }

  void _populateFromApi(Map<String, dynamic> rawData) {
    if (_hasPopulated) return;
    _isPopulating = true;

    final rootData = (rawData['data'] is Map)
        ? Map<String, dynamic>.from(rawData['data'] as Map)
        : rawData;

    final noOfUsers = rootData['no_of_users'] ?? rawData['no_of_users'];
    _noOfUsersController.text = _string(noOfUsers);

    final companyDetails = (rootData['company_details'] is Map)
        ? Map<String, dynamic>.from(rootData['company_details'] as Map)
        : ((rawData['company_details'] is Map)
              ? Map<String, dynamic>.from(rawData['company_details'] as Map)
              : rootData);

    _companyDetailsId = _intOrNull(companyDetails['id']);

    final rawAddress = companyDetails['address'] ?? rootData['address'];
    final Map<String, dynamic> address = (rawAddress is List &&
            rawAddress.isNotEmpty &&
            rawAddress.first is Map)
        ? Map<String, dynamic>.from(rawAddress.first as Map)
        : ((rawAddress is Map)
            ? Map<String, dynamic>.from(rawAddress)
            : companyDetails);

    _addressId = _intOrNull(address['id']);
    _timeZone = _string(address['time_zone']);

    _addressSameAsSignup = _boolFromInt(
      address['is_address_is_same_as_user'] ??
          address['is_address_same_as_user'] ??
          companyDetails['is_address_is_same_as_user'] ??
          companyDetails['is_address_same_as_user'] ??
          rootData['is_address_is_same_as_user'],
      defaultValue: true,
    );

    _contactSameAsSignup = _boolFromInt(
      companyDetails['is_contact_details_is_same_user'] ??
          companyDetails['is_contact_same_as_user'] ??
          rootData['is_contact_details_is_same_user'] ??
          rootData['is_contact_same_as_user'],
      defaultValue: true,
    );

    _addressLine1Controller.text = _string(
      address['address_line_1'] ?? address['address_line1'],
    );
    _addressLine2Controller.text = _string(
      address['address_line_2'] ?? address['address_line2'],
    );
    _cityController.text = _string(address['city']);
    _stateController.text = _string(address['state']);
    _zipController.text = _string(address['zip_code'] ?? address['zipcode']);
    _countryController.text = _string(address['country']);

    _designationController.text = _string(companyDetails['designation']);
    _departmentController.text = _string(companyDetails['department']);
    _officePhoneCodeController.text = _string(
      companyDetails['office_phone_ext'] ?? companyDetails['office_code'],
    );
    _officePhoneController.text = _string(companyDetails['office_phone']);
    _mobilePhoneCodeController.text = _string(
      companyDetails['mobile_phone_ext'] ?? companyDetails['mobile_code'],
    );
    _mobilePhoneController.text = _string(companyDetails['mobile_phone']);
    _websiteController.text = _string(
      companyDetails['company_website'] ?? companyDetails['website'],
    );
    final loadedDateFormat = _string(companyDetails['date_format']);
    _dateFormatController.text = loadedDateFormat.isNotEmpty
        ? loadedDateFormat
        : AppDateUtils.defaultFormatString;

    _hasPopulated = true;
    _isPopulating = false;
  }

  @override
  Widget build(BuildContext context) {
    final asyncData = ref.watch(companyDetailsProvider);
    return asyncData.when(
      loading: () => const Center(
        child: ThemeRotatingLoader(size: 48, strokeWidth: 4.5),
      ),
      error: (e, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Failed to load company details'),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => ref.invalidate(companyDetailsProvider),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
      data: (data) {
        _populateFromApi(data);
        return SafeArea(
          top: false,
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                _buildNumberOfUsersSection(),
                const SizedBox(height: 16),
                SameAsSignupCheckbox(
                  label: 'Company Address Is Same As Sign Up Address',
                  value: _addressSameAsSignup,
                  onChanged: (v) {
                    if (widget.isEditMode) {
                      setState(() => _addressSameAsSignup = v);
                      if (!v) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) {
                            _formKey.currentState?.validate();
                            if (_addressLine1Controller.text.trim().isEmpty ||
                                _cityController.text.trim().isEmpty ||
                                _zipController.text.trim().isEmpty) {
                              SnackBarUtils.showWarning(
                                context,
                                message: 'Please fill all the required details',
                              );
                            }
                          }
                        });
                      } else {
                        _scheduleAutoSave();
                      }
                    }
                  },
                ),
                if (!_addressSameAsSignup) ...[
                  const SizedBox(height: 12),
                  ProfileCompanyAddressSection(
                    address1Controller: _addressLine1Controller,
                    address2Controller: _addressLine2Controller,
                    cityController: _cityController,
                    stateController: _stateController,
                    countryController: _countryController,
                    zipController: _zipController,
                    showTimeZone: false,
                    showSectionHeader: false,
                    skipValidation: () => _addressSameAsSignup,
                    onChanged: _scheduleAutoSave,
                  ),
                ],
                const SizedBox(height: 16),
                SameAsSignupCheckbox(
                  label: 'Contact Details Are Same As Sign Up Contact Details',
                  value: _contactSameAsSignup,
                  onChanged: (v) {
                    if (widget.isEditMode) {
                      setState(() => _contactSameAsSignup = v);
                      if (!v) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) {
                            _formKey.currentState?.validate();
                            if (_mobilePhoneController.text.trim().isEmpty ||
                                _websiteController.text.trim().isEmpty) {
                              SnackBarUtils.showWarning(
                                context,
                                message: 'Please fill all the required details',
                              );
                            }
                          }
                        });
                      } else {
                        _scheduleAutoSave();
                      }
                    }
                  },
                ),
                if (!_contactSameAsSignup) ...[
                  const SizedBox(height: 12),
                  ProfileContactDetailsSection(
                    designationController: _designationController,
                    departmentController: _departmentController,
                    officePhoneCodeController: _officePhoneCodeController,
                    officeNumberController: _officePhoneController,
                    mobilePhoneCodeController: _mobilePhoneCodeController,
                    mobileNumberController: _mobilePhoneController,
                    websiteController: _websiteController,
                    dateFormatController: _dateFormatController,
                    showSectionHeader: false,
                    skipValidation: () => _contactSameAsSignup,
                    onChanged: _scheduleAutoSave,
                  ),
                ],
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
        );
      },
    );
  }

  Widget _buildNumberOfUsersSection() {
    return FormField<String>(
      initialValue: _noOfUsersController.text,
      validator: (v) {
        final val = _noOfUsersController.text;
        if (val.trim().isEmpty) {
          return 'Please enter number of users';
        }
        final n = int.tryParse(val.trim());
        if (n == null || n < 1) return 'Please enter at least 1';
        return null;
      },
      autovalidateMode: AutovalidateMode.onUserInteraction,
      builder: (fieldState) {
        final hasError = fieldState.hasError;
        final errorText = fieldState.errorText;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                gradient: AppTheme.selectionGradient,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white, width: 1.0),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Number Of Users',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: hasError ? Border.all(color: Colors.red, width: 1.0) : null,
                    ),
                    child: widget.isEditMode
                        ? TextFormField(
                            controller: _noOfUsersController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            onChanged: (val) {
                              fieldState.didChange(val);
                            },
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                            decoration: InputDecoration(
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                              hintText: 'Enter number of users',
                              hintStyle: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                                color: Colors.grey.shade400,
                              ),
                              errorStyle: const TextStyle(height: 0, fontSize: 0),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              disabledBorder: InputBorder.none,
                              errorBorder: InputBorder.none,
                              focusedErrorBorder: InputBorder.none,
                            ),
                          )
                        : Text(
                            _noOfUsersController.text.isEmpty
                                ? '0'
                                : _noOfUsersController.text,
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                  ),
                  if (hasError && errorText != null && errorText.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.only(left: 2),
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
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '(You Will Be Allowed To Add Users From Your Admin Panel After Subscription.)',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11,
                color: Colors.red[700],
                fontWeight: FontWeight.w500,
                height: 1.3,
              ),
            ),
          ],
        );
      },
    );
  }
}
