import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/auth/screens/membership_plans/common_membership_plan.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/shared/widgets/form/registeration_card_forms/company_address_section.dart';
import 'package:smart_sports/shared/widgets/form/registeration_card_forms/contact_details_section.dart';
import 'package:smart_sports/shared/widgets/form/registeration_card_forms/same_as_signup_checkbox.dart';
import 'package:flutter/services.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:smart_sports/shared/widgets/form/rounded_text_field.dart';

import '../../../../core/constants/registration_constants.dart';
import '../../../../core/exceptions/api_exception.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/payment_settings_service.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/utils/app_date_utils.dart';
import '../../../../core/utils/validators.dart';
import '../../../controllers/registration_controller.dart';
import '../../../providers/auth_provider.dart';
import '../../../repository/auth_repository.dart';
import '../../../utils/card_formatters.dart';
import '../../../utils/signup_details_helper.dart';
import '../widgets/standard_income_payment_gateway_dialog.dart';

class CorporateRegistrationPage extends ConsumerStatefulWidget {
  final bool isNested;
  final RegistrationController? controller;

  const CorporateRegistrationPage({super.key, this.isNested = false, this.controller});

  @override
  ConsumerState<CorporateRegistrationPage> createState() =>
      _CorporateRegistrationPageState();
}

class _CorporateRegistrationPageState extends ConsumerState<CorporateRegistrationPage> {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  final AuthRepository _authRepository = AuthRepository();
  bool _isLoading = false;
  void _setLoading(bool val) {
    if (!mounted) return;
    setState(() {
      _isLoading = val;
    });
    if (widget.isNested) {
      widget.controller?.isLoading.value = val;
    }
  }

  bool _validationAttempted = false;

  // Invoice Options
  String _selectedInvoiceOption = 'Employees Pay By Themselves';

  // Family Members (checkbox: checked = allowed)
  bool _isAllowedFamilyMembers = true;

  // Address Options
  bool _companyAddressSameAsSignup = true;
  bool _contactDetailsSameAsSignup = true;

  // Validation error messages shown below sections (cleared when user edits)
  String? _addressSectionError;
  String? _contactSectionError;

  // Company Address Controllers
  final _address1Controller = TextEditingController();
  final _address2Controller = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _zipController = TextEditingController();
  final _countryController = TextEditingController();

  // Company Address time zone (required when company address != signup)
  List<TimeZoneItem> _timeZones = [];
  TimeZoneItem? _selectedTimeZone;
  bool _timeZonesLoading = false;

  // Company Name Controller
  final _companyNameController = TextEditingController();

  // HR Manager Controllers
  final _hrFirstNameController = TextEditingController();
  final _hrLastNameController = TextEditingController();
  final _hrMailIdController = TextEditingController();

  // Contact Details Controllers
  final _designationController = TextEditingController();
  final _departmentController = TextEditingController();
  final _officePhoneCodeController = TextEditingController();
  final _officeNumberController = TextEditingController();
  final _mobilePhoneCodeController = TextEditingController();
  final _mobileNumberController = TextEditingController();
  final _websiteController = TextEditingController();
  final _dateFormatController = TextEditingController(text: AppDateUtils.defaultFormatString);

  // Stripe PaymentSheet state
  bool _isLoadingStripeSheet = false;
  bool _stripeCardCollected = false;
  // ignore: unused_field
  String? _stripePaymentMethodId;
  // ignore: unused_field
  String? _stripeCustomerId;

  final StorageService _storageService = StorageService();

  @override
  void initState() {
    super.initState();
    if (widget.isNested) {
      widget.controller?.onSubmit = _submitCorporateRegistration;
      widget.controller?.isLoading.value = _isLoading;
    }
    _countryController.addListener(_onCountryChanged);
    _loadTimeZones();
    _addDraftListeners();
    _loadDraftData();
  }

  Future<void> _saveDraft(String key, String value) async {
    await _storageService.saveString(key, value);
  }

  void _addDraftListeners() {
    _companyNameController.addListener(
      () => _saveDraft('corp_company_name', _companyNameController.text),
    );
    _hrFirstNameController.addListener(
      () => _saveDraft('corp_hr_first_name', _hrFirstNameController.text),
    );
    _hrLastNameController.addListener(
      () => _saveDraft('corp_hr_last_name', _hrLastNameController.text),
    );
    _hrMailIdController.addListener(
      () => _saveDraft('corp_hr_email', _hrMailIdController.text),
    );
    _address1Controller.addListener(
      () => _saveDraft('corp_addr1', _address1Controller.text),
    );
    _address2Controller.addListener(
      () => _saveDraft('corp_addr2', _address2Controller.text),
    );
    _cityController.addListener(() => _saveDraft('corp_city', _cityController.text));
    _stateController.addListener(() => _saveDraft('corp_state', _stateController.text));
    _zipController.addListener(() => _saveDraft('corp_zip', _zipController.text));
    _countryController.addListener(
      () => _saveDraft('corp_country', _countryController.text),
    );
    _designationController.addListener(
      () => _saveDraft('corp_designation', _designationController.text),
    );
    _departmentController.addListener(
      () => _saveDraft('corp_department', _departmentController.text),
    );
    _officeNumberController.addListener(
      () => _saveDraft('corp_office_num', _officeNumberController.text),
    );
    _mobileNumberController.addListener(
      () => _saveDraft('corp_mobile_num', _mobileNumberController.text),
    );
    _websiteController.addListener(
      () => _saveDraft('corp_website', _websiteController.text),
    );
    _dateFormatController.addListener(
      () => _saveDraft('corp_date_format', _dateFormatController.text),
    );
  }

  Future<void> _loadDraftData() async {
    final comp = await _storageService.getString('corp_company_name');
    if (comp != null && comp.isNotEmpty && _companyNameController.text.isEmpty)
      _companyNameController.text = comp;

    final hrF = await _storageService.getString('corp_hr_first_name');
    if (hrF != null && hrF.isNotEmpty && _hrFirstNameController.text.isEmpty)
      _hrFirstNameController.text = hrF;

    final hrL = await _storageService.getString('corp_hr_last_name');
    if (hrL != null && hrL.isNotEmpty && _hrLastNameController.text.isEmpty)
      _hrLastNameController.text = hrL;

    final hrE = await _storageService.getString('corp_hr_email');
    if (hrE != null && hrE.isNotEmpty && _hrMailIdController.text.isEmpty)
      _hrMailIdController.text = hrE;

    final a1 = await _storageService.getString('corp_addr1');
    if (a1 != null && a1.isNotEmpty && _address1Controller.text.isEmpty)
      _address1Controller.text = a1;

    final a2 = await _storageService.getString('corp_addr2');
    if (a2 != null && a2.isNotEmpty && _address2Controller.text.isEmpty)
      _address2Controller.text = a2;

    final ct = await _storageService.getString('corp_city');
    if (ct != null && ct.isNotEmpty && _cityController.text.isEmpty)
      _cityController.text = ct;

    final st = await _storageService.getString('corp_state');
    if (st != null && st.isNotEmpty && _stateController.text.isEmpty)
      _stateController.text = st;

    final zp = await _storageService.getString('corp_zip');
    if (zp != null && zp.isNotEmpty && _zipController.text.isEmpty)
      _zipController.text = zp;

    final cn = await _storageService.getString('corp_country');
    if (cn != null && cn.isNotEmpty && _countryController.text.isEmpty)
      _countryController.text = cn;

    final des = await _storageService.getString('corp_designation');
    if (des != null && des.isNotEmpty && _designationController.text.isEmpty)
      _designationController.text = des;

    final dep = await _storageService.getString('corp_department');
    if (dep != null && dep.isNotEmpty && _departmentController.text.isEmpty)
      _departmentController.text = dep;

    final offN = await _storageService.getString('corp_office_num');
    if (offN != null && offN.isNotEmpty && _officeNumberController.text.isEmpty)
      _officeNumberController.text = offN;

    final mobN = await _storageService.getString('corp_mobile_num');
    if (mobN != null && mobN.isNotEmpty && _mobileNumberController.text.isEmpty)
      _mobileNumberController.text = mobN;

    final web = await _storageService.getString('corp_website');
    if (web != null && web.isNotEmpty && _websiteController.text.isEmpty)
      _websiteController.text = web;

    final dFmt = await _storageService.getString('corp_date_format');
    if (dFmt != null && dFmt.isNotEmpty) {
      _dateFormatController.text = dFmt;
    } else {
      try {
        final initialFmt = await AppDateUtils.getInitialDateFormat(ref);
        if (mounted && initialFmt.isNotEmpty) {
          _dateFormatController.text = initialFmt;
        }
      } catch (_) {}
    }

    if (!_companyAddressSameAsSignup) {
      await _prefillAddressFromSignup();
    }
    if (!_contactDetailsSameAsSignup) {
      await _prefillContactFromSignup();
    }
  }

  Future<void> _prefillAddressFromSignup() async {
    final addr = await SignupDetailsHelper.getSignupAddress(ref);
    if (!mounted) return;
    setState(() {
      if (_address1Controller.text.trim().isEmpty && addr['addressLine1']!.isNotEmpty) {
        _address1Controller.text = addr['addressLine1']!;
      }
      if (_address2Controller.text.trim().isEmpty && addr['addressLine2']!.isNotEmpty) {
        _address2Controller.text = addr['addressLine2']!;
      }
      if (_cityController.text.trim().isEmpty && addr['city']!.isNotEmpty) {
        _cityController.text = addr['city']!;
      }
      if (_stateController.text.trim().isEmpty && addr['state']!.isNotEmpty) {
        _stateController.text = addr['state']!;
      }
      if (_zipController.text.trim().isEmpty && addr['zipCode']!.isNotEmpty) {
        _zipController.text = addr['zipCode']!;
      }
      if (_countryController.text.trim().isEmpty && addr['country']!.isNotEmpty) {
        _countryController.text = addr['country']!;
        _onCountryChanged();
      }
      final tz = addr['timeZone'];
      if (_selectedTimeZone == null && tz != null && tz.isNotEmpty && _timeZones.isNotEmpty) {
        _selectedTimeZone = _timeZones.cast<TimeZoneItem?>().firstWhere(
          (t) => t?.timeZone.toLowerCase() == tz.toLowerCase(),
          orElse: () => null,
        );
      }
    });
  }

  Future<void> _prefillContactFromSignup() async {
    final contact = await SignupDetailsHelper.getSignupContact(ref);
    if (!mounted) return;
    setState(() {
      if (_officePhoneCodeController.text.trim().isEmpty && contact['officePhoneExt']!.isNotEmpty) {
        _officePhoneCodeController.text = contact['officePhoneExt']!;
      }
      if (_officeNumberController.text.trim().isEmpty && contact['officePhone']!.isNotEmpty) {
        _officeNumberController.text = contact['officePhone']!;
      }
      if (_mobilePhoneCodeController.text.trim().isEmpty && contact['mobilePhoneExt']!.isNotEmpty) {
        _mobilePhoneCodeController.text = contact['mobilePhoneExt']!;
      }
      if (_mobileNumberController.text.trim().isEmpty && contact['mobilePhone']!.isNotEmpty) {
        _mobileNumberController.text = contact['mobilePhone']!;
      }
      if (_websiteController.text.trim().isEmpty && contact['companyWebsite']!.isNotEmpty) {
        _websiteController.text = contact['companyWebsite']!;
      }
      if ((_dateFormatController.text.trim().isEmpty ||
              _dateFormatController.text == AppDateUtils.defaultFormatString) &&
          contact['defaultDateFormat']!.isNotEmpty) {
        _dateFormatController.text = contact['defaultDateFormat']!;
      }
      if (_designationController.text.trim().isEmpty && contact['designation']!.isNotEmpty) {
        _designationController.text = contact['designation']!;
      }
      if (_departmentController.text.trim().isEmpty && contact['department']!.isNotEmpty) {
        _departmentController.text = contact['department']!;
      }
    });
  }

  /// Country name -> time_zone identifier for reliable auto-selection (API time_zone values).

  void _onCountryChanged() {
    if (_timeZones.isEmpty) return;
    final country = _countryController.text.trim();
    if (country.isEmpty) {
      if (mounted) setState(() => _selectedTimeZone = null);
      return;
    }
    TimeZoneItem? match;
    String? tzId = RegistrationConstants.countryToTimeZone[country];
    if (tzId == null) {
      final lower = country.toLowerCase();
      for (final e in RegistrationConstants.countryToTimeZone.entries) {
        if (e.key.toLowerCase() == lower) {
          tzId = e.value;
          break;
        }
      }
    }
    if (tzId != null) {
      for (final tz in _timeZones) {
        if (tz.timeZone == tzId) {
          match = tz;
          break;
        }
      }
    }
    if (match == null) {
      final lower = country.toLowerCase();
      for (final tz in _timeZones) {
        if (tz.displayName.toLowerCase().contains(lower)) {
          match = tz;
          break;
        }
      }
    }
    if (match == null && _timeZones.isNotEmpty) {
      match = _timeZones.first;
    }
    if (mounted) setState(() => _selectedTimeZone = match);
  }

  @override
  void dispose() {
    _countryController.removeListener(_onCountryChanged);
    _companyNameController.dispose();
    _hrFirstNameController.dispose();
    _hrLastNameController.dispose();
    _hrMailIdController.dispose();
    _address1Controller.dispose();
    _address2Controller.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _zipController.dispose();
    _countryController.dispose();
    _designationController.dispose();
    _departmentController.dispose();
    _officePhoneCodeController.dispose();
    _officeNumberController.dispose();
    _mobilePhoneCodeController.dispose();
    _mobileNumberController.dispose();
    _websiteController.dispose();
    _dateFormatController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(CorporateRegistrationPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isNested && widget.controller != null) {
      widget.controller?.onSubmit = _submitCorporateRegistration;
      widget.controller?.isLoading.value = _isLoading;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isNested && widget.controller != null) {
      widget.controller?.onSubmit = _submitCorporateRegistration;
      widget.controller?.isLoading.value = _isLoading;
    }
    final formBody = Column(
      children: [
        const SizedBox(height: 16),

        // Company Details Card (Master card containing address & contact details inside)
        _buildCompanyDetailsCard(),
        const SizedBox(height: 16),

        if (!widget.isNested) ...[
          const SizedBox(height: 32),
          _buildBottomNavigation(),
          const SizedBox(height: 20),
        ],
      ],
    );

    final formWidget = Form(
      key: _formKey,
      autovalidateMode: _validationAttempted
          ? AutovalidateMode.onUserInteraction
          : AutovalidateMode.disabled,
      child: widget.isNested
          ? formBody
          : SingleChildScrollView(controller: _scrollController, child: formBody),
    );

    if (widget.isNested) {
      return formWidget;
    }

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _formKey.currentState?.reset();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: const Color(0xFF059669),
          elevation: 2,
          shadowColor: Colors.black26,
          leading: Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          title: const Text(
            'Corporate Registration',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          centerTitle: true,
        ),
        body: formWidget,
      ),
    );
  }

  Widget _buildSubRadioOption(
    String title,
    String groupValue,
    Function(String?) onChanged,
  ) {
    final isSelected = groupValue == title;
    return InkWell(
      onTap: () => onChanged(title),
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? const Color(0xFF1B263B) : const Color(0xFF64748B),
                  width: 1.8,
                ),
              ),
              child: isSelected
                  ? Center(
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFF1B263B),
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1B263B),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompanyDetailsCard() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(12, 14, 12, 0),
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: AppTheme.selectionGradient,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white, width: 1.0),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(8, 24, 8, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),

              // Company Name with Box Shadow
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: RoundedTextField(
                  controller: _companyNameController,
                  hint: 'Company Name',
                  isRequired: true,
                  validator: (v) => Validators.required(v, field: 'Company Name'),
                ),
              ),
              const SizedBox(height: 14),

              // HR Manager Details
              const Padding(
                padding: EdgeInsets.only(left: 4, bottom: 6),
                child: Text(
                  'HR Manager Details',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1B263B),
                  ),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: RoundedTextField(
                      controller: _hrFirstNameController,
                      label: 'First Name',
                      hint: 'First Name',
                      isRequired: true,
                      validator: (v) => Validators.required(v, field: 'HR First Name'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: RoundedTextField(
                      controller: _hrLastNameController,
                      label: 'Last Name',
                      hint: 'Last Name',
                      isRequired: true,
                      validator: (v) => Validators.required(v, field: 'HR Last Name'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: RoundedTextField(
                      controller: _hrMailIdController,
                      label: 'Mail ID',
                      hint: 'Mail ID',
                      keyboardType: TextInputType.emailAddress,
                      isRequired: true,
                      validator: Validators.email,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Invoice Sub-Card
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 10),
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white, width: 1.0),
                    ),
                    padding: const EdgeInsets.fromLTRB(10, 16, 10, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildSubRadioOption(
                            'Employees Pay By Themselves',
                            _selectedInvoiceOption,
                            (value) => setState(() => _selectedInvoiceOption = value!),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildSubRadioOption(
                            'Company Pays for all employees',
                            _selectedInvoiceOption,
                            (value) {
                              if (value != null) {
                                setState(() => _selectedInvoiceOption = value);
                                if (value == 'Company Pays for all employees' && !_stripeCardCollected) {
                                  _collectStripeCardDetails();
                                }
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 12,
                    top: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        gradient: AppTheme.collapseArrowGradient,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.white, width: 1.0),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Text(
                        'Invoice',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.onboardingActiveNavy,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (_selectedInvoiceOption == 'Company Pays for all employees') ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _stripeCardCollected ? AppTheme.onboardingActiveNavy : Colors.white,
                      width: 1.0,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: _stripeCardCollected ? const Color(0xFFF1F5F9) : Colors.blue.shade50,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _stripeCardCollected ? Icons.check_circle : Icons.credit_card,
                          color: AppTheme.onboardingActiveNavy,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _stripeCardCollected
                                  ? 'Stripe Card Details Collected'
                                  : 'Stripe Payment Setup',
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1B263B),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _stripeCardCollected
                                  ? 'Card details attached via Stripe'
                                  : 'Collect card details via Stripe native sheet',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 11,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: _isLoadingStripeSheet ? null : _collectStripeCardDetails,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.onboardingActiveNavy,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: _isLoadingStripeSheet
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                _stripeCardCollected ? 'Change Card' : 'Enter Card',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),

              // Family Members Sub-Card
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 10),
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white, width: 1.0),
                    ),
                    padding: const EdgeInsets.fromLTRB(10, 16, 10, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildSubRadioOption(
                            'Allowed',
                            _isAllowedFamilyMembers ? 'Allowed' : 'Not Allowed',
                            (value) => setState(
                              () => _isAllowedFamilyMembers = true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildSubRadioOption(
                            'Not Allowed',
                            _isAllowedFamilyMembers ? 'Allowed' : 'Not Allowed',
                            (value) => setState(
                              () => _isAllowedFamilyMembers = false,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 12,
                    top: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        gradient: AppTheme.collapseArrowGradient,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.white, width: 1.0),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Text(
                        'Family Members',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.onboardingActiveNavy,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Standalone Company Address Checkbox Card
              _buildCheckboxCard(
                'Company Address Is Same As Sign Up Address',
                _companyAddressSameAsSignup,
                (value) async {
                  setState(() {
                    _companyAddressSameAsSignup = value;
                    _addressSectionError = null;
                  });
                  if (!value) {
                    await _prefillAddressFromSignup();
                  }
                },
              ),
              if (!_companyAddressSameAsSignup) ...[
                const SizedBox(height: 12),
                _buildCompanyAddressSection(),
                if (_addressSectionError != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 8, top: 8),
                    child: Text(
                      _addressSectionError!,
                      style: const TextStyle(
                        color: Colors.red,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 10),

              // Contact Details Checkbox Section
              _buildContactDetailsCheckboxSection(),
              if (!_contactDetailsSameAsSignup) ...[
                const SizedBox(height: 12),
                ContactDetailsSection(
                  designationController: _designationController,
                  departmentController: _departmentController,
                  officePhoneCodeController: _officePhoneCodeController,
                  officeNumberController: _officeNumberController,
                  mobilePhoneCodeController: _mobilePhoneCodeController,
                  mobileNumberController: _mobileNumberController,
                  websiteController: _websiteController,
                  dateFormatController: _dateFormatController,
                  skipValidation: () => _contactDetailsSameAsSignup,
                ),
                if (_contactSectionError != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 8, top: 8),
                    child: Text(
                      _contactSectionError!,
                      style: const TextStyle(
                        color: Colors.red,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),

        // Header Pill Badge: Company Details (Centered at top)
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 5),
              decoration: BoxDecoration(
                gradient: AppTheme.collapseArrowGradient,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white, width: 1.0),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Text(
                'Company Details',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.onboardingActiveNavy,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _collectStripeCardDetails() async {
    if (_isLoadingStripeSheet) return;
    setState(() => _isLoadingStripeSheet = true);

    try {
      // Ensure Stripe publishable key is initialized
      final paymentSettings = ref.read(paymentSettingsServiceProvider);
      if (Stripe.publishableKey.isEmpty &&
          paymentSettings.value?.stripeApiKey != null &&
          paymentSettings.value!.stripeApiKey!.isNotEmpty) {
        Stripe.publishableKey = paymentSettings.value!.stripeApiKey!;
        await Stripe.instance.applySettings();
      }

      // Step 1: Call API to initiate payment (create setup intent)
      // Endpoint: {{base_url}}/api/stripe/create-setup-intent
      final setupIntentResp = await _authRepository.createStripeSetupIntent();
      final clientSecret = setupIntentResp.clientSecret;
      final customerId = setupIntentResp.customerId;

      if (clientSecret.isEmpty) {
        throw Exception('Failed to obtain setup intent secret from server.');
      }

      if (!mounted) return;
      setState(() => _isLoadingStripeSheet = false);

      // Step 2 & 3: Open Stripe Credit Card dialogue and collect customer card details
      final paymentMethodId = await showDialog<String>(
        context: context,
        barrierDismissible: true,
        builder: (context) => StripePayDialog(clientSecret: clientSecret),
      );

      if (paymentMethodId == null || paymentMethodId.isEmpty) {
        return;
      }

      // Step 4: Call second API to send Payment Method ID along with Stripe Customer ID
      // Endpoint: {{base_url}}/api/stripe/store-payment-method
      if (!mounted) return;
      setState(() => _isLoadingStripeSheet = true);

      final storeResp = await _authRepository.storePaymentMethod(
        StripeStorePaymentMethodRequest(
          paymentMethodId: paymentMethodId,
          stripeCustomerId: customerId,
        ),
      );

      // Step 5: Backend saves Payment Method ID against customer. Update UI state.
      if (mounted) {
        setState(() {
          _stripeCardCollected = true;
          _stripePaymentMethodId = paymentMethodId;
          _stripeCustomerId = customerId;
          _isLoadingStripeSheet = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              storeResp.message.isNotEmpty
                  ? storeResp.message
                  : 'Stripe card details saved successfully!',
            ),
            backgroundColor: AppTheme.onboardingActiveNavy,
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _isLoadingStripeSheet = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Payment setup failed: ${e.message}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingStripeSheet = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to set up payment: ${e.toString().replaceAll('Exception: ', '')}',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildCheckboxCard(String label, bool value, Function(bool) onChanged) {
    return SameAsSignupCheckbox(
      label: label,
      value: value,
      onChanged: (val) => onChanged(val),
    );
  }

  Widget _buildCompanyAddressSection() {
    return CompanyAddressSection(
      address1Controller: _address1Controller,
      address2Controller: _address2Controller,
      cityController: _cityController,
      stateController: _stateController,
      countryController: _countryController,
      zipController: _zipController,
      timeZones: _timeZones,
      selectedTimeZone: _selectedTimeZone,
      timeZonesLoading: _timeZonesLoading,
      onTimeZoneSelected: (tz) => setState(() => _selectedTimeZone = tz),
      address1Validator: (v) {
        if (_companyAddressSameAsSignup) return null;
        return Validators.addressLine(v);
      },
      cityValidator: (v) {
        if (_companyAddressSameAsSignup) return null;
        return (v == null || v.trim().isEmpty) ? 'Please select city' : null;
      },
      zipValidator: (v) {
        if (_companyAddressSameAsSignup) return null;
        return Validators.zipCode(v, field: 'zip code');
      },
    );
  }

  Future<void> _loadTimeZones() async {
    if (_timeZones.isNotEmpty) return;
    setState(() => _timeZonesLoading = true);
    try {
      final list = await _authRepository.getTimeZones();
      if (mounted) {
        setState(() {
          _timeZones = list;
          _timeZonesLoading = false;
        });
        _onCountryChanged();
      }
    } catch (_) {
      if (mounted) setState(() => _timeZonesLoading = false);
    }
  }

  Widget _buildContactDetailsCheckboxSection() {
    return _buildCheckboxCard(
      'Contact Details Are Same As Sign Up Contact Details',
      _contactDetailsSameAsSignup,
      (value) async {
        setState(() {
          _contactDetailsSameAsSignup = value;
          _contactSectionError = null;
        });
        if (!value) {
          await _prefillContactFromSignup();
        }
      },
    );
  }

  Widget _buildBottomNavigation() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(25),
          topRight: Radius.circular(25),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 18),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                side: BorderSide(color: Colors.grey[300]!, width: 1.5),
                backgroundColor: Colors.grey[50],
              ),
              child: const Text(
                'Cancel',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              onPressed: _isLoading ? null : _submitCorporateRegistration,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF059669),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 18),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                elevation: 2,
                shadowColor: Colors.black26,
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Next',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward, color: Colors.white, size: 20),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  /// Validates address and contact sections when they are visible.
  /// Returns null if valid, or a user-friendly error message. Updates section errors for inline display.
  String? _validateAddressAndContact() {
    String? addressError;
    String? contactError;
    if (!_companyAddressSameAsSignup) {
      if (_address1Controller.text.trim().isEmpty) {
        addressError = 'Please enter Address line 1';
      } else if (_cityController.text.trim().isEmpty) {
        addressError = 'Please enter City';
      } else if (_stateController.text.trim().isEmpty) {
        addressError = 'Please select State';
      } else if (_zipController.text.trim().isEmpty) {
        addressError = 'Please enter Zip code';
      } else if (_countryController.text.trim().isEmpty) {
        addressError = 'Please select Country';
      } else if (_selectedTimeZone == null && _timeZones.isNotEmpty) {
        addressError = 'Please select Time zone';
      }
    }
    if (!_contactDetailsSameAsSignup) {
      final hasMobile = _mobileNumberController.text.trim().isNotEmpty;
      if (!hasMobile) {
        contactError = 'Please enter Mobile number';
      }
    }
    if (mounted) {
      setState(() {
        _addressSectionError = addressError;
        _contactSectionError = contactError;
      });
    }
    return addressError ?? contactError;
  }

  Future<void> _submitCorporateRegistration() async {
    setState(() => _validationAttempted = true);
    if (!_formKey.currentState!.validate()) return;
    if (!mounted) return;

    final addressContactError = _validateAddressAndContact();
    if (addressContactError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(addressContactError),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 4),
        ),
      );
      return;
    }

    if (!_contactDetailsSameAsSignup) {
      if (_officeNumberController.text.trim().isNotEmpty &&
          _officePhoneCodeController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select country code for Office number'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
      if (_mobileNumberController.text.trim().isNotEmpty &&
          _mobilePhoneCodeController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select country code for Mobile number'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
    }

    if (_selectedInvoiceOption == 'Company Pays for all employees' && !_stripeCardCollected) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter corporate card details via Stripe before proceeding.'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 4),
        ),
      );
      return;
    }

    // Get user ID from auth state - capture before async operations
    final currentUserId = ref.read(userIdProvider);
    if (currentUserId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sign up first'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    _setLoading(true);

    try {
      // Process phone numbers
      String? officeExt;
      if (_officePhoneCodeController.text.isNotEmpty) {
        final parts = _officePhoneCodeController.text.split('_');
        officeExt = parts.length > 1 ? parts[1] : parts[0].replaceAll('+', '');
      }
      final officePhone = _officeNumberController.text.trim();

      String? mobileExt;
      if (_mobilePhoneCodeController.text.isNotEmpty) {
        final parts = _mobilePhoneCodeController.text.split('_');
        mobileExt = parts.length > 1 ? parts[1] : parts[0].replaceAll('+', '');
      }
      final mobilePhone = _mobileNumberController.text.trim();

      // Map invoice type
      // "Company Pays for all employees" = 1, "Employees Pay By Themselves" = 0
      final invoiceType = _selectedInvoiceOption == 'Company Pays for all employees' ? 1 : 0;

      // Map family members: checkbox checked = 1 (allowed), unchecked = 0
      final isAllowedFamilyMembers = _isAllowedFamilyMembers ? 1 : 0;

      // Build request
      final request = CorporateSignupRequest(
        userId: currentUserId,
        userRole: 'corporate',
        invoiceType: invoiceType,
        isAllowedFamilyMembers: isAllowedFamilyMembers,
        isCompanyAddressSameAsSignupAddress: _companyAddressSameAsSignup ? 1 : 0,
        isContactDetailsSameAsSignupContactDetails: _contactDetailsSameAsSignup ? 1 : 0,
        employerName: _companyNameController.text.trim().isNotEmpty
            ? _companyNameController.text.trim()
            : null,
        hrFirstname: _hrFirstNameController.text.trim().isNotEmpty
            ? _hrFirstNameController.text.trim()
            : null,
        hrLastname: _hrLastNameController.text.trim().isNotEmpty
            ? _hrLastNameController.text.trim()
            : null,
        hrEmailid: _hrMailIdController.text.trim().isNotEmpty
            ? _hrMailIdController.text.trim()
            : null,
        companyAddress: _companyAddressSameAsSignup
            ? null
            : CorporateAddress(
                address1: _address1Controller.text.trim(),
                address2: _address2Controller.text.trim().isNotEmpty
                    ? _address2Controller.text.trim()
                    : null,
                address3: null,
                city: _cityController.text.trim(),
                state: _stateController.text.trim(),
                zipCode: _zipController.text.trim(),
                country: _countryController.text.trim(),
                timeZone: _selectedTimeZone?.timeZone,
              ),
        contactDetails: _contactDetailsSameAsSignup
            ? null
            : CorporateContactDetails(
                designation: _designationController.text.trim().isNotEmpty
                    ? _designationController.text.trim()
                    : '',
                department: _departmentController.text.trim().isNotEmpty
                    ? _departmentController.text.trim()
                    : '',
                officePhoneExt: officeExt ?? '',
                officePhone: officePhone,
                mobilePhoneExt: mobileExt ?? '',
                mobilePhone: mobilePhone,
                companyWebsite: Validators.normalizeUrl(_websiteController.text) ?? '',
                contactDate: _dateFormatController.text.trim().isNotEmpty
                    ? _dateFormatController.text.trim()
                    : AppDateUtils.defaultFormatString,
              ),
      );

      // Call API
      await _authRepository.corporateSignup(request);

      if (mounted) {
        await StorageService().saveString('user_role', 'corporate');
        await AuthService().updateStoredRegistrationStep('2');
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Corporate registration successful!'),
            backgroundColor: Colors.green,
          ),
        );

        await StandardIncomePaymentGatewayDialog.show(
          context,
          role: 'corporate',
          onNext: () {
            Navigator.of(context).pop(true);
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const CommonMembershipPlan(role: 'corporate'),
              ),
            );
          },
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        // Show API message; if generic "Request failed", use first validation message from errors
        String displayMessage = e.message;
        if ((displayMessage == 'Request failed' || displayMessage.isEmpty) &&
            e.isValidationError &&
            e.errors != null &&
            e.errors!.isNotEmpty) {
          for (final entry in e.errors!.entries) {
            final value = entry.value;
            if (value is List && value.isNotEmpty) {
              final first = value.first.toString();
              if (first.trim().isNotEmpty) {
                displayMessage = first;
                break;
              }
            } else if (value is String && value.toString().trim().isNotEmpty) {
              displayMessage = value.toString();
              break;
            }
          }
        }
        if (displayMessage == 'Request failed' || displayMessage.isEmpty) {
          displayMessage =
              'Something went wrong. Please check your details and try again.';
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(displayMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Registration failed. Please check your details and try again.',
            ),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 5),
          ),
        );
      }
    } finally {
      if (mounted) {
        _setLoading(false);
      }
    }
  }
}

class StripePayDialog extends StatefulWidget {
  final String? clientSecret;

  const StripePayDialog({super.key, this.clientSecret});

  @override
  State<StripePayDialog> createState() => _StripePayDialogState();
}

class _StripePayDialogState extends State<StripePayDialog> {
  final _cardNumberController = TextEditingController();
  final _expiryController = TextEditingController();
  final _cvcController = TextEditingController();
  final _nameController = TextEditingController();

  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _cardNumberController.dispose();
    _expiryController.dispose();
    _cvcController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _submitCardDetails() async {
    final cardNumber = _cardNumberController.text.replaceAll(' ', '');
    final expiry = _expiryController.text.trim();
    final cvc = _cvcController.text.trim();
    final name = _nameController.text.trim();

    if (cardNumber.isEmpty) {
      setState(() => _errorMessage = 'Please enter card number');
      return;
    }
    if (cardNumber.length < 15) {
      setState(() => _errorMessage = 'Please enter a valid card number');
      return;
    }
    if (expiry.isEmpty || !expiry.contains('/') || expiry.length < 5) {
      setState(() => _errorMessage = 'Please enter expiration date (MM/YY)');
      return;
    }
    final parts = expiry.split('/');
    final month = int.tryParse(parts[0]) ?? 0;
    final yearShort = int.tryParse(parts[1]) ?? 0;
    final year = 2000 + yearShort;
    final now = DateTime.now();
    if (month < 1 || month > 12) {
      setState(() => _errorMessage = 'Please enter a valid month (01-12)');
      return;
    }
    if (year < now.year || (year == now.year && month < now.month)) {
      setState(() => _errorMessage = 'Card has expired');
      return;
    }
    if (cvc.isEmpty || cvc.length < 3) {
      setState(() => _errorMessage = 'Please enter a valid CVC');
      return;
    }
    if (name.isEmpty) {
      setState(() => _errorMessage = 'Please enter cardholder name');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      await Stripe.instance.dangerouslyUpdateCardDetails(CardDetails(
        number: cardNumber,
        expirationMonth: month,
        expirationYear: year,
        cvc: cvc,
      ));

      String paymentMethodId;
      if (widget.clientSecret != null && widget.clientSecret!.isNotEmpty) {
        final setupIntent = await Stripe.instance.confirmSetupIntent(
          paymentIntentClientSecret: widget.clientSecret!,
          params: PaymentMethodParams.card(
            paymentMethodData: PaymentMethodData(
              billingDetails: BillingDetails(name: name),
            ),
          ),
        );
        paymentMethodId = setupIntent.paymentMethodId;
      } else {
        final paymentMethod = await Stripe.instance.createPaymentMethod(
          params: PaymentMethodParams.card(
            paymentMethodData: PaymentMethodData(
              billingDetails: BillingDetails(name: name),
            ),
          ),
        );
        paymentMethodId = paymentMethod.id;
      }

      if (mounted) {
        Navigator.of(context).pop(paymentMethodId);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _errorMessage = e is StripeException
              ? (e.error.localizedMessage ?? 'Failed to validate card details with Stripe')
              : 'Failed to validate card details';
        });
      }
    }
  }

  Widget _buildVisaLogo() {
    return Container(
      width: 34,
      height: 22,
      margin: const EdgeInsets.only(left: 3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFFCBD5E1), width: 0.8),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 1,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Center(
        child: RichText(
          text: const TextSpan(
            children: [
              TextSpan(
                text: 'V',
                style: TextStyle(
                  color: Color(0xFFF79E1B),
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                  fontSize: 10,
                ),
              ),
              TextSpan(
                text: 'ISA',
                style: TextStyle(
                  color: Color(0xFF1A1F71),
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                  fontSize: 10,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMasterCardLogo() {
    return Container(
      width: 34,
      height: 22,
      margin: const EdgeInsets.only(left: 3),
      decoration: BoxDecoration(
        color: const Color(0xFF0A1E40),
        borderRadius: BorderRadius.circular(4),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 1,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: const BoxDecoration(
                    color: Color(0xFFEB001B),
                    shape: BoxShape.circle,
                  ),
                ),
                Transform.translate(
                  offset: const Offset(-4, 0),
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF79E1B).withValues(alpha: 0.9),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
            const Text(
              'MasterCard',
              style: TextStyle(
                fontFamily: 'Poppins',
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontStyle: FontStyle.italic,
                fontSize: 5,
                shadows: [
                  Shadow(color: Colors.black45, blurRadius: 1),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildJcbLogo() {
    return Container(
      width: 34,
      height: 22,
      margin: const EdgeInsets.only(left: 3),
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFFCBD5E1), width: 0.8),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 1,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Row(
              children: [
                Expanded(child: Container(color: const Color(0xFF003882))),
                Expanded(child: Container(color: const Color(0xFFE60012))),
                Expanded(child: Container(color: const Color(0xFF009933))),
              ],
            ),
            const Text(
              'JCB',
              style: TextStyle(
                fontFamily: 'Poppins',
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 8,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAmexLogo() {
    return Container(
      width: 34,
      height: 22,
      margin: const EdgeInsets.only(left: 3),
      padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 2),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF00A4E4), Color(0xFF0072CE)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(4),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 1,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'AMERICAN',
              style: TextStyle(
                fontFamily: 'Poppins',
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 4.2,
                height: 1.0,
              ),
            ),
            Text(
              'EXPRESS',
              style: TextStyle(
                fontFamily: 'Poppins',
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 4.2,
                height: 1.0,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardLogos() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildVisaLogo(),
        _buildMasterCardLogo(),
        _buildJcbLogo(),
        _buildAmexLogo(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(
        inputDecorationTheme: const InputDecorationTheme(
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          focusedErrorBorder: InputBorder.none,
        ),
      ),
      child: Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 8,
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Title (Centered)
              const Center(
                child: Text(
                  'Stripe Pay',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Pay With Card Header
              const Text(
                'Pay With Card',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Enter Your Card Information Securely',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 20),

              // Card information Section
              const Text(
                'Card information',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 8),

              // Combined Card Fields Box
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFCBD5E1), width: 1.0),
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _cardNumberController,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(16),
                                CardNumberFormatter(),
                              ],
                              style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
                              decoration: const InputDecoration(
                                hintText: 'Card Number',
                                hintStyle: TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                          _buildCardLogos(),
                        ],
                      ),
                    ),
                    const Divider(height: 1, thickness: 1, color: Color(0xFFCBD5E1)),
                    IntrinsicHeight(
                      child: Row(
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: TextField(
                                controller: _expiryController,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  CardExpiryFormatter(),
                                  LengthLimitingTextInputFormatter(5),
                                ],
                                style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
                                decoration: const InputDecoration(
                                  hintText: 'MM/YY',
                                  hintStyle: TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
                                  border: InputBorder.none,
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(vertical: 12),
                                ),
                              ),
                            ),
                          ),
                          const VerticalDivider(width: 1, thickness: 1, color: Color(0xFFCBD5E1)),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: TextField(
                                controller: _cvcController,
                                keyboardType: TextInputType.number,
                                obscureText: true,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(4),
                                ],
                                style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
                                decoration: const InputDecoration(
                                  hintText: 'CVC',
                                  hintStyle: TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
                                  border: InputBorder.none,
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(vertical: 12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Cardholder name Section
              const Text(
                'Cardholder name',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFCBD5E1), width: 1.0),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: TextField(
                  controller: _nameController,
                  keyboardType: TextInputType.name,
                  textCapitalization: TextCapitalization.words,
                  style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
                  decoration: const InputDecoration(
                    hintText: 'Full name on card',
                    hintStyle: TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),

              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorMessage!,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    color: Colors.red,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              const SizedBox(height: 24),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: const BorderSide(color: AppTheme.onboardingActiveNavy, width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _submitCardDetails,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.onboardingActiveNavy,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Subscribe',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }
}
