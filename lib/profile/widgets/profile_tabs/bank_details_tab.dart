import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/core/services/payment_settings_service.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/shared/widgets/snack_bar_utils.dart';

import '../../../auth/providers/auth_provider.dart';
import '../../../auth/providers/bank_details_provider.dart';
import '../../../auth/repository/auth_repository.dart';
import '../../../auth/screens/registration/forms/corporate_registration_page.dart';
import '../../../auth/utils/card_formatters.dart';
import '../../../core/exceptions/api_exception.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/services/stripe_connect_service.dart';
import 'sub_widgets/club_stripe_onboarding_card.dart';
import 'sub_widgets/delete_credit_card_dialog.dart';
import 'sub_widgets/stripe_onboarding_profile_section.dart';
import '../../services/stripe_manual_download_service.dart';
import 'package:smart_sports/core/widgets/loading_widget.dart';

class BankDetailsTab extends ConsumerStatefulWidget {
  final Color roleColor;
  final bool isMobile;
  final bool isEditMode;
  final VoidCallback? onSave;
  final bool isCorporate;

  const BankDetailsTab({
    super.key,
    required this.roleColor,
    required this.isMobile,
    this.isEditMode = true,
    this.onSave,
    this.isCorporate = false,
  });

  @override
  ConsumerState<BankDetailsTab> createState() => BankDetailsTabState();
}

class BankDetailsTabState extends ConsumerState<BankDetailsTab> {
  // Bank Details Controllers
  final _accountNameController = TextEditingController();
  final _bankNameController = TextEditingController();
  final _branchNameController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _swiftCodeController = TextEditingController();
  final _ifscCodeController = TextEditingController();
  final _stripeIdController = TextEditingController();
  final _stripeSecretKeyController = TextEditingController();
  final _paypalIdController = TextEditingController();
  final _paypalUrlController = TextEditingController();
  final _zelleIdController = TextEditingController();

  final List<Map<String, dynamic>> _creditCards = [];

  final _formKey = GlobalKey<FormState>();

  String _accountType = 'SAVING';
  File? _bankPassbookImage;
  String? _bankPassbookUrl; // URL from API
  final ImagePicker _imagePicker = ImagePicker();
  final AuthRepository _authRepository = AuthRepository();
  bool _hasPopulated = false;
  bool _isSavingBankDetails = false;
  bool _isAddingCard = false;
  bool _isRemovingPassbook = false;
  bool _isPickingImage = false;
  bool _validationAttempted = false;
  bool _isDirty = false;

  // Stripe Onboarding State
  bool _isStripeConnected = false;
  bool _isConnectingStripe = false;
  List<ClubBranchStripeItem> _clubBranches = [];
  StripeBranchPaymentMethod _clubPaymentMethod =
      StripeBranchPaymentMethod.separateAccountForEach;
  bool _hasCheckedBranches = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndLoadClubBranches();
      _checkProfileStripeStatus();
    });
  }

  /// For non-club roles, check Stripe status from user profile (/user-profile/$id)
  /// as fallback when bank-details data.stripeId is empty.
  Future<void> _checkProfileStripeStatus() async {
    final user = ref.read(currentUserProvider);
    final signInUser = ref.read(authStateProvider).signInResponse?.user;
    if (user == null && signInUser == null) return;
    final role = (user?.role ?? signInUser?.userRole ?? '').toLowerCase();
    if (role == 'club') return; // Club uses branches

    // 1. Check cached profile from currentUserProvider or signInResponse:
    // Both conditions true: stripe_account_id is present AND is_account_onboarding == 1
    final cachedStripeId =
        (user?.stripeAccountId ?? signInUser?.stripeAccountId ?? '').trim();
    final cachedOnboarding =
        user?.isAccountOnboarding ?? signInUser?.isAccountOnboarding;
    final isCachedOnboarded =
        cachedStripeId.isNotEmpty && cachedOnboarding == 1;

    if (isCachedOnboarded) {
      if (mounted) {
        setState(() {
          _isStripeConnected = true;
          if (_stripeIdController.text.trim().isEmpty) {
            _stripeIdController.text = cachedStripeId;
          }
        });
      }
      return;
    }

    // 2. Fetch fresh profile from GET /user-profile/$userId
    final userId = user?.id ?? signInUser?.id;
    if (userId != null) {
      try {
        final profile = await _authRepository.getProfile(userId);
        if (!mounted) return;
        final profileStripeId = (profile.stripeAccountId ?? '').trim();
        final profileOnboarding = profile.isAccountOnboarding;
        final isOnboarded =
            profileStripeId.isNotEmpty && profileOnboarding == 1;
        if (isOnboarded) {
          setState(() {
            _isStripeConnected = true;
            if (_stripeIdController.text.trim().isEmpty) {
              _stripeIdController.text = profileStripeId;
            }
          });
          return;
        }
      } catch (e) {
        debugPrint('⚠️ Error fetching /user-profile stripe status: $e');
      }
    }

    // 3. Fallback: Call API 3 (/accounts/verify-onboard) to refresh onboarding status
    try {
      final isVerified = await ref.read(stripeConnectServiceProvider).checkOnboardingStatus();
      if (isVerified && mounted) {
        setState(() {
          _isStripeConnected = true;
        });
        ref.read(authStateProvider.notifier).markAccountOnboarded();
      }
    } catch (_) {}
  }

  Future<void> _checkAndLoadClubBranches() async {
    if (_hasCheckedBranches) return;
    final user = ref.read(currentUserProvider);
    final role = (user?.role ?? '').toLowerCase();
    if (role == 'club') {
      _hasCheckedBranches = true;
      try {
        final payload = await _authRepository.getProfileBranches();
        final rawBranches = payload['branches'];
        if (rawBranches is List && rawBranches.isNotEmpty) {
          if (!mounted) return;
          setState(() {
            _clubBranches = rawBranches.map((b) {
              final m = Map<String, dynamic>.from(b as Map);
              final id = m['id'] is num
                  ? (m['id'] as num).toInt()
                  : int.tryParse('${m['id']}') ?? 0;
              final name =
                  (m['club_name'] ?? m['name'] ?? 'Branch $id').toString();
              final branchOnboarding = m['is_account_onboarding'];
              final isOnboardingDone = branchOnboarding == 1 ||
                  branchOnboarding == '1' ||
                  branchOnboarding == true;
              final isConn = isOnboardingDone;
              final directCountry = m['country']?.toString().trim();
              final nestedAddrCountry = m['address'] is Map
                  ? m['address']['country']?.toString().trim()
                  : null;
              final altBranchCountry =
                  (m['branch_country'] ?? m['address_country'])
                      ?.toString()
                      .trim();
              final branchCountry = (directCountry != null &&
                      directCountry.isNotEmpty &&
                      directCountry != 'null')
                  ? directCountry
                  : (nestedAddrCountry != null &&
                          nestedAddrCountry.isNotEmpty &&
                          nestedAddrCountry != 'null')
                      ? nestedAddrCountry
                      : (altBranchCountry != null &&
                              altBranchCountry.isNotEmpty &&
                              altBranchCountry != 'null')
                          ? altBranchCountry
                          : null;
              return ClubBranchStripeItem(
                id: id,
                branchName: name,
                isConnected: isConn,
                country: branchCountry,
              );
            }).toList();
          });
          return;
        }
      } catch (_) {}

      // Fallback default branches for Club role preview if empty
      if (mounted && _clubBranches.isEmpty) {
        setState(() {
          _clubBranches = [
            const ClubBranchStripeItem(
              id: 1,
              branchName: 'Branch 1',
              isConnected: true,
            ),
            const ClubBranchStripeItem(
              id: 2,
              branchName: 'Branch 2',
              isConnected: true,
            ),
            const ClubBranchStripeItem(
              id: 3,
              branchName: 'Branch 3',
              isConnected: true,
            ),
          ];
        });
      }
    }
  }

  /// True if the user has modified any bank field since the last load or save.
  bool get isDirty => _isDirty;

  void _markDirty() {
    if (!_isDirty) setState(() => _isDirty = true);
  }

  String? Function(String?)? get _requiredValidator =>
      (v) => (v == null || v.trim().isEmpty) ? 'This field is required' : null;

  @override
  void dispose() {
    for (final card in _creditCards) {
      (card['cardNumberController'] as TextEditingController?)?.dispose();
      (card['nameOnCardController'] as TextEditingController?)?.dispose();
      (card['expiryDateController'] as TextEditingController?)?.dispose();
    }
    _accountNameController.dispose();
    _bankNameController.dispose();
    _branchNameController.dispose();
    _accountNumberController.dispose();
    _swiftCodeController.dispose();
    _ifscCodeController.dispose();
    _stripeIdController.dispose();
    _stripeSecretKeyController.dispose();
    _paypalIdController.dispose();
    _paypalUrlController.dispose();
    _zelleIdController.dispose();
    super.dispose();
  }

  /// Populate controllers with API data (called once)
  void _populateFromCombinedData(BankDetailsCombinedData combinedData) {
    final data = combinedData.bankDetails;
    final paymentMethods = combinedData.stripePaymentMethods;

    final hasIncomingValues = [
      data.accountName,
      data.bankName,
      data.branchName,
      data.accountType,
      data.accountNumber,
      data.swiftCode,
      data.ifscCode,
      data.stripeId,
      data.stripeSecretKey,
      data.paypalId,
      data.paypalUrl,
      data.zelleId,
      data.bankPassbook,
    ].any((v) => (v ?? '').toString().trim().isNotEmpty) || paymentMethods.isNotEmpty;

    // If API returned an "empty" object and no cards, don't lock population forever.
    if (!hasIncomingValues) return;

    final controllersAreEmpty =
        [
          _accountNameController.text,
          _bankNameController.text,
          _branchNameController.text,
          _accountNumberController.text,
          _swiftCodeController.text,
          _ifscCodeController.text,
          _stripeIdController.text,
          _stripeSecretKeyController.text,
          _paypalIdController.text,
          _paypalUrlController.text,
          _zelleIdController.text,
        ].every((t) => t.trim().isEmpty) &&
        (_bankPassbookUrl == null || _bankPassbookUrl!.trim().isEmpty) &&
        _creditCards.isEmpty;

    // Avoid overwriting user edits, but allow re-population if fields are still empty.
    if (_hasPopulated && !controllersAreEmpty) return;
    _hasPopulated = true;

    _accountNameController.text = data.accountName ?? '';
    _bankNameController.text = data.bankName ?? '';
    _branchNameController.text = data.branchName ?? '';
    _accountNumberController.text = data.accountNumber ?? '';
    _swiftCodeController.text = data.swiftCode ?? '';
    _ifscCodeController.text = data.ifscCode ?? '';
    _stripeIdController.text = data.stripeId ?? '';
    _stripeSecretKeyController.text = data.stripeSecretKey ?? '';
    if ((data.stripeId ?? '').trim().isNotEmpty) {
      _isStripeConnected = true;
    } else {
      // Fallback: check profile response (/user-profile/$id) or signInResponse
      // Both conditions true: stripe_account_id has value AND is_account_onboarding == 1
      final currentUser = ref.read(currentUserProvider);
      final signInUser = ref.read(authStateProvider).signInResponse?.user;
      final effectiveStripeId =
          (currentUser?.stripeAccountId ?? signInUser?.stripeAccountId ?? '')
              .trim();
      final effectiveOnboarding =
          currentUser?.isAccountOnboarding ?? signInUser?.isAccountOnboarding;
      final isProfileOnboarded =
          effectiveStripeId.isNotEmpty && effectiveOnboarding == 1;
      if (isProfileOnboarded) {
        _isStripeConnected = true;
        if (_stripeIdController.text.trim().isEmpty) {
          _stripeIdController.text = effectiveStripeId;
        }
      }
    }
    _paypalIdController.text = data.paypalId ?? '';
    _paypalUrlController.text = data.paypalUrl ?? '';
    _zelleIdController.text = data.zelleId ?? '';

    if (data.accountType != null && data.accountType!.isNotEmpty) {
      final normalized = data.accountType!.toUpperCase();
      if (['SAVING', 'CURRENT'].contains(normalized)) {
        _accountType = normalized;
      }
    }

    // Prefer full URL when API provides it; fallback to legacy field.
    _bankPassbookUrl =
        (data.bankPassbookUrl != null && data.bankPassbookUrl!.trim().isNotEmpty)
        ? data.bankPassbookUrl
        : data.bankPassbook;

    // Populate credit cards from Stripe payment methods if available
    if (paymentMethods.isNotEmpty) {
      for (final card in _creditCards) {
        (card['cardNumberController'] as TextEditingController?)?.dispose();
        (card['nameOnCardController'] as TextEditingController?)?.dispose();
        (card['expiryDateController'] as TextEditingController?)?.dispose();
      }
      _creditCards.clear();

      for (int i = 0; i < paymentMethods.length; i++) {
        final pm = paymentMethods[i];
        final cardLast4 = pm.cardLast4 ?? '';
        final cardNumberText = cardLast4.isNotEmpty ? '•••• •••• •••• $cardLast4' : '';

        String expiryText = '';
        if (pm.cardExpMonth != null && pm.cardExpYear != null) {
          final monthStr = pm.cardExpMonth.toString().padLeft(2, '0');
          final yearStr = (pm.cardExpYear! % 100).toString().padLeft(2, '0');
          expiryText = '$monthStr/$yearStr';
        }

        _creditCards.add({
          'id': pm.id ?? (i + 1),
          'stripePaymentMethodId': pm.stripePaymentMethodId,
          'stripeCustomerId': pm.stripeCustomerId,
          'cardNumberController': TextEditingController(text: cardNumberText),
          'nameOnCardController': TextEditingController(text: pm.customerName ?? ''),
          'expiryDateController': TextEditingController(text: expiryText),
          'isDefault': i == 0,
          'cardBrand': pm.cardBrand,
        });
      }
    }
  }

  /// Save bank details to API.
  ///
  /// Returns an empty list on success, or a list of human-readable error
  /// messages on failure. When [showFeedback] is true (the default) a
  /// SnackBar is also shown; pass `false` when the caller handles feedback.
  Future<List<String>> saveBankDetails({bool showFeedback = true}) async {
    // Client-side validation — avoids a round-trip when required fields are empty
    setState(() => _validationAttempted = true);
    if (_formKey.currentState?.validate() == false) {
      const message = 'Please fill in all required bank detail fields.';
      if (mounted && showFeedback) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(message),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
      return [message];
    }

    if (_isSavingBankDetails) return [];
    setState(() => _isSavingBankDetails = true);

    try {
      final fields = <String, String>{
        'account_name': _accountNameController.text,
        'bank_name': _bankNameController.text,
        'branch_name': _branchNameController.text,
        'account_type': _accountType.toLowerCase(),
        'account_number': _accountNumberController.text,
        'swift_code': _swiftCodeController.text,
        'ifsc_code': _ifscCodeController.text,
        'stripe_id': _stripeIdController.text,
        'stripe_secret_key': _stripeSecretKeyController.text,
        'paypal_id': _paypalIdController.text,
        'paypal_url': _paypalUrlController.text,
        'zelle_id': _zelleIdController.text,
      };

      final authService = ref.read(authServiceProvider);
      final response = await authService.saveBankDetails(
        fields: fields,
        bankPassbookFile: _bankPassbookImage,
      );

      if (mounted) {
        if (response.success) {
          _isDirty = false;

          if (showFeedback) {
            final msg = response.message.trim().isNotEmpty
                ? response.message
                : 'Bank details saved successfully';
            SnackBarUtils.showSuccess(context, message: msg);
          }
          return [];
        } else {
          final errMsg = response.message.trim().isNotEmpty
              ? response.message
              : 'Failed to save bank details';
          if (showFeedback) {
            SnackBarUtils.showError(context, message: errMsg);
          }
          return [errMsg];
        }
      }

      return [];
    } on ApiException catch (e) {
      final errors = <String>[];
      if (e.errors != null && e.errors!.isNotEmpty) {
        for (final entry in e.errors!.entries) {
          final value = entry.value;
          if (value is List) {
            errors.addAll(value.map((v) => v.toString()));
          } else {
            errors.add(value.toString());
          }
        }
      }
      if (errors.isEmpty) errors.add(e.message);

      if (mounted && showFeedback) {
        SnackBarUtils.showError(context, message: errors.join('\n'));
      }

      return errors;
    } catch (e) {
      final message = 'Error saving bank details: $e';
      if (mounted && showFeedback) {
        SnackBarUtils.showError(context, message: message);
      }
      return [message];
    } finally {
      if (mounted) setState(() => _isSavingBankDetails = false);
    }
  }

  Future<void> _addCreditCardForCorporate() async {
    if (_isAddingCard) return;
    setState(() => _isAddingCard = true);

    try {
      // Step 1: Ensure Stripe publishable key is initialized
      final paymentSettings = ref.read(paymentSettingsServiceProvider);
      if (Stripe.publishableKey.isEmpty &&
          paymentSettings.value?.stripeApiKey != null &&
          paymentSettings.value!.stripeApiKey!.isNotEmpty) {
        Stripe.publishableKey = paymentSettings.value!.stripeApiKey!;
        await Stripe.instance.applySettings();
      }

      // Step 2: Call API to initiate payment setup (create setup intent)
      final authRepo = ref.read(authRepositoryProvider);
      final setupIntentResp = await authRepo.createStripeSetupIntent();
      final clientSecret = setupIntentResp.clientSecret;
      final customerId = setupIntentResp.customerId;

      if (clientSecret.isEmpty) {
        throw Exception('Failed to obtain setup intent secret from server.');
      }

      if (!mounted) return;
      setState(() => _isAddingCard = false);

      // Step 3: Open Stripe Credit Card dialog and collect card details
      final paymentMethodId = await showDialog<String>(
        context: context,
        barrierDismissible: true,
        builder: (context) => StripePayDialog(clientSecret: clientSecret),
      );

      if (paymentMethodId == null || paymentMethodId.isEmpty) {
        return;
      }

      if (!mounted) return;
      setState(() => _isAddingCard = true);

      // Step 4: Call store-payment-method API with Payment Method ID and Stripe Customer ID
      final storeResp = await authRepo.storePaymentMethod(
        StripeStorePaymentMethodRequest(
          paymentMethodId: paymentMethodId,
          stripeCustomerId: customerId,
        ),
      );

      // Step 5: Re-call GET /api/profile/stripe-payment-methods to fetch latest card details
      final updatedPaymentMethods = await authRepo.getStripePaymentMethods();

      if (mounted) {
        setState(() {
          for (final card in _creditCards) {
            (card['cardNumberController'] as TextEditingController?)?.dispose();
            (card['nameOnCardController'] as TextEditingController?)?.dispose();
            (card['expiryDateController'] as TextEditingController?)?.dispose();
          }
          _creditCards.clear();

          for (int i = 0; i < updatedPaymentMethods.length; i++) {
            final pm = updatedPaymentMethods[i];
            final cardLast4 = pm.cardLast4 ?? '';
            final cardNumberText = cardLast4.isNotEmpty ? '•••• •••• •••• $cardLast4' : '';

            String expiryText = '';
            if (pm.cardExpMonth != null && pm.cardExpYear != null) {
              final monthStr = pm.cardExpMonth.toString().padLeft(2, '0');
              final yearStr = (pm.cardExpYear! % 100).toString().padLeft(2, '0');
              expiryText = '$monthStr/$yearStr';
            }

            _creditCards.add({
              'id': pm.id ?? (i + 1),
              'stripePaymentMethodId': pm.stripePaymentMethodId,
              'stripeCustomerId': pm.stripeCustomerId,
              'cardNumberController': TextEditingController(text: cardNumberText),
              'nameOnCardController': TextEditingController(text: pm.customerName ?? ''),
              'expiryDateController': TextEditingController(text: expiryText),
              'isDefault': i == 0,
              'cardBrand': pm.cardBrand,
            });
          }
        });

        ref.invalidate(bankDetailsProvider(widget.isCorporate));

        SnackBarUtils.showSuccess(
          context,
          message: storeResp.message.isNotEmpty
              ? storeResp.message
              : 'Stripe card details saved successfully!',
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        SnackBarUtils.showError(
          context,
          message: 'Payment setup failed: ${e.message}',
        );
      }
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(
          context,
          message: 'Failed to set up payment: ${e.toString().replaceAll('Exception: ', '')}',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isAddingCard = false);
      }
    }
  }

  Future<void> _pickBankPassbookImage() async {
    if (_isPickingImage) return;
    _isPickingImage = true;
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (image != null) {
        final file = File(image.path);
        final fileSizeInMB = await file.length() / (1024 * 1024);

        if (fileSizeInMB > 10) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('File size must be less than 10 MB'),
                backgroundColor: Colors.red,
              ),
            );
          }
          return;
        }

        setState(() {
          _bankPassbookImage = file;
        });
        _markDirty();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking image: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      _isPickingImage = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bankDetailsAsync = ref.watch(bankDetailsProvider(widget.isCorporate));

    return bankDetailsAsync.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(48.0),
          child: ThemeRotatingLoader(size: 48, strokeWidth: 4.5),
        ),
      ),
      error: (error, stack) => Center(
        child: Padding(
          padding: const EdgeInsets.all(48.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text(
                'Failed to load bank details',
                style: TextStyle(fontSize: 16, color: Colors.grey[700]),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => ref.invalidate(bankDetailsProvider(widget.isCorporate)),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (combinedData) {
        _populateFromCombinedData(combinedData);
        return _buildContent();
      },
    );
  }

  Widget _buildContent() {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            _buildBankDetailsSection(),
            const SizedBox(height: 20),
            _buildSaveButton(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildSaveButton() {
    return Container(
      width: double.infinity,
      height: 48,
      decoration: BoxDecoration(
        color: const Color(0xFF22284F),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.4), width: 1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF22284F).withValues(alpha: 0.35),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _isSavingBankDetails ? null : () => saveBankDetails(),
          borderRadius: BorderRadius.circular(12),
          child: Center(
            child: _isSavingBankDetails
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: ThemeRotatingLoader(size: 20, strokeWidth: 2.5),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.save_rounded, size: 20, color: Colors.white),
                      const SizedBox(width: 8),
                      Text(
                        'Save Bank Details',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildBankDetailsSection() {
    return Form(
      key: _formKey,
      autovalidateMode: _validationAttempted
          ? AutovalidateMode.onUserInteraction
          : AutovalidateMode.disabled,
      child: _buildBankDetailsCard(),
    );
  }

  Widget _buildCreditDetailsBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2B4C),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        'Credit Details',
        style: GoogleFonts.nunitoSans(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Colors.white,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  Future<void> _handleConnectStripe() async {
    final user = ref.read(currentUserProvider);
    if (user == null) {
      SnackBarUtils.showError(context, message: 'User profile not found.');
      return;
    }

    final email = user.email.isNotEmpty ? user.email : user.name;
    final details = ref.read(authStateProvider).signInResponse?.detailsData;
    final detailsCountry = (details?.coach?.address?.country ??
            details?.corporate?.address?.country ??
            details?.freelancer?.address?.country ??
            details?.merchandizer?.address?.country ??
            '')
        .trim();
    final signupCountry =
        (await StorageService().getString('signup_country') ?? '').trim();
    final country = (user.country ?? '').trim().isNotEmpty
        ? user.country!.trim()
        : detailsCountry.isNotEmpty
            ? detailsCountry
            : signupCountry;

    if (!mounted) return;
    setState(() => _isConnectingStripe = true);

    try {
      final service = ref.read(stripeConnectServiceProvider);
      final result = await service.startOnboarding(
        context: context,
        ref: ref,
        email: email,
        country: country,
        currency: user.currency,
        existingStripeAccountId: _stripeIdController.text.trim().isNotEmpty
            ? _stripeIdController.text.trim()
            : user.stripeAccountId,
        isClub: false,
      );

      if (!mounted) return;

      if (result.isSuccess) {
        setState(() {
          _isStripeConnected = true;
          if (result.stripeAccountId != null &&
              result.stripeAccountId!.isNotEmpty) {
            _stripeIdController.text = result.stripeAccountId!;
          }
        });
        SnackBarUtils.showSuccess(
          context,
          message: result.message ?? 'Stripe account connected successfully!',
        );
        ref.invalidate(bankDetailsProvider);
      } else {
        SnackBarUtils.showError(
          context,
          message: result.message ?? 'Failed to connect Stripe account.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isConnectingStripe = false);
      }
    }
  }

  void _syncClubBranchesByIds(Set<int> connectedIds) {
    _clubBranches = _clubBranches
        .map((b) => b.copyWith(
              isConnected: connectedIds.contains(b.id),
              isLoading: false,
            ))
        .toList();
  }

  Future<void> _handleConnectClubBranch(ClubBranchStripeItem branch) async {
    final user = ref.read(currentUserProvider);
    if (user == null) {
      SnackBarUtils.showError(context, message: 'User profile not found.');
      return;
    }

    final email = user.email.trim().isNotEmpty ? user.email.trim() : user.name;
    final authState = ref.read(authStateProvider);
    final isSameAccount =
        _clubPaymentMethod == StripeBranchPaymentMethod.sameAccountForAll;

    final signInBranches = authState.signInResponse?.detailsData?.club?.branches;
    String? signInBranchCountry;
    if (signInBranches != null && signInBranches.isNotEmpty) {
      for (final sb in signInBranches) {
        if (sb.id == branch.id &&
            (sb.address?.country ?? '').trim().isNotEmpty) {
          signInBranchCountry = sb.address!.country!.trim();
          break;
        }
      }
      signInBranchCountry ??= signInBranches
          .map((sb) => sb.address?.country?.trim() ?? '')
          .firstWhere((c) => c.isNotEmpty, orElse: () => '');
    }

    String? anyClubBranchCountry;
    if (isSameAccount) {
      anyClubBranchCountry = _clubBranches
          .map((b) => (b.country ?? '').trim())
          .firstWhere((c) => c.isNotEmpty, orElse: () => '');
    }

    final clubAddressCountry =
        (authState.signInResponse?.detailsData?.club?.address?.country ?? '')
            .trim();
    final signupCountry =
        (await StorageService().getString('signup_country') ?? '').trim();

    final country = (branch.country ?? '').trim().isNotEmpty
        ? branch.country!.trim()
        : (anyClubBranchCountry ?? '').isNotEmpty
            ? anyClubBranchCountry!
            : (signInBranchCountry ?? '').isNotEmpty
                ? signInBranchCountry!
                : clubAddressCountry.isNotEmpty
                    ? clubAddressCountry
                    : (user.country ?? '').trim().isNotEmpty
                        ? user.country!.trim()
                        : signupCountry;

    if (!mounted) return;

    // Set branch loading state
    setState(() {
      final index = _clubBranches.indexWhere((b) => b.id == branch.id);
      if (index != -1) {
        _clubBranches[index] = _clubBranches[index].copyWith(isLoading: true);
      }
    });

    try {
      final service = ref.read(stripeConnectServiceProvider);

      final allBranchIds = _clubBranches
          .map((b) => b.id)
          .where((id) => id > 0)
          .toSet()
          .toList();

      final List<int> effectiveBranchIds =
          (isSameAccount && allBranchIds.isNotEmpty)
              ? allBranchIds
              : [branch.id];

      final result = await service.startOnboarding(
        context: context,
        ref: ref,
        email: email,
        country: country,
        currency: user.currency,
        branchId: branch.id,
        branchIds: effectiveBranchIds,
        useSameStripeAccountForAllBranches: isSameAccount,
        isClub: true,
      );

      if (!mounted) return;

      if (result.isSuccess) {
        final connectedIds = result.connectedBranchIds;
        setState(() {
          if (connectedIds != null && connectedIds.isNotEmpty) {
            _syncClubBranchesByIds(connectedIds);
          } else if (isSameAccount) {
            _clubBranches = _clubBranches
                .map((b) => b.copyWith(isConnected: true, isLoading: false))
                .toList();
          } else {
            final index = _clubBranches.indexWhere((b) => b.id == branch.id);
            if (index != -1) {
              _clubBranches[index] = _clubBranches[index]
                  .copyWith(isConnected: true, isLoading: false);
            }
          }
        });
        SnackBarUtils.showSuccess(
          context,
          message: isSameAccount
              ? 'Branches connected to Stripe successfully!'
              : 'Stripe connected for ${branch.branchName}!',
        );
        ref.invalidate(bankDetailsProvider);
      } else {
        final connectedIds = result.connectedBranchIds;
        setState(() {
          if (connectedIds != null && connectedIds.isNotEmpty) {
            _syncClubBranchesByIds(connectedIds);
          } else {
            final index = _clubBranches.indexWhere((b) => b.id == branch.id);
            if (index != -1) {
              _clubBranches[index] =
                  _clubBranches[index].copyWith(isLoading: false);
            }
          }
        });
        SnackBarUtils.showError(
          context,
          message: result.message ??
              'Failed to connect Stripe for ${branch.branchName}.',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          final index = _clubBranches.indexWhere((b) => b.id == branch.id);
          if (index != -1) {
            _clubBranches[index] =
                _clubBranches[index].copyWith(isLoading: false);
          }
        });
        SnackBarUtils.showError(context, message: 'An error occurred: $e');
      }
    }
  }

  void _handleDownloadManual() {
    StripeManualDownloadService.downloadManual(context, ref: ref);
  }

  void _handlePreviewManual() {
    StripeManualDownloadService.previewManual(context);
  }

  Widget _buildBankDetailsCard() {
    final user = ref.watch(currentUserProvider);
    final authState = ref.watch(authStateProvider);
    final role =
        (user?.role ?? authState.signInResponse?.user.userRole ?? '').toLowerCase();
    final isClub = role == 'club';

    // Both conditions true: stripe_account_id is present AND is_account_onboarding == 1
    final effectiveStripeId = (user?.stripeAccountId ??
            authState.signInResponse?.user.stripeAccountId ??
            _stripeIdController.text)
        .trim();
    final effectiveOnboarding = user?.isAccountOnboarding ??
        authState.signInResponse?.user.isAccountOnboarding;
    final isStripeOnboarded =
        effectiveStripeId.isNotEmpty && effectiveOnboarding == 1;

    final isConnected =
        isClub ? false : (_isStripeConnected || isStripeOnboarded);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: AppTheme.userCardGradient,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
            spreadRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Credit Details Header Badge (as in Screenshot 1)
          _buildCreditDetailsBadge(),
          const SizedBox(height: 12),

          // 2. Stripe Details & Onboarding Section (as in Screenshots 1 & 3)
          StripeOnboardingProfileSection(
            isClubRole: isClub,
            isConnected: isConnected,
            isLoading: _isConnectingStripe,
            onConnect: _handleConnectStripe,
            clubBranches: _clubBranches,
            clubPaymentMethod: _clubPaymentMethod,
            onClubMethodChanged: (method) =>
                setState(() => _clubPaymentMethod = method),
            onConnectClubBranch: _handleConnectClubBranch,
            onPreviewManual: _handlePreviewManual,
            onDownloadManual: _handleDownloadManual,
          ),

          // 3. Bank Details Form Fields
          widget.isMobile
              ? _buildMobileBankDetailsForm()
              : _buildDesktopBankDetailsForm(),
        ],
      ),
    );
  }

  Widget _buildMobileBankDetailsForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFormField(
          'Account Name',
          _accountNameController,
          validator: _requiredValidator,
          hintText: 'Bank Account Name',
        ),
        const SizedBox(height: 10),
        _buildFormField(
          'Bank Name',
          _bankNameController,
          validator: _requiredValidator,
          hintText: 'Bank Name',
        ),
        const SizedBox(height: 10),
        _buildFormField(
          'Branch Name',
          _branchNameController,
          validator: _requiredValidator,
          hintText: 'Branch Name',
        ),
        const SizedBox(height: 10),
        _buildAccountTypeDropdown(),
        const SizedBox(height: 10),
        _buildFormField(
          'Account Number',
          _accountNumberController,
          validator: _requiredValidator,
          hintText: 'Bank Account Number',
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildFormField(
                'Swift Code',
                _swiftCodeController,
                validator: _requiredValidator,
                hintText: 'Swift Code',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildFormField(
                'IFSC Code',
                _ifscCodeController,
                validator: _requiredValidator,
                hintText: 'IFSC Code',
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _buildBankPassbookSection(),
        if (widget.isCorporate ||
            (ref.watch(currentUserProvider)?.role?.toLowerCase().contains('corporate') ??
                false))
          _buildCreditCardDetailsSection(),
      ],
    );
  }

  Widget _buildDesktopBankDetailsForm() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left Side - Form Fields
        Expanded(
          flex: 2,
          child: Column(
            children: [
              _buildFormField(
                'Account Name',
                _accountNameController,
                validator: _requiredValidator,
                hintText: 'Bank Account Name',
              ),
              const SizedBox(height: 10),
              _buildFormField(
                'Bank Name',
                _bankNameController,
                validator: _requiredValidator,
                hintText: 'Bank Name',
              ),
              const SizedBox(height: 10),
              _buildFormField(
                'Branch Name',
                _branchNameController,
                validator: _requiredValidator,
                hintText: 'Branch Name',
              ),
              const SizedBox(height: 10),
              _buildAccountTypeDropdown(),
              const SizedBox(height: 10),
              _buildFormField(
                'Account Number',
                _accountNumberController,
                validator: _requiredValidator,
                hintText: 'Bank Account Number',
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _buildFormField(
                      'Swift Code',
                      _swiftCodeController,
                      validator: _requiredValidator,
                      hintText: 'Swift Code',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildFormField(
                      'IFSC Code',
                      _ifscCodeController,
                      validator: _requiredValidator,
                      hintText: 'IFSC Code',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _buildFormField(
                      'PayPal ID',
                      _paypalIdController,
                      hintText: 'Paypal ID',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildFormField(
                      'PayPal URL',
                      _paypalUrlController,
                      hintText: 'Paypal URL',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _buildFormField('Zelle ID', _zelleIdController, hintText: 'Zelle ID'),
            ],
          ),
        ),
        const SizedBox(width: 20),
        // Right Side - Bank Passbook
        Expanded(
          flex: 1,
          child: Column(
            children: [
              _buildBankPassbookSection(),
              if (widget.isCorporate ||
                  (ref
                          .watch(currentUserProvider)
                          ?.role
                          ?.toLowerCase()
                          .contains('corporate') ??
                      false))
                _buildCreditCardDetailsSection(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFormField(
    String label,
    TextEditingController controller, {
    String? Function(String?)? validator,
    bool isRequired = false,
    String? hintText,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return _FormFieldCard(
      label: label,
      controller: controller,
      validator: validator,
      isRequired: isRequired,
      hintText: hintText,
      inputFormatters: inputFormatters,
      onChanged: (_) => _markDirty(),
    );
  }

  Widget _buildAccountTypeDropdown() {
    return _AccountTypeDropdownCard(
      value: _accountType,
      onChanged: (val) {
        setState(() => _accountType = val);
        _markDirty();
      },
    );
  }

  Widget _buildBankPassbookSection() {
    final hasLocalImage = _bankPassbookImage != null;
    final hasRemoteImage = _bankPassbookUrl != null && _bankPassbookUrl!.isNotEmpty;
    final hasImage = hasLocalImage || hasRemoteImage;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 14),
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(12, 22, 12, 12),
          decoration: BoxDecoration(
            color: const Color(0xFFCBE0EE).withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Text(
                  '(The File Size Must Be Less Than 10 MB Only)',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF22284F),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Preview',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF22284F),
                ),
              ),
              const SizedBox(height: 8),
              if (hasImage)
                _buildPassbookPreview(hasLocalImage: hasLocalImage)
              else
                _buildPassbookUploadZone(),
              const SizedBox(height: 12),
              _buildFormField('PayPal Id', _paypalIdController, hintText: 'Paypal ID'),
              const SizedBox(height: 10),
              _buildFormField('PayPal URL', _paypalUrlController, hintText: 'Paypal URL'),
              if (_zelleIdController.text.isNotEmpty || widget.isEditMode) ...[
                const SizedBox(height: 10),
                _buildFormField('Zelle ID', _zelleIdController, hintText: 'Zelle ID'),
              ],
            ],
          ),
        ),
        Positioned(
          top: 0,
          left: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFF22284F),
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              'Bank Passbook',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCreditCardDetailsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        // Section Header Row
        LayoutBuilder(
          builder: (context, constraints) {
            final availableWidth = constraints.maxWidth;
            final isNarrow = availableWidth < 360;
            final isVerySmall = availableWidth < 310;

            final double badgeHPadding = isNarrow ? 10.0 : 14.0;
            final double buttonHPadding = isNarrow ? 10.0 : 14.0;
            final double fontSize = isNarrow ? 11.0 : 12.0;

            Widget buildBadge() {
              return Container(
                padding: EdgeInsets.symmetric(horizontal: badgeHPadding, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFBCE0FD).withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white, width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Credit Card Details',
                    style: GoogleFonts.poppins(
                      fontSize: fontSize,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF22284F),
                    ),
                    maxLines: 1,
                  ),
                ),
              );
            }

            Widget buildAddButton() {
              return GestureDetector(
                onTap: _isAddingCard
                    ? null
                    : () {
                        final isCorporateUser = widget.isCorporate ||
                            (ref.read(currentUserProvider)?.role?.toLowerCase().contains('corporate') ?? false);
                        if (isCorporateUser) {
                          _addCreditCardForCorporate();
                        } else {
                          setState(() {
                            _creditCards.add({
                              'id': _creditCards.length + 1,
                              'cardNumberController': TextEditingController(),
                              'nameOnCardController': TextEditingController(),
                              'expiryDateController': TextEditingController(),
                              'isDefault': _creditCards.isEmpty,
                            });
                          });
                          _markDirty();
                        }
                      },
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: buttonHPadding, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF22284F),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: _isAddingCard
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: ThemeRotatingLoader(size: 14, strokeWidth: 2),
                        )
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '+ Add Credit Card',
                            style: GoogleFonts.poppins(
                              fontSize: fontSize,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                            maxLines: 1,
                          ),
                        ),
                ),
              );
            }

            if (isVerySmall) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Flexible(child: buildBadge()),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(height: 2, color: const Color(0xFF22284F)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: buildAddButton(),
                  ),
                ],
              );
            }

            if (isNarrow) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(child: buildBadge()),
                  const SizedBox(width: 8),
                  Flexible(child: buildAddButton()),
                ],
              );
            }

            return Row(
              children: [
                Flexible(child: buildBadge()),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(height: 2, color: const Color(0xFF22284F)),
                ),
                const SizedBox(width: 8),
                Flexible(child: buildAddButton()),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        // List of Credit Cards
        ..._creditCards.asMap().entries.map((entry) {
          final index = entry.key;
          final card = entry.value;
          final methodNumber = index + 1;
          final isDefault = card['isDefault'] == true;

          return Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 14),
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(12, 22, 12, 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBE0EE).withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white, width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildFormField(
                            'Card Number',
                            card['cardNumberController'] as TextEditingController,
                            hintText: 'XXXX XXXX XXXX XXXX',
                            inputFormatters: [
                              CardNumberFormatter(),
                              LengthLimitingTextInputFormatter(19),
                            ],
                          ),
                          const SizedBox(height: 10),
                          _buildFormField(
                            'Name On Card',
                            card['nameOnCardController'] as TextEditingController,
                            hintText: 'Card Holder Name',
                          ),
                          const SizedBox(height: 10),
                          _buildFormField(
                            'Expiry Date',
                            card['expiryDateController'] as TextEditingController,
                            hintText: 'MM/YY',
                            inputFormatters: [
                              CardExpiryFormatter(),
                              LengthLimitingTextInputFormatter(5),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      top: 0,
                      left: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFF22284F),
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          'Payment Method $methodNumber',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Controls Row (Set As Default & Delete)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          for (int i = 0; i < _creditCards.length; i++) {
                            _creditCards[i]['isDefault'] = (i == index);
                          }
                        });
                        _markDirty();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD6E8F6),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 24,
                              height: 24,
                              child: Checkbox(
                                value: isDefault,
                                activeColor: const Color(0xFF1D9BF0),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                onChanged: (val) {
                                  setState(() {
                                    for (int i = 0; i < _creditCards.length; i++) {
                                      _creditCards[i]['isDefault'] = (i == index);
                                    }
                                  });
                                  _markDirty();
                                },
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Set As Default',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF22284F),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () async {
                        final confirm = await DeleteCreditCardDialog.show(
                          context,
                          roleColor: widget.roleColor,
                        );
                        if (confirm == true) {
                          final cardId = card['id'];
                          if (cardId != null && cardId is int) {
                            try {
                              final authService = ref.read(authServiceProvider);
                              final success = await authService.deleteStripePaymentMethod(cardId);
                              if (mounted) {
                                if (success) {
                                  setState(() {
                                    final removed = _creditCards.removeAt(index);
                                    (removed['cardNumberController'] as TextEditingController?)
                                        ?.dispose();
                                    (removed['nameOnCardController'] as TextEditingController?)
                                        ?.dispose();
                                    (removed['expiryDateController'] as TextEditingController?)
                                        ?.dispose();
                                  });
                                  ref.invalidate(bankDetailsProvider(widget.isCorporate));
                                  SnackBarUtils.showSuccess(
                                    context,
                                    message: 'Payment method removed successfully',
                                  );
                                } else {
                                  SnackBarUtils.showError(
                                    context,
                                    message: 'Failed to remove payment method',
                                  );
                                }
                              }
                            } catch (e) {
                              if (mounted) {
                                SnackBarUtils.showError(
                                  context,
                                  message: 'Error removing payment method: $e',
                                );
                              }
                            }
                          } else {
                            setState(() {
                              final removed = _creditCards.removeAt(index);
                              (removed['cardNumberController'] as TextEditingController?)
                                  ?.dispose();
                              (removed['nameOnCardController'] as TextEditingController?)
                                  ?.dispose();
                              (removed['expiryDateController'] as TextEditingController?)
                                  ?.dispose();
                            });
                            _markDirty();
                          }
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF4444),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFEF4444).withValues(alpha: 0.3),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          'Delete Credit Card',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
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
          );
        }),
      ],
    );
  }

  Widget _buildPassbookUploadZone() {
    return GestureDetector(
      onTap: _pickBankPassbookImage,
      child: Container(
        width: double.infinity,
        height: 170,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF22284F), width: 1.2),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF22284F).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.upload_file_outlined,
                size: 28,
                color: Color(0xFF22284F),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap to upload passbook',
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF22284F),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'JPG or PNG',
              style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPassbookPreview({required bool hasLocalImage}) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          height: 170,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF22284F), width: 1.2),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: hasLocalImage
                ? Image.file(
                    _bankPassbookImage!,
                    fit: BoxFit.cover,
                    width: double.infinity,
                  )
                : Image.network(
                    _bankPassbookUrl!,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    loadingBuilder: (context, child, progress) => progress == null
                        ? child
                        : Container(
                            color: Colors.grey.shade100,
                            child: const Center(
                              child: ThemeRotatingLoader(size: 32, strokeWidth: 3),
                            ),
                          ),
                    errorBuilder: (context, error, stack) => _buildPassbookUploadZone(),
                  ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _pickBankPassbookImage,
                icon: const Icon(Icons.edit_outlined, size: 15),
                label: Text(
                  'Change',
                  style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF22284F),
                  side: const BorderSide(color: Color(0xFF22284F)),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isRemovingPassbook ? null : _removeBankPassbook,
                icon: _isRemovingPassbook
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: ThemeRotatingLoader(size: 14, strokeWidth: 2),
                      )
                    : const Icon(Icons.delete_outline, size: 15),
                label: Text(
                  _isRemovingPassbook ? 'Removing...' : 'Remove',
                  style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red.shade600,
                  side: BorderSide(color: Colors.red.shade300),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _removeBankPassbook() async {
    if (_isRemovingPassbook) return;

    // Handle local-only image selection (picked image not yet saved to server)
    if (_bankPassbookImage != null &&
        (_bankPassbookUrl == null || _bankPassbookUrl!.trim().isEmpty)) {
      setState(() {
        _bankPassbookImage = null;
      });
      _markDirty();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Bank passbook removed successfully'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    setState(() => _isRemovingPassbook = true);
    if (mounted) AppLoader.show(context);

    try {
      final authService = ref.read(authServiceProvider);
      final success = await authService.removeBankPassbook();

      if (!mounted) return;

      if (success) {
        setState(() {
          _bankPassbookImage = null;
          _bankPassbookUrl = null;
        });

        // Refresh from server so UI reflects deletion
        ref.invalidate(bankDetailsProvider(widget.isCorporate));
        _hasPopulated = false;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Bank passbook removed successfully'),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Failed to remove bank passbook'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error removing bank passbook: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        AppLoader.hide(context);
        setState(() => _isRemovingPassbook = false);
      }
    }
  }
}

class _FormFieldCard extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final bool isRequired;
  final String? hintText;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;

  const _FormFieldCard({
    required this.label,
    required this.controller,
    this.validator,
    this.isRequired = false,
    this.hintText,
    this.inputFormatters,
    this.onChanged,
  });

  @override
  State<_FormFieldCard> createState() => _FormFieldCardState();
}

class _FormFieldCardState extends State<_FormFieldCard> {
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
    final showAsterisk = widget.isRequired || widget.validator != null;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.profileCardBackground,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: _isFocused ? const Color(0xFF1D9BF0) : Colors.white,
          width: _isFocused ? 1.5 : 1,
        ),
        // boxShadow: [
        //   BoxShadow(
        //     color: Colors.black.withValues(alpha: 0.08),
        //     blurRadius: 4,
        //     offset: const Offset(0, 2),
        //   ),
        // ],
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
                    style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          TextFormField(
            controller: widget.controller,
            focusNode: _focusNode,
            enabled: true,
            readOnly: false,
            onChanged: widget.onChanged,
            validator: widget.validator,
            inputFormatters: widget.inputFormatters,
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
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountTypeDropdownCard extends StatefulWidget {
  final String value;
  final ValueChanged<String> onChanged;

  const _AccountTypeDropdownCard({required this.value, required this.onChanged});

  @override
  State<_AccountTypeDropdownCard> createState() => _AccountTypeDropdownCardState();
}

class _AccountTypeDropdownCardState extends State<_AccountTypeDropdownCard> {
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.profileCardBackground,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: _isFocused ? const Color(0xFF1D9BF0) : Colors.white,
          width: _isFocused ? 1.5 : 1,
        ),
        // boxShadow: [
        //   BoxShadow(
        //     color: Colors.black.withValues(alpha: 0.08),
        //     blurRadius: 4,
        //     offset: const Offset(0, 2),
        //   ),
        // ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          RichText(
            text: TextSpan(
              text: 'Account Type',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF22284F),
              ),
              children: const [
                TextSpan(
                  text: ' *',
                  style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: widget.value,
              focusNode: _focusNode,
              isExpanded: true,
              isDense: true,
              padding: EdgeInsets.zero,
              icon: const Icon(
                Icons.keyboard_arrow_down,
                color: Color(0xFF2D3748),
                size: 20,
              ),
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF2D3748),
              ),
              items: const ['SAVING', 'CURRENT'].map((type) {
                final display = type == 'SAVING' ? 'Saving' : 'Current';
                return DropdownMenuItem<String>(value: type, child: Text(display));
              }).toList(),
              onChanged: (val) {
                if (val != null) widget.onChanged(val);
              },
            ),
          ),
        ],
      ),
    );
  }
}
