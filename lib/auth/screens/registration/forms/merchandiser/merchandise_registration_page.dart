import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/shared/widgets/form/registeration_card_forms/company_address_section.dart';
import 'package:smart_sports/shared/widgets/form/registeration_card_forms/contact_details_section.dart';
import 'package:smart_sports/shared/widgets/form/registeration_card_forms/same_as_signup_checkbox.dart';
import 'package:smart_sports/shared/widgets/form/rounded_text_field.dart';

import 'package:smart_sports/core/theme/app_theme.dart';
import '../../../../../core/constants/registration_constants.dart';
import '../../../../../core/exceptions/api_exception.dart';
import '../../../../../core/services/auth_service.dart';
import '../../../../../core/services/storage_service.dart';
import '../../../../../core/utils/validators.dart';
import '../../../../controllers/registration_controller.dart';
import '../../../../repository/auth_repository.dart';
import '../../../../../core/utils/app_date_utils.dart';
import '../../../../utils/signup_details_helper.dart';
import 'merchandiser_branch_registration_page.dart';

class MerchandiseRegistrationPage extends ConsumerStatefulWidget {
  final bool isNested;
  final RegistrationController? controller;

  const MerchandiseRegistrationPage({super.key, this.isNested = false, this.controller});

  @override
  ConsumerState<MerchandiseRegistrationPage> createState() =>
      _MerchandiseRegistrationPageState();
}

class _MerchandiseRegistrationPageState
    extends ConsumerState<MerchandiseRegistrationPage> {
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

  // Company Details Controllers
  final _branchNameController = TextEditingController();
  final _branchesController = TextEditingController();
  final _usersController = TextEditingController();

  bool _addressSameAsSignup = true;
  bool _contactSameAsSignup = true;

  // Address Controllers
  final _address1Controller = TextEditingController();
  final _address2Controller = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _zipController = TextEditingController();
  final _countryController = TextEditingController();

  // Contact Controllers
  final _designationController = TextEditingController();
  final _departmentController = TextEditingController();
  final _officePhoneCodeController = TextEditingController();
  final _officePhoneController = TextEditingController();
  final _mobilePhoneCodeController = TextEditingController();
  final _mobilePhoneController = TextEditingController();
  final _websiteController = TextEditingController();
  final _dateFormatController = TextEditingController(text: AppDateUtils.defaultFormatString);

  // Time zones
  List<TimeZoneItem> _timeZones = [];
  TimeZoneItem? _selectedTimeZone;
  bool _timeZonesLoading = false;

  final StorageService _storageService = StorageService();

  @override
  void initState() {
    super.initState();
    if (widget.isNested) {
      widget.controller?.onSubmit = _submitCompanyDetails;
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
    _branchNameController.addListener(() => _saveDraft('merch_branch_name', _branchNameController.text));
    _branchesController.addListener(() => _saveDraft('merch_branches', _branchesController.text));
    _usersController.addListener(() => _saveDraft('merch_users', _usersController.text));
    _address1Controller.addListener(() => _saveDraft('merch_addr1', _address1Controller.text));
    _address2Controller.addListener(() => _saveDraft('merch_addr2', _address2Controller.text));
    _cityController.addListener(() => _saveDraft('merch_city', _cityController.text));
    _stateController.addListener(() => _saveDraft('merch_state', _stateController.text));
    _zipController.addListener(() => _saveDraft('merch_zip', _zipController.text));
    _countryController.addListener(() => _saveDraft('merch_country', _countryController.text));
    _designationController.addListener(() => _saveDraft('merch_designation', _designationController.text));
    _departmentController.addListener(() => _saveDraft('merch_department', _departmentController.text));
    _officePhoneController.addListener(() => _saveDraft('merch_office_num', _officePhoneController.text));
    _mobilePhoneController.addListener(() => _saveDraft('merch_mobile_num', _mobilePhoneController.text));
    _websiteController.addListener(() => _saveDraft('merch_website', _websiteController.text));
    _dateFormatController.addListener(() => _saveDraft('merch_date_format', _dateFormatController.text));
  }

  Future<void> _loadDraftData() async {
    final bName = await _storageService.getString('merch_branch_name');
    if (bName != null && bName.isNotEmpty && _branchNameController.text.isEmpty) _branchNameController.text = bName;

    final brs = await _storageService.getString('merch_branches');
    if (brs != null && brs.isNotEmpty && _branchesController.text.isEmpty) _branchesController.text = brs;

    final usr = await _storageService.getString('merch_users');
    if (usr != null && usr.isNotEmpty && _usersController.text.isEmpty) _usersController.text = usr;

    final a1 = await _storageService.getString('merch_addr1');
    if (a1 != null && a1.isNotEmpty && _address1Controller.text.isEmpty) _address1Controller.text = a1;

    final a2 = await _storageService.getString('merch_addr2');
    if (a2 != null && a2.isNotEmpty && _address2Controller.text.isEmpty) _address2Controller.text = a2;

    final ct = await _storageService.getString('merch_city');
    if (ct != null && ct.isNotEmpty && _cityController.text.isEmpty) _cityController.text = ct;

    final st = await _storageService.getString('merch_state');
    if (st != null && st.isNotEmpty && _stateController.text.isEmpty) _stateController.text = st;

    final zp = await _storageService.getString('merch_zip');
    if (zp != null && zp.isNotEmpty && _zipController.text.isEmpty) _zipController.text = zp;

    final cn = await _storageService.getString('merch_country');
    if (cn != null && cn.isNotEmpty && _countryController.text.isEmpty) _countryController.text = cn;

    final des = await _storageService.getString('merch_designation');
    if (des != null && des.isNotEmpty && _designationController.text.isEmpty) _designationController.text = des;

    final dep = await _storageService.getString('merch_department');
    if (dep != null && dep.isNotEmpty && _departmentController.text.isEmpty) _departmentController.text = dep;

    final offN = await _storageService.getString('merch_office_num');
    if (offN != null && offN.isNotEmpty && _officePhoneController.text.isEmpty) _officePhoneController.text = offN;

    final mobN = await _storageService.getString('merch_mobile_num');
    if (mobN != null && mobN.isNotEmpty && _mobilePhoneController.text.isEmpty) _mobilePhoneController.text = mobN;

    final web = await _storageService.getString('merch_website');
    if (web != null && web.isNotEmpty && _websiteController.text.isEmpty) _websiteController.text = web;

    final dFmt = await _storageService.getString('merch_date_format');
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

    if (!_addressSameAsSignup) {
      await _prefillAddressFromSignup();
    }
    if (!_contactSameAsSignup) {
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
      if (_officePhoneController.text.trim().isEmpty && contact['officePhone']!.isNotEmpty) {
        _officePhoneController.text = contact['officePhone']!;
      }
      if (_mobilePhoneCodeController.text.trim().isEmpty && contact['mobilePhoneExt']!.isNotEmpty) {
        _mobilePhoneCodeController.text = contact['mobilePhoneExt']!;
      }
      if (_mobilePhoneController.text.trim().isEmpty && contact['mobilePhone']!.isNotEmpty) {
        _mobilePhoneController.text = contact['mobilePhone']!;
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
    if (match == null && _timeZones.isNotEmpty) match = _timeZones.first;
    if (mounted) setState(() => _selectedTimeZone = match);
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

  @override
  void dispose() {
    _countryController.removeListener(_onCountryChanged);
    _branchNameController.dispose();
    _branchesController.dispose();
    _usersController.dispose();
    _address1Controller.dispose();
    _address2Controller.dispose();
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
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _submitCompanyDetails() async {
    final isFormValid = _formKey.currentState?.validate() ?? false;
    if (!isFormValid) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in all required details'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }
    if (!mounted) return;

    if (_branchNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter the branch name'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    if (!_addressSameAsSignup) {
      if (_address1Controller.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter Address line 1'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 2),
          ),
        );
        return;
      }
      if (_cityController.text.trim().isEmpty || _countryController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select City and Country'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 2),
          ),
        );
        return;
      }
    }

    if (!_contactSameAsSignup) {
      final hasOffice = _officePhoneController.text.trim().isNotEmpty;
      final hasMobile = _mobilePhoneController.text.trim().isNotEmpty;
      if (!hasMobile) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter Mobile number'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 2),
          ),
        );
        return;
      }
      if (hasOffice && _officePhoneCodeController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select country code for Office number'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 2),
          ),
        );
        return;
      }
      if (hasMobile && _mobilePhoneCodeController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select country code for Mobile number'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 2),
          ),
        );
        return;
      }
    }

    _setLoading(true);

    try {
      String? officeExt;
      String? officePhone;
      if (_officePhoneCodeController.text.isNotEmpty &&
          _officePhoneController.text.isNotEmpty) {
        final parts = _officePhoneCodeController.text.split('_');
        officeExt = parts.length > 1 ? parts[1] : parts[0].replaceAll('+', '');
        officePhone = _officePhoneController.text.trim();
      }

      String? mobileExt;
      String? mobilePhone;
      if (_mobilePhoneCodeController.text.isNotEmpty &&
          _mobilePhoneController.text.isNotEmpty) {
        final parts = _mobilePhoneCodeController.text.split('_');
        mobileExt = parts.length > 1 ? parts[1] : parts[0].replaceAll('+', '');
        mobilePhone = _mobilePhoneController.text.trim();
      }

      final request = MerchandizerSignupRequest(
        userRole: 'merchandizer',
        branchName: _branchNameController.text.trim(),
        noOfUsers: int.tryParse(_usersController.text) ?? 1,
        isAddressIsSameAsUser: _addressSameAsSignup ? 1 : 0,
        addressLine1: _addressSameAsSignup
            ? null
            : _address1Controller.text.trim().isNotEmpty
            ? _address1Controller.text.trim()
            : null,
        addressLine2: _addressSameAsSignup
            ? null
            : _address2Controller.text.trim().isNotEmpty
            ? _address2Controller.text.trim()
            : null,
        city: _addressSameAsSignup
            ? null
            : _cityController.text.trim().isNotEmpty
            ? _cityController.text.trim()
            : null,
        state: _addressSameAsSignup
            ? null
            : _stateController.text.trim().isNotEmpty
            ? _stateController.text.trim()
            : null,
        zipcode: _addressSameAsSignup
            ? null
            : _zipController.text.trim().isNotEmpty
            ? _zipController.text.trim()
            : null,
        country: _addressSameAsSignup
            ? null
            : _countryController.text.trim().isNotEmpty
            ? _countryController.text.trim()
            : null,
        isContactDetailsIsSameUser: _contactSameAsSignup ? 1 : 0,
        designation: _contactSameAsSignup
            ? null
            : _designationController.text.trim().isNotEmpty
            ? _designationController.text.trim()
            : null,
        department: _contactSameAsSignup
            ? null
            : _departmentController.text.trim().isNotEmpty
            ? _departmentController.text.trim()
            : null,
        officePhoneExt: _contactSameAsSignup ? null : officeExt,
        officePhone: _contactSameAsSignup ? null : officePhone,
        mobilePhoneExt: _contactSameAsSignup ? null : mobileExt,
        mobilePhone: _contactSameAsSignup ? null : mobilePhone,
        companyWebsite: _contactSameAsSignup
            ? null
            : Validators.normalizeUrl(_websiteController.text),
        timeZone: _addressSameAsSignup ? null : _selectedTimeZone?.timeZone,
      );

      final response = await _authRepository.merchandizerSignup(request);

      await StorageService().saveInt('merchandizer_id', response.merchandizerId);
      await AuthService().updateStoredRegistrationStep('2');
      await StorageService().saveString(
        RegistrationConstants.KEY_LOCAL_REGISTRATION_STEP,
        '2',
      );
      await StorageService().saveString('user_role', 'merchandizer');
      await StorageService().saveString(
        'merchandiser_no_of_branches',
        _branchesController.text.trim().isNotEmpty
            ? _branchesController.text.trim()
            : '1',
      );

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MerchandiserBranchRegistrationPage(
              merchandizerId: response.merchandizerId,
              noOfBranches: int.tryParse(_branchesController.text) ?? 1,
            ),
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        if (e.isValidationError && e.errors != null) {
          final errorMessages = <String>[];
          e.errors!.forEach((key, value) {
            if (value is List) {
              errorMessages.addAll(value.map((v) => v.toString()));
            } else {
              errorMessages.add(value.toString());
            }
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessages.join('\n')),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 5),
            ),
          );
        } else {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(e.message), backgroundColor: Colors.red));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Registration failed: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) _setLoading(false);
    }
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

              // Branch Name Field
              SizedBox(
                width: double.infinity,
                child: RoundedTextField(
                  controller: _branchNameController,
                  label: 'Branch Name',
                  hint: 'Enter branch name',
                  isRequired: true,
                  validator: (v) => Validators.required(v, field: 'Branch name'),
                ),
              ),
              const SizedBox(height: 12),

              // Number Of Branches Field
              SizedBox(
                width: double.infinity,
                child: RoundedTextField(
                  controller: _branchesController,
                  label: 'Number Of Branches',
                  hint: '1',
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '(It Will Be Paid Service To Use This Platform For More Than 1 Branch)',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  color: Colors.red[700],
                  fontWeight: FontWeight.w500,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 12),

              // Number Of Users Field
              SizedBox(
                width: double.infinity,
                child: RoundedTextField(
                  controller: _usersController,
                  label: 'Number Of Users',
                  hint: '1',
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '(It Is A Paid Service For More Than 1 User/Branch. You Will Be Allowed To Add Users From Your Admin Panel After Subscription.)',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  color: Colors.red[700],
                  fontWeight: FontWeight.w500,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 12),

              // Address Checkbox Card
              _buildCheckboxCard(
                'Company Address Is Same As Sign Up Address',
                _addressSameAsSignup,
                (value) async {
                  setState(() {
                    _addressSameAsSignup = value;
                  });
                  if (!value) {
                    await _prefillAddressFromSignup();
                  }
                },
              ),
              if (!_addressSameAsSignup) ...[
                const SizedBox(height: 12),
                CompanyAddressSection(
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
                    if (_addressSameAsSignup) return null;
                    return Validators.addressLine(v);
                  },
                  cityValidator: (v) {
                    if (_addressSameAsSignup) return null;
                    return (v == null || v.trim().isEmpty) ? 'Please select city' : null;
                  },
                  zipValidator: (v) {
                    if (_addressSameAsSignup) return null;
                    return Validators.zipCode(v, field: 'zip code');
                  },
                ),
              ],
              const SizedBox(height: 10),

              // Contact Details Checkbox Card
              _buildCheckboxCard(
                'Contact Details Are Same As Sign Up Contact Details',
                _contactSameAsSignup,
                (value) async {
                  setState(() {
                    _contactSameAsSignup = value;
                  });
                  if (!value) {
                    await _prefillContactFromSignup();
                  }
                },
              ),
              if (!_contactSameAsSignup) ...[
                const SizedBox(height: 12),
                ContactDetailsSection(
                  designationController: _designationController,
                  departmentController: _departmentController,
                  officePhoneCodeController: _officePhoneCodeController,
                  officeNumberController: _officePhoneController,
                  mobilePhoneCodeController: _mobilePhoneCodeController,
                  mobileNumberController: _mobilePhoneController,
                  websiteController: _websiteController,
                  dateFormatController: _dateFormatController,
                  skipValidation: () => _contactSameAsSignup,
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

  @override
  void didUpdateWidget(MerchandiseRegistrationPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isNested && widget.controller != null) {
      widget.controller?.onSubmit = _submitCompanyDetails;
      widget.controller?.isLoading.value = _isLoading;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isNested && widget.controller != null) {
      widget.controller?.onSubmit = _submitCompanyDetails;
      widget.controller?.isLoading.value = _isLoading;
    }
    final formBody = Column(
      children: [
        const SizedBox(height: 16),
        _buildCompanyDetailsCard(),
        if (!widget.isNested) ...[
          const SizedBox(height: 32),
          _buildBottomNavigation(),
          const SizedBox(height: 20),
        ],
      ],
    );

    final formWidget = Form(
      key: _formKey,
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
          backgroundColor: const Color(0xFF7C3AED),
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
            'Merchandise Registration',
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

  Widget _buildSectionCard({
    required String title,
    required Color titleBackground,
    required Widget child,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
            decoration: BoxDecoration(
              color: titleBackground,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.shopping_bag, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Padding(padding: const EdgeInsets.all(24), child: child),
        ],
      ),
    );
  }



  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    String? suffixText,
    bool isRequired = false,
    List<TextInputFormatter>? inputFormatters,
    ValueChanged<String>? onChanged,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label.isNotEmpty) ...[
          RichText(
            text: TextSpan(
              text: label,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w500,
              ),
              children: isRequired
                  ? const [
                      TextSpan(
                        text: ' *',
                        style: TextStyle(color: Colors.red),
                      ),
                    ]
                  : [],
            ),
          ),
          const SizedBox(height: 8),
        ],
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          validator: validator,
          enabled: !_isLoading,
          onChanged: onChanged,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: Colors.grey[400],
              fontSize: 16,
              fontWeight: FontWeight.w400,
            ),
            errorStyle: TextStyle(color: Colors.red.shade700, fontSize: 8),
            errorMaxLines: 2,
            filled: true,
            fillColor: Colors.grey[50],
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!, width: 1.5),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!, width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[400]!, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red, width: 1.5),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red, width: 1.5),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
        if (suffixText != null) ...[
          const SizedBox(height: 4),
          Text(
            suffixText,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.red,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCheckboxCard(String label, bool value, Function(bool) onChanged) {
    return SameAsSignupCheckbox(
      label: label,
      value: value,
      onChanged: (val) => onChanged(val),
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
              onPressed: _isLoading ? null : _submitCompanyDetails,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF7C3AED),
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
                        Icon(Icons.arrow_forward, size: 18, color: Colors.white),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
