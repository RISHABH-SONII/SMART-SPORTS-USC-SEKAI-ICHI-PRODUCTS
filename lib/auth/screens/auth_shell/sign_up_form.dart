import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/auth/screens/auth_shell/widgets/terms_inline_card.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/shared/providers/terms_of_service_provider.dart';
import 'package:smart_sports/shared/widgets/form/city_search_field.dart';
import 'package:smart_sports/shared/widgets/form/password_field.dart';
import 'package:smart_sports/shared/widgets/form/phone_code_dropdown.dart';
import 'package:smart_sports/shared/widgets/form/rounded_text_field.dart';
import 'package:smart_sports/shared/widgets/form/sports_multi_select.dart';

import '../../../core/constants/registration_constants.dart';
import '../../../core/exceptions/api_exception.dart';
import '../../../core/services/payment_settings_service.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../core/utils/file_download_helper.dart';
import '../../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';
import '../../repository/auth_repository.dart';
import '../../utils/signup_details_helper.dart';
import '../../widgets/verify_email_widget.dart';
import '../registration/role_selection_page.dart';

class SignUpPage extends ConsumerStatefulWidget {
  const SignUpPage({super.key});

  @override
  ConsumerState<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends ConsumerState<SignUpPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailKey = GlobalKey<FormFieldState>();
  final _sportsFieldKey = GlobalKey<FormFieldState<List<String>>>();
  final firstName = TextEditingController();
  final lastName = TextEditingController();
  final email = TextEditingController();
  final pass = TextEditingController();
  final confirm = TextEditingController();
  final phone = TextEditingController();
  final address = TextEditingController();
  final address2 = TextEditingController();
  final city = TextEditingController();
  final state = TextEditingController();
  final zipCode = TextEditingController();
  final country = TextEditingController();
  final officePhoneCode = TextEditingController();
  final officePhone = TextEditingController();
  final mobilePhoneCode = TextEditingController();
  final mobilePhone = TextEditingController();
  final companyWebsite = TextEditingController();

  final FocusNode _officePhoneFocus = FocusNode();
  final FocusNode _mobilePhoneFocus = FocusNode();

  final List<String> _selectedSports = [];
  List<Sport> _allSports = [];
  bool _isLoadingSports = false;

  List<TimeZoneItem> _timeZones = [];
  TimeZoneItem? _selectedTimeZone;
  bool _isLoadingTimeZones = false;

  String? _selectedDateFormat = AppDateUtils.defaultFormatString;
  bool _hasUserSelectedDateFormat = false;
  bool _acceptTerms = false;

  bool _isDownloading = false;
  double _downloadProgress = 0.0;

  Future<void> _downloadFile(String url, String fileName) async {
    setState(() {
      _isDownloading = true;
      _downloadProgress = 0.0;
    });

    try {
      await FileDownloadHelper.downloadFile(
        context: context,
        url: url,
        fileName: fileName,
        onProgress: (progress) {
          if (mounted) {
            setState(() {
              _downloadProgress = progress;
            });
          }
        },
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Download failed: $e')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isDownloading = false;
        });
      }
    }
  }

  // OTP UI removed from the form; we show a dedicated Verify Email page after register
  bool _emailVerified = false;
  bool _validationAttempted = false;
  final AuthRepository _authRepository = AuthRepository();
  bool _isCheckingEmail = false;
  bool _showVerifyWidget = false;
  int _verifyClickCount = 0;
  String? _emailError;
  String? _lastVerificationMessage;

  @override
  void initState() {
    super.initState();
    // Clear any old data from hot reload
    _allSports = [];
    _loadSports();
    _loadTimeZones();
    country.addListener(_onCountryChanged);

    // Pre-fill data if user is already authenticated (globally registered)
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        final initialFormat = await AppDateUtils.getInitialDateFormat(ref);
        if (mounted && initialFormat.isNotEmpty) {
          setState(() {
            _selectedDateFormat = initialFormat;
          });
        }
      } catch (_) {}

      final user = ref.read(authStateProvider).user;
      if (user != null) {
        // Split name into first and last name if possible
        final nameParts = user.name.trim().split(RegExp(r'\s+'));
        if (nameParts.isNotEmpty && nameParts.first.isNotEmpty) {
          firstName.text = nameParts.first.trim();
          if (nameParts.length > 1) {
            lastName.text = nameParts.skip(1).join(' ').trim();
          }
        }

        email.text = user.email.trim();
        // If email is present in user object, it's likely verified
        if (user.email.trim().isNotEmpty) {
          setState(() {
            _emailVerified = true; // Assume verified if they are logged in
          });
        }

        if (user.phone != null) {
          mobilePhone.text = user.phone!.trim();
        }
      }
    });
  }

  void _showTimeZoneSelection() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      backgroundColor: Colors.white,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 20),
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
              const Divider(color: Color(0xFFE2E8F0)),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                  itemCount: _timeZones.length,
                  itemBuilder: (context, index) {
                    final tz = _timeZones[index];
                    final isSelected = _selectedTimeZone?.timeZone == tz.timeZone;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFF233547).withValues(alpha: 0.08)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? const Color(0xFF233547)
                              : Colors.grey.shade200,
                          width: 1,
                        ),
                      ),
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        title: Text(
                          tz.displayName,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 14,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                            color: isSelected ? const Color(0xFF233547) : Colors.black87,
                          ),
                        ),
                        trailing: isSelected
                            ? const Icon(Icons.check_circle, color: Color(0xFF233547))
                            : const Icon(Icons.circle_outlined, color: Colors.grey),
                        onTap: () {
                          setState(() {
                            _selectedTimeZone = tz;
                          });
                          Navigator.pop(context);
                        },
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showDateFormatSelection() async {
    final selected = await AppDateUtils.showDateFormatSelectionSheet(
      context: context,
      currentFormat: _selectedDateFormat,
    );
    if (selected != null && mounted) {
      setState(() {
        _selectedDateFormat = selected;
        _hasUserSelectedDateFormat = true;
      });
    }
  }

  Future<void> _loadSports() async {
    if (!mounted) return;

    setState(() {
      _isLoadingSports = true;
    });

    try {
      // Fetch all active sports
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
        setState(() {
          _isLoadingSports = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load sports: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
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

  @override
  void dispose() {
    country.removeListener(_onCountryChanged);
    for (final c in [
      firstName,
      lastName,
      email,
      pass,
      confirm,
      phone,
      address,
      address2,
      city,
      state,
      zipCode,
      country,
      officePhoneCode,
      officePhone,
      mobilePhoneCode,
      mobilePhone,
      companyWebsite,
    ]) {
      c.dispose();
    }
    _officePhoneFocus.dispose();
    _mobilePhoneFocus.dispose();
    super.dispose();
  }

  void _onCountryChanged() {
    if (_timeZones.isEmpty) return;
    final countryName = country.text.trim();
    if (countryName.isEmpty) {
      setState(() => _selectedTimeZone = null);
      return;
    }
    String? tzId = RegistrationConstants.countryToTimeZone[countryName];
    if (tzId == null) {
      final lower = countryName.toLowerCase();
      for (final e in RegistrationConstants.countryToTimeZone.entries) {
        if (e.key.toLowerCase() == lower) {
          tzId = e.value;
          break;
        }
      }
    }
    TimeZoneItem? match;
    if (tzId != null) {
      for (final tz in _timeZones) {
        if (tz.timeZone == tzId) {
          match = tz;
          break;
        }
      }
    }
    if (match == null) {
      final lower = countryName.toLowerCase();
      for (final tz in _timeZones) {
        if (tz.displayName.toLowerCase().contains(lower)) {
          match = tz;
          break;
        }
      }
    }
    if (mounted) setState(() => _selectedTimeZone = match);
  }

  Future<void> _loadTimeZones() async {
    if (!mounted) return;
    setState(() => _isLoadingTimeZones = true);
    try {
      final list = await _authRepository.getTimeZones();
      if (mounted) {
        setState(() {
          _timeZones = list;
          _isLoadingTimeZones = false;
        });
        _onCountryChanged();
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingTimeZones = false);
    }
  }

  String? _extractPhoneCode(String value) {
    if (value.isEmpty) return null;
    try {
      // Format is "id_phonecode", extract phonecode part
      final parts = value.split('_');
      if (parts.length >= 2) {
        return parts[1]; // Return the phonecode part
      }
    } catch (e) {
      debugPrint('Error extracting phone code: $e');
    }
    return null;
  }

  Future<void> _checkEmailVerification() async {
    final emailText = email.text.trim();
    if (emailText.isEmpty || Validators.email(emailText) != null) {
      return;
    }

    if (!mounted) return;

    setState(() {
      _isCheckingEmail = true;
      _emailError = null;
    });

    try {
      final response = await _authRepository.checkEmailVerification(emailText);
      if (mounted) {
        final isVerified =
            response.verified || response.message.toLowerCase() == 'email is verified';
        setState(() {
          _emailVerified = isVerified;
          _emailError = isVerified ? null : response.message;
          _lastVerificationMessage = response.message;
        });
        _emailKey.currentState?.validate();
      }
    } on ApiException catch (e) {
      if (mounted) {
        final isVerified = e.message.toLowerCase() == 'email is verified';
        setState(() {
          _emailVerified = isVerified;
          _emailError = isVerified ? null : e.message;
          _lastVerificationMessage = e.message;
        });
        _emailKey.currentState?.validate();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _emailVerified = false;
          _emailError = 'Failed to check email verification';
          _lastVerificationMessage = 'Failed to check email verification';
        });
        _emailKey.currentState?.validate();
      }
    } finally {
      if (mounted) {
        setState(() {
          _isCheckingEmail = false;
        });
      }
    }
  }

  Widget _buildSkeletonLoading() {
    return Row(
      children: List.generate(
        3,
        (index) => Expanded(
          child: Container(
            margin: const EdgeInsets.only(right: 8),
            height: 20,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
      ),
    );
  }

  bool _areOtherCompulsoryFieldsFilled() {
    final isOfficePhoneValid =
        officePhone.text.trim().isEmpty ||
        (officePhoneCode.text.trim().isNotEmpty &&
            Validators.phone(
                  officePhone.text,
                  countryCode: officePhoneCode.text,
                  field: 'Office number',
                ) ==
                null);

    final isMobilePhoneValid =
        mobilePhone.text.trim().isNotEmpty &&
        mobilePhoneCode.text.trim().isNotEmpty &&
        Validators.requiredPhone(
              mobilePhone.text,
              field: 'Mobile number',
              countryCode: mobilePhoneCode.text,
            ) ==
            null;

    final isWebsiteValid =
        companyWebsite.text.trim().isEmpty ||
        Validators.url(companyWebsite.text.trim()) == null;

    return firstName.text.trim().isNotEmpty &&
        Validators.required(firstName.text.trim(), field: 'First name') == null &&
        lastName.text.trim().isNotEmpty &&
        Validators.required(lastName.text.trim(), field: 'Last name') == null &&
        email.text.trim().isNotEmpty &&
        Validators.email(email.text.trim()) == null &&
        pass.text.trim().isNotEmpty &&
        Validators.password(pass.text.trim()) == null &&
        confirm.text.trim().isNotEmpty &&
        Validators.confirmPassword(confirm.text.trim(), pass.text.trim()) == null &&
        address.text.trim().isNotEmpty &&
        Validators.addressLine(address.text.trim()) == null &&
        city.text.trim().isNotEmpty &&
        state.text.trim().isNotEmpty &&
        zipCode.text.trim().isNotEmpty &&
        Validators.zipCode(zipCode.text.trim()) == null &&
        country.text.trim().isNotEmpty &&
        _selectedSports.isNotEmpty &&
        isMobilePhoneValid &&
        isOfficePhoneValid &&
        isWebsiteValid;
  }

  Future<void> _register() async {
    if (!_acceptTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please agree to the Terms of Service to continue.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _validationAttempted = true);

    // Validate phone number fields manually since their internal validator is disabled to prevent alignment shifts
    final isOfficePhoneValid =
        officePhone.text.trim().isEmpty ||
        (officePhoneCode.text.trim().isNotEmpty &&
            Validators.phone(
                  officePhone.text,
                  countryCode: officePhoneCode.text,
                  field: 'Office number',
                ) ==
                null);

    final isMobilePhoneValid =
        mobilePhone.text.trim().isNotEmpty &&
        mobilePhoneCode.text.trim().isNotEmpty &&
        Validators.requiredPhone(
              mobilePhone.text,
              field: 'Mobile number',
              countryCode: mobilePhoneCode.text,
            ) ==
            null;

    // Trigger visual validation highlights across the form
    _formKey.currentState?.validate();

    final otherCompulsoryFilled = _areOtherCompulsoryFieldsFilled();

    // When only Email is not verified and other compulsory fields are filled
    if (otherCompulsoryFilled && !_emailVerified) {
      if (_lastVerificationMessage == null) {
        await _checkEmailVerification();
        if (!mounted) return;
      }

      if (!_emailVerified) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Please verify the Email'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 4),
            ),
          );
        return;
      }
    }

    final isFormValid = _formKey.currentState!.validate();

    if (!isOfficePhoneValid || !isMobilePhoneValid || !isFormValid) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Please fill all the required fields'),
            backgroundColor: Colors.orange,
          ),
        );
      return;
    }

    if (officePhone.text.trim().isNotEmpty && officePhoneCode.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Please select country code for Office number'),
            backgroundColor: Colors.orange,
          ),
        );
      return;
    }
    if (mobilePhone.text.trim().isNotEmpty && mobilePhoneCode.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Please select country code for Mobile number'),
            backgroundColor: Colors.orange,
          ),
        );
      return;
    }

    // Check email verification before allowing sign up
    if (!_emailVerified) {
      // First check if email is verified
      await _checkEmailVerification();
      if (!mounted) return;

      if (!_emailVerified) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Please verify the Email'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 4),
            ),
          );
        return;
      }
    }

    if (!_acceptTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please accept the Terms and Conditions to proceed.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Create sign-up request
    final request = SignUpRequest(
      firstName: firstName.text.trim(),
      lastName: lastName.text.trim(),
      email: email.text.trim(),
      password: pass.text.trim(),
      sportsNames: _selectedSports,
      zipCode: zipCode.text.trim().isNotEmpty ? zipCode.text.trim() : null,
      city: city.text.trim().isNotEmpty ? city.text.trim() : null,
      state: state.text.trim().isNotEmpty ? state.text.trim() : null,
      country: country.text.trim().isNotEmpty ? country.text.trim() : null,
      addressLine1: address.text.trim().isNotEmpty ? address.text.trim() : null,
      addressLine2: address2.text.trim().isNotEmpty ? address2.text.trim() : null,
      officePhoneExt: _extractPhoneCode(officePhoneCode.text.trim()),
      officePhone: officePhone.text.trim().isNotEmpty ? officePhone.text.trim() : null,
      mobilePhoneExt: _extractPhoneCode(mobilePhoneCode.text.trim()),
      mobilePhone: mobilePhone.text.trim().isNotEmpty ? mobilePhone.text.trim() : null,
      companyWebsite: Validators.normalizeUrl(companyWebsite.text),
      timeZone: _selectedTimeZone?.timeZone,
      defaultDateFormat: _selectedDateFormat,
      acceptTermsAndConditions: _acceptTerms,
    );

    // Save sign-up address and contact details for downstream registration prefill
    await SignupDetailsHelper.saveSignupDetails(
      addressLine1: address.text.trim(),
      addressLine2: address2.text.trim(),
      city: city.text.trim(),
      state: state.text.trim(),
      zipCode: zipCode.text.trim(),
      country: country.text.trim(),
      timeZone: _selectedTimeZone?.timeZone,
      officePhoneExt: _extractPhoneCode(officePhoneCode.text.trim()),
      officePhone: officePhone.text.trim(),
      mobilePhoneExt: _extractPhoneCode(mobilePhoneCode.text.trim()),
      mobilePhone: mobilePhone.text.trim(),
      companyWebsite: Validators.normalizeUrl(companyWebsite.text),
      defaultDateFormat: _selectedDateFormat,
    );

    await ref.read(authStateProvider.notifier).signUp(request);

    if (!mounted) return;
    final authState = ref.read(authStateProvider);

    if (authState.isAuthenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Registration successful!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const RoleSelectionPage()),
      );
    } else if (authState.hasError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(authState.error ?? 'Registration failed'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  Widget _buildSportChip(String sport) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, right: 4),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              gradient: AppTheme.collapseArrowGradient,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white, width: 1.0),
            ),
            child: Text(
              sport,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ),
          Positioned(
            top: -4,
            right: -4,
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _selectedSports.remove(sport);
                });
                _sportsFieldKey.currentState?.didChange([..._selectedSports]);
              },
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  color: Color(0xFF1E2E3D),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, size: 8, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnifiedPhoneField({
    required TextEditingController codeController,
    required TextEditingController phoneController,
    required FocusNode focusNode,
    required String label,
    required String hint,
    required bool isRequired,
    required String? Function(String?) validator,
    required List<TextInputFormatter> inputFormatters,
    required bool hasError,
    required String? errorText,
    required void Function(String?) onCodeChanged,
    TextInputAction textInputAction = TextInputAction.next,
  }) {
    final fieldWidget = Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.5),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: hasError ? Colors.red : AppTheme.white, width: 1.0),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            PhoneCodeDropdown(
              value: codeController.text.isNotEmpty ? codeController.text : null,
              hasError: false,
              enabled: true,
              isFlat: true,
              onChanged: onCodeChanged,
            ),
            Expanded(
              child: TextFormField(
                controller: phoneController,
                focusNode: focusNode,
                keyboardType: TextInputType.phone,
                textInputAction: textInputAction,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.black,
                ),
                textAlignVertical: TextAlignVertical.center,
                inputFormatters: inputFormatters,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                onChanged: (_) {
                  setState(() {});
                },
                decoration: InputDecoration(
                  isDense: true,
                  hintText: hint,
                  hintStyle: TextStyle(
                    color: Colors.grey.shade400,
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                  ),
                  filled: false,
                  fillColor: Colors.transparent,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  errorStyle: const TextStyle(height: 0, fontSize: 0),
                  contentPadding: const EdgeInsets.only(
                    left: 0,
                    right: 8,
                    top: 0,
                    bottom: 0,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            fieldWidget,
            Positioned(
              top: 0,
              left: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  gradient: AppTheme.collapseArrowGradient,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.white, width: 1.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: RichText(
                  text: TextSpan(
                    text: label,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.onboardingActiveNavy,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.2,
                    ),
                    children: [
                      if (isRequired)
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
              ),
            ),
          ],
        ),
        if (hasError && errorText != null) ...[
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              errorText,
              style: TextStyle(color: Colors.red.shade700, fontSize: 8),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final isLoading = authState.isLoading;

    ref.listen<AsyncValue<SiteSettingData?>>(paymentSettingsServiceProvider, (_, next) {
      final defaultFmt = next.value?.defaultDateFormat;
      if (defaultFmt != null && defaultFmt.trim().isNotEmpty && mounted) {
        if (!_hasUserSelectedDateFormat) {
          setState(() {
            _selectedDateFormat = defaultFmt.trim();
          });
        }
      }
    });

    return SingleChildScrollView(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_acceptTerms) ...[
              Container(
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppTheme.black,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.white, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.5),
                      blurRadius: 10,
                      offset: const Offset(5, 4),
                      spreadRadius: 0,
                    ),
                  ],
                ),
                child: const Text(
                  'NEW USER',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (!_acceptTerms)
              TermsInlineCard(
                isDownloading: _isDownloading,
                downloadProgress: _downloadProgress,
                onDownload: () async {
                  if (_isDownloading) return;
                  setState(() {
                    _isDownloading = true;
                  });
                  var termsState = ref.read(termsOfServiceProvider);
                  var rawUrl = termsState.value?.pdfUrl;
                  if (rawUrl == null || rawUrl.isEmpty || termsState.isRefreshing) {
                    final fresh = await ref.refresh(termsOfServiceProvider.future);
                    rawUrl = fresh?.pdfUrl;
                    termsState = ref.read(termsOfServiceProvider);
                  }
                  final url = (rawUrl != null && rawUrl.isNotEmpty)
                      ? rawUrl
                      : (termsState.value?.docUrl ?? '');
                  final pdfOriginalName = termsState.value?.pdfOriginalName;
                  final fileName = (pdfOriginalName != null && pdfOriginalName.isNotEmpty)
                      ? pdfOriginalName
                      : (termsState.value?.pdfName ?? 'TermsOfService.pdf');
                  if (url.isNotEmpty) {
                    await _downloadFile(url, fileName);
                  } else {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Terms PDF is not available at the moment.'),
                        ),
                      );
                      setState(() {
                        _isDownloading = false;
                      });
                    }
                  }
                },
                onCancel: () {
                  showDialog(
                    context: context,
                    builder: (BuildContext context) {
                      return Dialog(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        backgroundColor: Colors.transparent,
                        insetPadding: const EdgeInsets.symmetric(
                          horizontal: 32,
                          vertical: 24,
                        ),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                          decoration: BoxDecoration(
                            gradient: AppTheme.inactiveTabGradient,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.white, width: 1.5),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.12),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Title
                              const Text(
                                'Exit Registration?',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1E293B),
                                  fontFamily: 'Work Sans',
                                ),
                              ),
                              const SizedBox(height: 16),
                              // Inner Message box
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 18,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.45),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: Colors.grey.shade300,
                                    width: 1.0,
                                  ),
                                ),
                                child: const Text(
                                  'We will miss you to connect with our Universal Sport Club Members.\n\nAre you sure you want to exit from the registration?',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF0F172A),
                                    height: 1.4,
                                    fontFamily: 'Work Sans',
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),
                              // Buttons
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  GestureDetector(
                                    onTap: () {
                                      Navigator.of(context).pop();
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Please Agree the terms to continue Registration',
                                          ),
                                          backgroundColor: Colors.orange,
                                        ),
                                      );
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 26,
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: AppTheme.inactiveTabGradient,
                                        borderRadius: BorderRadius.circular(30),
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 1.0,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.25),
                                            blurRadius: 4,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: const Text(
                                        'No',
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF0F172A),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  GestureDetector(
                                    onTap: () {
                                      Navigator.of(context).pop();
                                      SystemNavigator.pop();
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 26,
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF22284F),
                                        borderRadius: BorderRadius.circular(30),
                                        border: Border.all(
                                          color: const Color(0xFF22284F),
                                          width: 1.0,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.25),
                                            blurRadius: 4,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: const Text(
                                        'Yes',
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.bold,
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
                      );
                    },
                  );
                },
                onAgree: () {
                  setState(() {
                    _acceptTerms = true;
                  });
                },
              ),

            if (_acceptTerms) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: RoundedTextField(
                      controller: firstName,
                      label: 'First Name',
                      isRequired: true,
                      hint: 'First Name',
                      validator: (v) => Validators.required(v, field: 'First name'),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r"[a-zA-Z\s\-']")),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: RoundedTextField(
                      controller: lastName,
                      label: 'Last Name',
                      isRequired: true,
                      hint: 'Last Name',
                      validator: (v) => Validators.required(v, field: 'Last name'),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r"[a-zA-Z\s\-']")),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: RoundedTextField(
                      key: const ValueKey('signup_email_field'),
                      fieldKey: _emailKey,
                      controller: email,
                      label: 'Email Address',
                      isRequired: true,
                      hint: 'Enter email address',
                      keyboardType: TextInputType.emailAddress,
                      validator: (v) {
                        final baseValidation = Validators.email(v);
                        if (baseValidation != null) return baseValidation;
                        return _emailError;
                      },
                      suffix: _isCheckingEmail
                          ? const UnconstrainedBox(
                              child: Padding(
                                padding: EdgeInsets.only(right: 8),
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Color(0xFF233547),
                                  ),
                                ),
                              ),
                            )
                          : _emailVerified
                          ? const UnconstrainedBox(
                              child: Padding(
                                padding: EdgeInsets.only(right: 8),
                                child: Icon(
                                  Icons.check_circle,
                                  color: Colors.green,
                                  size: 20,
                                ),
                              ),
                            )
                          : null,
                      onChanged: (value) {
                        setState(() {
                          if (_emailVerified) {
                            _emailVerified = false; // reset if user edits email
                          }
                          _showVerifyWidget = false;
                          _emailError = null;
                          _lastVerificationMessage = null;
                        });
                        // Check email verification when email changes (debounced)
                        final emailValue = value.trim();
                        Future.delayed(const Duration(milliseconds: 800), () {
                          if (mounted && email.text.trim() == emailValue) {
                            _checkEmailVerification();
                          }
                        });
                      },
                    ),
                  ),
                  if (!_emailVerified) ...[
                    const SizedBox(width: 12),
                    Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: SizedBox(
                        height: 45,
                        child: ElevatedButton(
                          onPressed: (_isCheckingEmail || _showVerifyWidget)
                              ? null
                              : () async {
                                  final emailText = email.text.trim();
                                  final emailFormatError = Validators.email(emailText);
                                  if (emailFormatError != null) {
                                    setState(() {
                                      _emailError = emailFormatError;
                                    });
                                    _emailKey.currentState?.validate();
                                    return;
                                  }

                                  // If email hasn't been checked yet, force check now
                                  if (_lastVerificationMessage == null) {
                                    await _checkEmailVerification();
                                  }

                                  if (_emailVerified) {
                                    setState(() {
                                      _emailError = null;
                                      _showVerifyWidget = false;
                                    });
                                    _emailKey.currentState?.validate();
                                    return;
                                  }

                                  // Proceed with OTP verification for unverified / not found emails
                                  setState(() {
                                    _emailError = null;
                                    _showVerifyWidget = true;
                                    _verifyClickCount++;
                                  });
                                  _emailKey.currentState?.validate();
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.onboardingActiveNavy,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: AppTheme.onboardingActiveNavy
                                .withValues(alpha: 0.4),
                            disabledForegroundColor: Colors.white.withValues(alpha: 0.6),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            minimumSize: const Size(0, 45),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: BorderSide(
                                color: (_isCheckingEmail || _showVerifyWidget)
                                    ? Colors.white.withValues(alpha: 0.4)
                                    : AppTheme.white,
                                width: 1,
                              ),
                            ),
                            elevation: (_isCheckingEmail || _showVerifyWidget) ? 0 : 2,
                            shadowColor: AppTheme.onboardingActiveNavy.withValues(
                              alpha: 0.3,
                            ),
                          ),
                          child: const Text(
                            'VERIFY',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              if (_showVerifyWidget) ...[
                VerifyEmailWidget(
                  key: ValueKey('${email.text.trim()}_$_verifyClickCount'),
                  email: email.text.trim(),
                  onVerified: () {
                    setState(() {
                      _emailVerified = true;
                      _emailError = null;
                      _showVerifyWidget = false;
                    });
                    _emailKey.currentState?.validate();
                  },
                  onCancel: () {
                    setState(() {
                      _showVerifyWidget = false;
                    });
                  },
                ),
                const SizedBox(height: 12),
              ],
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: PasswordField(
                      controller: pass,
                      label: 'Password',
                      isRequired: true,
                      hint: 'Enter password',
                      validator: Validators.password,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PasswordField(
                      controller: confirm,
                      label: 'Confirm Password',
                      isRequired: true,
                      hint: 'Re-enter password',
                      validator: (v) => Validators.confirmPassword(v, pass.text.trim()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 20, bottom: 8),
                    padding: const EdgeInsets.fromLTRB(8, 42, 8, 16),
                    decoration: BoxDecoration(
                      gradient: AppTheme.collapseArrowGradient,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.white, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.15),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RoundedTextField(
                          controller: address,
                          label: 'Address 1',
                          isRequired: true,
                          hint: 'Enter address line 1',
                          validator: (v) => Validators.addressLine(v),
                        ),
                        const SizedBox(height: 12),
                        RoundedTextField(
                          controller: address2,
                          label: 'Address 2',
                          hint: 'Enter address line 2',
                        ),
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: CitySearchField(
                                cityController: city,
                                stateController: state,
                                countryController: country,
                                label: 'City',
                                isRequired: true,
                                validator: (v) => (v == null || v.trim().isEmpty)
                                    ? 'Please enter City'
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: RoundedTextField(
                                controller: state,
                                label: 'State',
                                hint: 'State',
                                enabled: true,
                                readOnly: true,
                                isRequired: true,
                                validator: (v) => (v == null || v.trim().isEmpty)
                                    ? 'Please enter State'
                                    : null,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: RoundedTextField(
                                controller: zipCode,
                                label: 'Zip Code',
                                hint: 'Enter zip code',
                                keyboardType: TextInputType.number,
                                isRequired: true,
                                validator: (v) => Validators.zipCode(v),
                                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: RoundedTextField(
                                controller: country,
                                label: 'Country',
                                hint: 'Country',
                                enabled: true,
                                readOnly: true,
                                isRequired: true,
                                validator: (v) => (v == null || v.trim().isEmpty)
                                    ? 'Please enter Country'
                                    : null,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 16),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.5),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppTheme.white, width: 1.5),
                                ),
                                child: _isLoadingTimeZones
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Color(0xFF233547),
                                        ),
                                      )
                                    : GestureDetector(
                                        onTap: _timeZones.isEmpty
                                            ? null
                                            : _showTimeZoneSelection,
                                        child: Container(
                                          color: Colors.transparent,
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  _selectedTimeZone?.displayName ??
                                                      'Select time zone',
                                                  style: TextStyle(
                                                    fontFamily: 'Poppins',
                                                    fontSize: 12,
                                                    fontWeight: _selectedTimeZone != null
                                                        ? FontWeight.w500
                                                        : FontWeight.w400,
                                                    color: _selectedTimeZone != null
                                                        ? Colors.black87
                                                        : Colors.grey.shade500,
                                                  ),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                              const Icon(
                                                Icons.keyboard_arrow_down_rounded,
                                                color: Colors.black54,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                            Positioned(
                              top: 0,
                              left: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  gradient: AppTheme.collapseArrowGradient,
                                  borderRadius: BorderRadius.circular(6),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.1),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: const Text(
                                  'Time Zone',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.onboardingActiveNavy,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 8,
                    left: 20,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF233547),
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 6,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Text(
                        'Address',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 20, bottom: 8),
                    padding: const EdgeInsets.fromLTRB(8, 42, 8, 16),
                    decoration: BoxDecoration(
                      gradient: AppTheme.collapseArrowGradient,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.white, width: 1),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.15),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _buildUnifiedPhoneField(
                                codeController: officePhoneCode,
                                phoneController: officePhone,
                                focusNode: _officePhoneFocus,
                                label: 'Office Number',
                                hint: 'Office number',
                                isRequired: false,
                                validator: (v) {
                                  if (v != null &&
                                      v.trim().isNotEmpty &&
                                      officePhoneCode.text.trim().isEmpty) {
                                    return 'Please enter valid Office Number (select a country code)';
                                  }
                                  return Validators.phone(
                                    v,
                                    countryCode: officePhoneCode.text,
                                    field: 'Office Number',
                                  );
                                },
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(12),
                                ],
                                hasError:
                                    _validationAttempted &&
                                    ((officePhone.text.trim().isNotEmpty &&
                                            officePhoneCode.text.trim().isEmpty) ||
                                        Validators.phone(
                                              officePhone.text,
                                              countryCode: officePhoneCode.text,
                                              field: 'Office number',
                                            ) !=
                                            null),
                                errorText: _validationAttempted
                                    ? (officePhone.text.trim().isNotEmpty &&
                                              officePhoneCode.text.trim().isEmpty
                                          ? 'Please enter valid Office Number (select a country code)'
                                          : Validators.phone(
                                              officePhone.text,
                                              countryCode: officePhoneCode.text,
                                              field: 'Office Number',
                                            ))
                                    : null,
                                onCodeChanged: (value) {
                                  officePhoneCode.text = value ?? '';
                                  _officePhoneFocus.requestFocus();
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildUnifiedPhoneField(
                                codeController: mobilePhoneCode,
                                phoneController: mobilePhone,
                                focusNode: _mobilePhoneFocus,
                                label: 'Mobile Number',
                                hint: 'Mobile number',
                                isRequired: true,
                                validator: (v) {
                                  if (v != null &&
                                      v.trim().isNotEmpty &&
                                      mobilePhoneCode.text.trim().isEmpty) {
                                    return 'Please enter valid Mobile Number (select a country code)';
                                  }
                                  return Validators.requiredPhone(
                                    v,
                                    field: 'Mobile Number',
                                    countryCode: mobilePhoneCode.text,
                                  );
                                },
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(12),
                                ],
                                hasError:
                                    _validationAttempted &&
                                    (mobilePhone.text.trim().isEmpty ||
                                        (mobilePhone.text.trim().isNotEmpty &&
                                            mobilePhoneCode.text.trim().isEmpty) ||
                                        Validators.requiredPhone(
                                              mobilePhone.text,
                                              field: 'Mobile Number',
                                              countryCode: mobilePhoneCode.text,
                                            ) !=
                                            null),
                                errorText: _validationAttempted
                                    ? (mobilePhone.text.trim().isEmpty
                                          ? 'Please enter Mobile Number'
                                          : (mobilePhone.text.trim().isNotEmpty &&
                                                    mobilePhoneCode.text.trim().isEmpty
                                                ? 'Please enter valid Mobile Number (select a country code)'
                                                : Validators.requiredPhone(
                                                    mobilePhone.text,
                                                    field: 'Mobile Number',
                                                    countryCode: mobilePhoneCode.text,
                                                  )))
                                    : null,
                                onCodeChanged: (value) {
                                  mobilePhoneCode.text = value ?? '';
                                  _mobilePhoneFocus.requestFocus();
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Tooltip(
                                message: companyWebsite.text.trim(),
                                triggerMode: TooltipTriggerMode.longPress,
                                showDuration: const Duration(seconds: 3),
                                child: RoundedTextField(
                                  controller: companyWebsite,
                                  label: 'Company Website',
                                  hint: 'e.g. google.com',
                                  keyboardType: TextInputType.url,
                                  validator: Validators.url,
                                  textInputAction: TextInputAction.next,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(top: 16),
                                    child: Container(
                                      width: double.infinity,
                                      height: 42,
                                      padding: const EdgeInsets.only(left: 12, right: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.5),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: AppTheme.white,
                                          width: 1.0,
                                        ),
                                      ),
                                      child: GestureDetector(
                                        onTap: _showDateFormatSelection,
                                        child: Container(
                                          color: Colors.transparent,
                                          alignment: Alignment.centerLeft,
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  _selectedDateFormat ??
                                                      'Select date format',
                                                  style: TextStyle(
                                                    fontFamily: 'Poppins',
                                                    fontSize: 10,
                                                    fontWeight:
                                                        _selectedDateFormat != null
                                                        ? FontWeight.w500
                                                        : FontWeight.w400,
                                                    color: _selectedDateFormat != null
                                                        ? Colors.black87
                                                        : Colors.grey.shade400,
                                                  ),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                              const Icon(
                                                Icons.keyboard_arrow_down_rounded,
                                                color: Colors.black54,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 0,
                                    left: 8,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: AppTheme.collapseArrowGradient,
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 1.0,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(0.1),
                                            blurRadius: 4,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: const Text(
                                        'Date Format',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: AppTheme.onboardingActiveNavy,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 0.2,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 8,
                    left: 20,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF233547),
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 6,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Text(
                        'Contact Details',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              FormField<List<String>>(
                key: _sportsFieldKey,
                initialValue: _selectedSports,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                validator: (selected) {
                  if (selected == null || selected.isEmpty) {
                    return 'Please select at least one sport';
                  }
                  return null;
                },
                builder: (formFieldState) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 16),
                            child: InkWell(
                              onTap: _isLoadingSports
                                  ? null
                                  : () async {
                                      if (_allSports.isEmpty) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'No sports available. Please try again later.',
                                            ),
                                            backgroundColor: Colors.orange,
                                          ),
                                        );
                                        return;
                                      }
                                      final result =
                                          await showModalBottomSheet<List<String>>(
                                            context: context,
                                            isScrollControlled: true,
                                            backgroundColor: Colors.transparent,
                                            builder: (ctx) => SportsMultiSelect(
                                              allSports: _allSports,
                                              initialSelected: _selectedSports,
                                            ),
                                          );
                                      if (result != null) {
                                        setState(() {
                                          _selectedSports
                                            ..clear()
                                            ..addAll(result);
                                        });
                                        formFieldState.didChange([..._selectedSports]);
                                      }
                                    },
                              child: Container(
                                width: double.infinity,
                                constraints: const BoxConstraints(minHeight: 48),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.5),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: formFieldState.hasError
                                        ? Colors.red
                                        : AppTheme.white,
                                    width: 1.0,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: _isLoadingSports
                                          ? _buildSkeletonLoading()
                                          : Wrap(
                                              spacing: 8,
                                              runSpacing: 8,
                                              crossAxisAlignment:
                                                  WrapCrossAlignment.center,
                                              children: _selectedSports.isNotEmpty
                                                  ? _selectedSports
                                                        .map((s) => _buildSportChip(s))
                                                        .toList()
                                                  : [
                                                      const Text(
                                                        'Select sports',
                                                        style: TextStyle(
                                                          color: Colors.grey,
                                                          fontSize: 12,
                                                        ),
                                                      ),
                                                    ],
                                            ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Icon(
                                      Icons.arrow_drop_down,
                                      color: Colors.black,
                                      size: 20,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 0,
                            left: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                gradient: AppTheme.collapseArrowGradient,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: formFieldState.hasError
                                      ? Colors.red
                                      : Colors.white,
                                  width: 1.0,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.1),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: RichText(
                                text: const TextSpan(
                                  text: 'Sports',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.onboardingActiveNavy,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.2,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: ' *',
                                      style: TextStyle(color: Colors.red),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (formFieldState.hasError)
                        Padding(
                          padding: const EdgeInsets.only(left: 4, top: 2),
                          child: Text(
                            formFieldState.errorText ?? '',
                            style: TextStyle(color: Colors.red.shade700, fontSize: 8),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
            const SizedBox(height: 16),
            const SizedBox(height: 20),
            if (_acceptTerms)
              Container(
                height: 50,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.roleChipActiveStart, AppTheme.roleChipActiveEnd],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: Colors.black, width: 1.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.25),
                      blurRadius: 4,
                      offset: const Offset(0, 4),
                      spreadRadius: 0,
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: isLoading ? null : _register,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Register',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            SizedBox(width: 8),
                            Icon(Icons.login, size: 18),
                          ],
                        ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
