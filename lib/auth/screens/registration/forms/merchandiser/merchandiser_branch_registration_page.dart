import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:smart_sports/auth/screens/membership_plans/common_membership_plan.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/shared/widgets/custom_app_bar.dart';
import 'package:smart_sports/shared/widgets/form/phone_code_dropdown.dart';
import 'package:smart_sports/shared/widgets/form/registeration_card_forms/company_address_section.dart';
import 'package:smart_sports/shared/widgets/form/registeration_card_forms/same_as_signup_checkbox.dart';
import 'package:smart_sports/shared/widgets/form/rounded_text_field.dart';
import 'package:smart_sports/shared/widgets/form/sports_multi_select.dart';
import 'package:smart_sports/shared/widgets/form/sports_selection_field.dart';

import '../../../../../core/constants/registration_constants.dart';
import '../../../../../core/exceptions/api_exception.dart';
import '../../../../../core/services/auth_service.dart';
import '../../../../../core/services/storage_service.dart';
import '../../../../../core/utils/auth_utils.dart';
import '../../../../../core/utils/validators.dart';
import '../../../../repository/auth_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../utils/signup_details_helper.dart';
import '../../widgets/standard_income_payment_gateway_dialog.dart';

// Per-branch form data holder
class _BranchFormData {
  final int branchNumber;
  final TextEditingController nameController;
  final TextEditingController usersController;
  bool addressSameAsSignup;
  bool contactSameAsSignup;

  final TextEditingController address1Controller;
  final TextEditingController address2Controller;
  final TextEditingController cityController;
  final TextEditingController stateController;
  final TextEditingController zipController;
  final TextEditingController countryController;

  final TextEditingController designationController;
  final TextEditingController departmentController;
  final TextEditingController officePhoneCodeController;
  final TextEditingController officePhoneController;
  final TextEditingController mobilePhoneCodeController;
  final TextEditingController mobilePhoneController;
  final TextEditingController websiteController;

  List<String> selectedSports;
  TimeZoneItem? selectedTimeZone;
  DateTime? contactDate;

  _BranchFormData({required this.branchNumber})
    : nameController = TextEditingController(),
      usersController = TextEditingController(),
      addressSameAsSignup = true,
      contactSameAsSignup = true,
      address1Controller = TextEditingController(),
      address2Controller = TextEditingController(),
      cityController = TextEditingController(),
      stateController = TextEditingController(),
      zipController = TextEditingController(),
      countryController = TextEditingController(),
      designationController = TextEditingController(),
      departmentController = TextEditingController(),
      officePhoneCodeController = TextEditingController(),
      officePhoneController = TextEditingController(),
      mobilePhoneCodeController = TextEditingController(),
      mobilePhoneController = TextEditingController(),
      websiteController = TextEditingController(),
      selectedSports = [];

  void dispose() {
    nameController.dispose();
    usersController.dispose();
    address1Controller.dispose();
    address2Controller.dispose();
    cityController.dispose();
    stateController.dispose();
    zipController.dispose();
    countryController.dispose();
    designationController.dispose();
    departmentController.dispose();
    officePhoneCodeController.dispose();
    officePhoneController.dispose();
    mobilePhoneCodeController.dispose();
    mobilePhoneController.dispose();
    websiteController.dispose();
  }
}

class MerchandiserBranchRegistrationPage extends ConsumerStatefulWidget {
  final int merchandizerId;
  final int noOfBranches;

  const MerchandiserBranchRegistrationPage({
    super.key,
    this.merchandizerId = 0,
    this.noOfBranches = 1,
  });

  @override
  ConsumerState<MerchandiserBranchRegistrationPage> createState() =>
      _MerchandiserBranchRegistrationPageState();
}

class _MerchandiserBranchRegistrationPageState
    extends ConsumerState<MerchandiserBranchRegistrationPage> {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  final AuthRepository _authRepository = AuthRepository();
  bool _isLoading = false;
  bool _validationAttempted = false;

  final List<_BranchFormData> _branches = [];

  List<Sport> _allSports = [];
  bool _isLoadingSports = false;

  List<TimeZoneItem> _timeZones = [];
  bool _timeZonesLoading = false;

  @override
  void initState() {
    super.initState();
    for (int i = 1; i <= widget.noOfBranches; i++) {
      final branch = _BranchFormData(branchNumber: i);
      _branches.add(branch);
      branch.countryController.addListener(() => _onCountryChanged(branch));
    }
    _loadSports();
    _loadTimeZones();
  }

  Future<void> _prefillBranchAddress(_BranchFormData branch) async {
    final addr = await SignupDetailsHelper.getSignupAddress(ref);
    if (!mounted) return;
    if (branch.address1Controller.text.trim().isEmpty && (addr['addressLine1']?.isNotEmpty ?? false)) {
      branch.address1Controller.text = addr['addressLine1']!;
    }
    if (branch.address2Controller.text.trim().isEmpty && (addr['addressLine2']?.isNotEmpty ?? false)) {
      branch.address2Controller.text = addr['addressLine2']!;
    }
    if (branch.cityController.text.trim().isEmpty && (addr['city']?.isNotEmpty ?? false)) {
      branch.cityController.text = addr['city']!;
    }
    if (branch.stateController.text.trim().isEmpty && (addr['state']?.isNotEmpty ?? false)) {
      branch.stateController.text = addr['state']!;
    }
    if (branch.zipController.text.trim().isEmpty && (addr['zipCode']?.isNotEmpty ?? false)) {
      branch.zipController.text = addr['zipCode']!;
    }
    if (branch.countryController.text.trim().isEmpty && (addr['country']?.isNotEmpty ?? false)) {
      branch.countryController.text = addr['country']!;
      _onCountryChanged(branch);
    }
    if (branch.selectedTimeZone == null && (addr['timeZone']?.isNotEmpty ?? false)) {
      final tz = addr['timeZone']!;
      if (_timeZones.isNotEmpty) {
        final match = _timeZones.cast<TimeZoneItem?>().firstWhere(
              (t) => t?.timeZone.toLowerCase() == tz.toLowerCase(),
              orElse: () => null,
            );
        if (match != null) {
          setState(() => branch.selectedTimeZone = match);
        }
      }
    }
  }

  Future<void> _prefillBranchContact(_BranchFormData branch) async {
    final contact = await SignupDetailsHelper.getSignupContact(ref);
    if (!mounted) return;
    if (branch.designationController.text.trim().isEmpty && (contact['designation']?.isNotEmpty ?? false)) {
      branch.designationController.text = contact['designation']!;
    }
    if (branch.departmentController.text.trim().isEmpty && (contact['department']?.isNotEmpty ?? false)) {
      branch.departmentController.text = contact['department']!;
    }
    if (branch.officePhoneCodeController.text.trim().isEmpty && (contact['officePhoneExt']?.isNotEmpty ?? false)) {
      branch.officePhoneCodeController.text = contact['officePhoneExt']!;
    }
    if (branch.officePhoneController.text.trim().isEmpty && (contact['officePhone']?.isNotEmpty ?? false)) {
      branch.officePhoneController.text = contact['officePhone']!;
    }
    if (branch.mobilePhoneCodeController.text.trim().isEmpty && (contact['mobilePhoneExt']?.isNotEmpty ?? false)) {
      branch.mobilePhoneCodeController.text = contact['mobilePhoneExt']!;
    }
    if (branch.mobilePhoneController.text.trim().isEmpty && (contact['mobilePhone']?.isNotEmpty ?? false)) {
      branch.mobilePhoneController.text = contact['mobilePhone']!;
    }
    if (branch.websiteController.text.trim().isEmpty && (contact['companyWebsite']?.isNotEmpty ?? false)) {
      branch.websiteController.text = contact['companyWebsite']!;
    }
  }

  void _onCountryChanged(_BranchFormData branch) {
    if (_timeZones.isEmpty) return;
    final country = branch.countryController.text.trim();
    if (country.isEmpty) {
      if (mounted) setState(() => branch.selectedTimeZone = null);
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
    if (mounted) setState(() => branch.selectedTimeZone = match);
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
        for (final branch in _branches) {
          _onCountryChanged(branch);
        }
      }
    } catch (_) {
      if (mounted) setState(() => _timeZonesLoading = false);
    }
  }

  Future<void> _loadSports() async {
    if (!mounted) return;
    setState(() => _isLoadingSports = true);
    try {
      final response = await _authRepository.getSportsList(
        orderBy: 'id|ASC',
        isActive: 1,
      );
      if (mounted) {
        setState(() {
          _allSports = response.data;
          _isLoadingSports = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingSports = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load sports: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    for (final branch in _branches) {
      branch.dispose();
    }
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _submitBranches() async {
    setState(() => _validationAttempted = true);
    if (!_formKey.currentState!.validate()) return;

    // Validate each branch
    for (final branch in _branches) {
      final n = branch.branchNumber;

      if (branch.nameController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Please enter branch name for Branch $n'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      if (branch.selectedSports.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Please select at least one sport for Branch $n'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      if (!branch.addressSameAsSignup) {
        if (branch.address1Controller.text.trim().isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Please enter Address line 1 for Branch $n'),
              backgroundColor: Colors.orange,
            ),
          );
          return;
        }
        if (branch.cityController.text.trim().isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Please select City for Branch $n'),
              backgroundColor: Colors.orange,
            ),
          );
          return;
        }
      }

      if (!branch.contactSameAsSignup) {
        final hasOffice = branch.officePhoneController.text.trim().isNotEmpty;
        final hasMobile = branch.mobilePhoneController.text.trim().isNotEmpty;
        if (hasOffice && branch.officePhoneCodeController.text.trim().isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Please select country code for Office number (Branch $n)'),
              backgroundColor: Colors.orange,
            ),
          );
          return;
        }
        if (hasMobile && branch.mobilePhoneCodeController.text.trim().isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Please select country code for Mobile number (Branch $n)'),
              backgroundColor: Colors.orange,
            ),
          );
          return;
        }
      }
    }

    setState(() => _isLoading = true);

    try {
      final branchList = _branches.map((branch) {
        String? officeExt;
        String? officePhone;
        if (branch.officePhoneCodeController.text.isNotEmpty &&
            branch.officePhoneController.text.isNotEmpty) {
          final parts = branch.officePhoneCodeController.text.split('_');
          officeExt = parts.length > 1 ? parts[1] : parts[0].replaceAll('+', '');
          officePhone = branch.officePhoneController.text.trim();
        }

        String? mobileExt;
        String? mobilePhone;
        if (branch.mobilePhoneCodeController.text.isNotEmpty &&
            branch.mobilePhoneController.text.isNotEmpty) {
          final parts = branch.mobilePhoneCodeController.text.split('_');
          mobileExt = parts.length > 1 ? parts[1] : parts[0].replaceAll('+', '');
          mobilePhone = branch.mobilePhoneController.text.trim();
        }

        return MerchandizerBranch(
          branchName: branch.nameController.text.trim(),
          noOfUsers: int.tryParse(branch.usersController.text) ?? 1,
          isAddressSameAsUser: branch.addressSameAsSignup ? 1 : 0,
          addressLine1: branch.addressSameAsSignup
              ? null
              : branch.address1Controller.text.trim().isNotEmpty
              ? branch.address1Controller.text.trim()
              : null,
          addressLine2: branch.addressSameAsSignup
              ? null
              : branch.address2Controller.text.trim().isNotEmpty
              ? branch.address2Controller.text.trim()
              : null,
          city: branch.addressSameAsSignup
              ? null
              : branch.cityController.text.trim().isNotEmpty
              ? branch.cityController.text.trim()
              : null,
          state: branch.addressSameAsSignup
              ? null
              : branch.stateController.text.trim().isNotEmpty
              ? branch.stateController.text.trim()
              : null,
          zipCode: branch.addressSameAsSignup
              ? null
              : branch.zipController.text.trim().isNotEmpty
              ? branch.zipController.text.trim()
              : null,
          country: branch.addressSameAsSignup
              ? null
              : branch.countryController.text.trim().isNotEmpty
              ? branch.countryController.text.trim()
              : null,
          isContactSameAsUser: branch.contactSameAsSignup ? 1 : 0,
          officePhoneExt: branch.contactSameAsSignup ? null : officeExt,
          officePhone: branch.contactSameAsSignup ? null : officePhone,
          mobilePhoneExt: branch.contactSameAsSignup ? null : mobileExt,
          mobilePhone: branch.contactSameAsSignup ? null : mobilePhone,
          companyWebsite: branch.contactSameAsSignup
              ? null
              : Validators.normalizeUrl(branch.websiteController.text),
          timeZone: branch.addressSameAsSignup ? null : branch.selectedTimeZone?.timeZone,
          sportsNames: branch.selectedSports,
          contactDate: (!branch.contactSameAsSignup && branch.contactDate != null)
              ? branch.contactDate!.toIso8601String().split('T').first
              : null,
        );
      }).toList();

      await _authRepository.merchandizerBranchSignup(
        MerchandizerBranchSignupRequest(branches: branchList),
      );

      await _completeRegistration();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message), backgroundColor: Colors.red));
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
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _completeRegistration() async {
    if (!mounted) return;
    await StorageService().saveString('user_role', 'merchandiser');
    await StorageService().saveString('merchandiser_branch_details_submitted', 'true');
    await AuthService().updateStoredRegistrationStep('3');
    await StorageService().saveString(
      RegistrationConstants.KEY_LOCAL_REGISTRATION_STEP,
      '3',
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Merchandiser registration successful!'),
          backgroundColor: Colors.green,
        ),
      );
      await StandardIncomePaymentGatewayDialog.show(
        context,
        role: 'merchandise',
        onNext: () {
          Navigator.of(context).pop(true);
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => const CommonMembershipPlan(role: 'merchandiser'),
            ),
          );
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          AuthUtils.handleLogoutFromContext(context);
        }
      },
      child: Container(
        decoration: const BoxDecoration(gradient: AppTheme.profileBackgroundGradient),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: CustomAppBar(
            title: 'Branch Details',
            role: UserRole.merchandiser,
            backgroundColor: Colors.transparent,
            onBackTap: () => AuthUtils.handleLogoutFromContext(context),
          ),
          body: SafeArea(
            top: false,
            child: Form(
              key: _formKey,
              autovalidateMode: _validationAttempted
                  ? AutovalidateMode.onUserInteraction
                  : AutovalidateMode.disabled,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    controller: _scrollController,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: IntrinsicHeight(
                        child: Column(
                          children: [
                            const SizedBox(height: 16),
                            ..._branches.asMap().entries.map((entry) {
                              return Column(
                                children: [
                                  _buildBranchSection(entry.value),
                                  if (entry.key < _branches.length - 1)
                                    const SizedBox(height: 16),
                                ],
                              );
                            }),
                            const Spacer(),
                            const SizedBox(height: 24),
                            _buildBottomNavigation(),
                            const SizedBox(height: 16),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }


  Widget _buildFormTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    String? suffixText,
    bool isRequired = false,
    List<TextInputFormatter>? inputFormatters,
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
          validator: validator,
          inputFormatters: inputFormatters,
          enabled: !_isLoading,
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

  Widget _buildCheckboxOption(String title, bool value, Function(bool?) onChanged) {
    return SameAsSignupCheckbox(
      label: title,
      value: value,
      onChanged: (v) => onChanged(v),
    );
  }

  Widget _buildSectionCard({required String title, required Widget child}) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 14, left: 8, right: 8),
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: AppTheme.selectionGradient,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white, width: 1.0),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(10, 26, 10, 16),
          child: child,
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 6),
              decoration: BoxDecoration(
                gradient: AppTheme.collapseArrowGradient,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white, width: 1.0),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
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

  Widget _buildBranchSection(_BranchFormData branch) {
    return _buildSectionCard(
      title: 'Branch ${branch.branchNumber} Details',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFormTextField(
            controller: branch.nameController,
            label: 'Branch Name',
            hint: 'Enter branch name',
            isRequired: true,
            validator: (v) => Validators.required(v, field: 'Branch name'),
          ),
          const SizedBox(height: 16),
          _buildFormTextField(
            controller: branch.usersController,
            label: 'Number Of Users',
            hint: '1',
            keyboardType: TextInputType.number,
            isRequired: true,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            validator: (v) {
              if (v == null || v.trim().isEmpty) {
                return 'Please enter number of users';
              }
              final n = int.tryParse(v.trim());
              if (n == null || n < 1) return 'Must be at least 1';
              return null;
            },
            suffixText:
                '(It Is A Paid Service For More Than 1 User/Branch. You Will Be Allowed To Add Users From Your Admin Panel After Subscription.)',
          ),
          const SizedBox(height: 16),
          _buildCheckboxOption(
            'Address Is Same As Sign Up Address',
            branch.addressSameAsSignup,
            (v) async {
              setState(() {
                branch.addressSameAsSignup = v ?? true;
              });
              if (!(v ?? true)) {
                await _prefillBranchAddress(branch);
              }
            },
          ),
          if (!branch.addressSameAsSignup) ...[
            const SizedBox(height: 16),
            _buildAddressSubSection(branch),
          ],
          const SizedBox(height: 16),
          _buildCheckboxOption(
            'Contact Details Are Same As Sign Up Contact Details',
            branch.contactSameAsSignup,
            (v) async {
              setState(() {
                branch.contactSameAsSignup = v ?? true;
              });
              if (!(v ?? true)) {
                await _prefillBranchContact(branch);
              }
            },
          ),
          if (!branch.contactSameAsSignup) ...[
            const SizedBox(height: 16),
            _buildContactDetailsSubSection(branch),
          ],
          const SizedBox(height: 16),
          _buildSportsSubSection(branch),
        ],
      ),
    );
  }

  Widget _buildAddressSubSection(_BranchFormData branch) {
    return CompanyAddressSection(
      address1Controller: branch.address1Controller,
      address2Controller: branch.address2Controller,
      cityController: branch.cityController,
      stateController: branch.stateController,
      countryController: branch.countryController,
      zipController: branch.zipController,
      timeZones: _timeZones,
      selectedTimeZone: branch.selectedTimeZone,
      timeZonesLoading: _timeZonesLoading,
      onTimeZoneSelected: (tz) {
        setState(() {
          branch.selectedTimeZone = tz;
        });
      },
      address1Validator: (v) =>
          branch.addressSameAsSignup ? null : Validators.addressLine(v),
      cityValidator: (v) {
        if (branch.addressSameAsSignup) return null;
        return (v == null || v.trim().isEmpty) ? 'Please select city' : null;
      },
      zipValidator: (v) =>
          branch.addressSameAsSignup ? null : Validators.zipCode(v, field: 'Zip Code'),
    );
  }

  Widget _buildContactDetailsSubSection(_BranchFormData branch) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF1B263B),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white, width: 1.0),
          ),
          child: const Text(
            'Contact Details',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 16),
        _buildFormTextField(
          controller: branch.designationController,
          label: 'Designation',
          hint: 'Designation',
          isRequired: true,
          validator: (v) => branch.contactSameAsSignup
              ? null
              : Validators.required(v, field: 'Designation'),
        ),
        const SizedBox(height: 16),
        _buildFormTextField(
          controller: branch.departmentController,
          label: 'Department',
          hint: 'Department',
          isRequired: true,
          validator: (v) => branch.contactSameAsSignup
              ? null
              : Validators.required(v, field: 'Department'),
        ),
        const SizedBox(height: 16),
        const Text(
          'Office Number',
          style: TextStyle(
            fontSize: 14,
            color: Color(0xFF64748B),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: PhoneCodeDropdown(
                value: branch.officePhoneCodeController.text.isNotEmpty
                    ? branch.officePhoneCodeController.text
                    : null,
                onChanged: (value) {
                  setState(() => branch.officePhoneCodeController.text = value ?? '');
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 3,
              child: RoundedTextField(
                controller: branch.officePhoneController,
                hint: 'Office Number',
                keyboardType: TextInputType.phone,
                validator: (v) => branch.contactSameAsSignup
                    ? null
                    : Validators.phone(
                        v,
                        countryCode: branch.officePhoneCodeController.text,
                      ),
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(12),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        RichText(
          text: const TextSpan(
            text: 'Mobile Number',
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w500,
            ),
            children: [
              TextSpan(
                text: ' *',
                style: TextStyle(color: Colors.red),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: PhoneCodeDropdown(
                value: branch.mobilePhoneCodeController.text.isNotEmpty
                    ? branch.mobilePhoneCodeController.text
                    : null,
                onChanged: (value) {
                  setState(() => branch.mobilePhoneCodeController.text = value ?? '');
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 3,
              child: RoundedTextField(
                controller: branch.mobilePhoneController,
                hint: 'Mobile Number',
                keyboardType: TextInputType.phone,
                validator: (v) => branch.contactSameAsSignup
                    ? null
                    : Validators.requiredPhone(
                        v,
                        field: 'Mobile number',
                        countryCode: branch.mobilePhoneCodeController.text,
                      ),
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(12),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildFormTextField(
          controller: branch.websiteController,
          label: 'Company Website',
          hint: 'Enter website URL',
          keyboardType: TextInputType.url,
          isRequired: true,
          validator: (v) {
            final reqErr = Validators.required(v, field: 'Company website');
            if (reqErr != null) return reqErr;
            return Validators.url(v);
          },
        ),
        const SizedBox(height: 16),
        _buildBranchDateField(branch),
      ],
    );
  }

  Widget _buildBranchDateField(_BranchFormData branch) {
    final date = branch.contactDate;
    final value = date == null
        ? null
        : '${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}/${date.year}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Date',
          style: TextStyle(
            fontSize: 14,
            color: Color(0xFF64748B),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: date ?? DateTime.now(),
              firstDate: DateTime(1900),
              lastDate: DateTime(2100),
              builder: (context, child) {
                return Theme(
                  data: Theme.of(context).copyWith(
                    colorScheme: const ColorScheme.light(
                      primary: Color(0xFF8BB6D9),
                      onPrimary: Colors.white,
                      onSurface: Colors.black,
                    ),
                  ),
                  child: child!,
                );
              },
            );
            if (picked != null && mounted) {
              setState(() => branch.contactDate = picked);
            }
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[300]!, width: 1.5),
            ),
            child: Row(
              children: [
                Icon(Icons.calendar_today_outlined, size: 20, color: Colors.grey[600]),
                const SizedBox(width: 12),
                Text(
                  value ?? 'Select date',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: value != null ? Colors.black87 : Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSportsSubSection(_BranchFormData branch) {
    return SportsSelectionField(
      label: 'Sports',
      isRequired: true,
      selectedSports: branch.selectedSports,
      isLoading: _isLoadingSports,
      placeholder: 'Select sports',
      onTap: _isLoadingSports
          ? null
          : () async {
              if (_allSports.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('No sports available. Please try again later.'),
                    backgroundColor: Colors.orange,
                  ),
                );
                return;
              }
              final result = await showModalBottomSheet<List<String>>(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (ctx) => SportsMultiSelect(
                  allSports: _allSports,
                  initialSelected: branch.selectedSports,
                ),
              );
              if (result != null && mounted) {
                setState(() => branch.selectedSports = result);
              }
            },
      onRemoveSport: (sport) {
        setState(() {
          branch.selectedSports.remove(sport);
        });
      },
    );
  }

  Widget _buildBottomNavigation() {
    return Container(
      decoration: const BoxDecoration(color: Colors.transparent),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        children: [
          // Cancel button
          Expanded(
            child: Container(
              height: 42,
              decoration: BoxDecoration(
                gradient: AppTheme.selectionGradient,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: Colors.white, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(30),
                  onTap: _isLoading
                      ? null
                      : () {
                          AuthUtils.handleLogoutFromContext(context);
                        },
                  child: const Center(
                    child: Text(
                      'Cancel',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1B263B), // Dark navy text
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Next button
          Expanded(
            child: Container(
              height: 42,
              decoration: BoxDecoration(
                gradient: AppTheme.branchOperationalHeaderGradient,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: Colors.white, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(30),
                  onTap: _isLoading
                      ? null
                      : () async {
                          await _submitBranches();
                        },
                  child: Center(
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : const Text(
                            'Next',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
