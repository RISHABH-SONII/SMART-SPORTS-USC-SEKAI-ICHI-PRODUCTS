import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:smart_sports/common/models/api_models.dart';

import '../../../core/services/auth_service.dart';
import '../../../core/services/payment_settings_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../repository/auth_repository.dart';
import '../membership_plans/common_membership_plan.dart';
import 'payment_confirmation_page.dart';

class PaymentMethodPage extends ConsumerStatefulWidget {
  final double amount;
  final String? subscriptionId; // Required only when Add Club or Branch

  const PaymentMethodPage({super.key, required this.amount, this.subscriptionId});

  @override
  ConsumerState<PaymentMethodPage> createState() => _PaymentMethodPageState();
}

class _PaymentMethodPageState extends ConsumerState<PaymentMethodPage> {
  String? _selectedPaymentMethod;
  final _referenceNumberController = TextEditingController();
  final _nameOnCardController = TextEditingController();
  final _cardNumberController = TextEditingController();
  final _expiryDateController = TextEditingController();
  final _cvvController = TextEditingController();
  final AuthRepository _authRepository = AuthRepository();
  final ImagePicker _imagePicker = ImagePicker();

  bool _isLoadingSetupIntent = false;
  final bool _isProcessing = false;
  String? _clientSecret;
  String? _stripePaymentMethodId;
  File? _receiptImage;
  CardFieldInputDetails? _cardFieldDetails;

  @override
  void initState() {
    super.initState();
    _cardNumberController.addListener(_updateStripeCardDetails);
    _expiryDateController.addListener(_updateStripeCardDetails);
    _cvvController.addListener(_updateStripeCardDetails);

    // Save step 5 and pending payment details for member/club so reopening resumes here
    StorageService().getString('user_role').then((role) {
      final r = role?.trim().toLowerCase();
      if (r == 'member' || r == 'club') {
        AuthService().updateStoredRegistrationStep('5');
        StorageService().saveString('user_subscription_type', 'Paid');
        StorageService().saveString('pending_payment_amount', widget.amount.toString());
        if (widget.subscriptionId != null && widget.subscriptionId!.isNotEmpty) {
          StorageService().saveString('pending_subscription_id', widget.subscriptionId!);
        }
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(paymentSettingsServiceProvider) is AsyncError) {
        ref.invalidate(paymentSettingsServiceProvider);
      }
    });
  }

  @override
  void dispose() {
    _referenceNumberController.dispose();
    _nameOnCardController.dispose();
    _cardNumberController.dispose();
    _expiryDateController.dispose();
    _cvvController.dispose();
    super.dispose();
  }

  void _updateStripeCardDetails() async {
    final number = _cardNumberController.text.replaceAll(' ', '');
    final expiry = _expiryDateController.text;
    final cvv = _cvvController.text;

    int expMonth = 0;
    int expYear = 0;
    if (expiry.contains('/')) {
      final parts = expiry.split('/');
      if (parts.length == 2) {
        final parsedMonth = int.tryParse(parts[0].trim()) ?? 0;
        if (parsedMonth >= 1 && parsedMonth <= 12) {
          expMonth = parsedMonth;
        }
        final yearPart = parts[1].trim();
        if (yearPart.length == 2) {
          expYear = int.tryParse('20$yearPart') ?? 0;
        } else {
          expYear = int.tryParse(yearPart) ?? 0;
        }
      }
    }

    // Update Stripe native SDK details securely
    if (number.isNotEmpty || expiry.isNotEmpty || cvv.isNotEmpty) {
      await Stripe.instance.dangerouslyUpdateCardDetails(
        CardDetails(
          number: number,
          expirationMonth: expMonth,
          expirationYear: expYear,
          cvc: cvv,
        ),
      );
    }

    setState(() {
      _cardFieldDetails = CardFieldInputDetails(
        complete: number.length >= 15 && expMonth > 0 && expYear > 0 && cvv.length >= 3,
        brand: _detectCardBrand(number),
      );
    });
  }

  String _detectCardBrand(String number) {
    final cleanNumber = number.replaceAll(' ', '');
    if (cleanNumber.startsWith(RegExp(r'^4'))) {
      return 'Visa';
    } else if (cleanNumber.startsWith(RegExp(r'^5[1-5]'))) {
      return 'MasterCard';
    } else if (cleanNumber.startsWith(RegExp(r'^3[47]'))) {
      return 'American Express';
    } else if (cleanNumber.startsWith(RegExp(r'^(?:2131|1800|35)'))) {
      return 'JCB';
    }
    return 'Unknown';
  }

  Future<void> _initializeStripeIfNeeded() async {
    if (_selectedPaymentMethod == 'CREDIT / DEBIT CARD' &&
        _clientSecret == null &&
        !_isLoadingSetupIntent) {
      await _createSetupIntent();
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(paymentSettingsServiceProvider);
    return switch (settingsAsync) {
      AsyncData(value: final value) => _buildPage(value),
      AsyncLoading() => _buildPageLoading(),
      AsyncError(error: final error, stackTrace: _) => _buildPageError(error),
    };
  }

  PreferredSizeWidget _buildAppBar() {
    return PreferredSize(
      preferredSize: Size.fromHeight(56.h),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
        child: Container(
          color: const Color(0xFFE2F0FD),
          child: SafeArea(
            bottom: false,
            child: Container(
              height: 56.h,
              color: Colors.black,
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Payment Method',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      if (Navigator.canPop(context)) {
                        Navigator.pop(context);
                      } else {
                        StorageService().getString('user_role').then((role) {
                          if (!context.mounted) return;
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(
                              builder: (_) => CommonMembershipPlan(role: role ?? 'member'),
                            ),
                          );
                        });
                      }
                    },
                    child: Container(
                      padding: EdgeInsets.all(4.w),
                      decoration: BoxDecoration(
                        color: Colors.black,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: const Icon(Icons.close, color: Colors.white, size: 14),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPageLoading() {
    return Scaffold(
      backgroundColor: const Color(0xFFE2F0FD),
      appBar: _buildAppBar(),
      body: const Center(child: CircularProgressIndicator(color: Color(0xFF24344B))),
    );
  }

  Widget _buildPageError(Object error) {
    final errorMessage = error is Exception
        ? error.toString().replaceFirst('Exception: ', '')
        : error.toString();

    return Scaffold(
      backgroundColor: const Color(0xFFE2F0FD),
      appBar: _buildAppBar(),
      body: SafeArea(
        top: false,
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(20.w),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, color: Colors.red, size: 48.sp),
                SizedBox(height: 16.h),
                Text(
                  'Failed to load payment settings',
                  style: TextStyle(
                    color: Colors.red,
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 8.h),
                Text(
                  errorMessage,
                  style: TextStyle(color: Colors.grey[600], fontSize: 13.sp),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 20.h),
                ElevatedButton.icon(
                  onPressed: () => ref.invalidate(paymentSettingsServiceProvider),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPage(SiteSettingData? settings) {
    return Scaffold(
      backgroundColor: const Color(0xFFE2F0FD),
      appBar: _buildAppBar(),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFE2F0FD), Color(0xFFF1F8FE), Color(0xFFD3EBFD)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: constraints.maxHeight),
                      child: IntrinsicHeight(
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 16.h),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildAmountSection(),
                              const SizedBox(height: 16),
                              _buildPaymentMethodSection(settings),
                              const SizedBox(height: 16),
                              _buildFinalPaymentDetails(),
                              const Spacer(),
                              SizedBox(height: 24.h),
                              _buildBottomNavigation(),
                              SizedBox(height: 12.h),
                            ],
                          ),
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

  Widget _buildAmountSection() {
    final displayAmount = widget.amount > 0
        ? (widget.amount % 1 == 0
              ? widget.amount.toInt().toString()
              : widget.amount.toStringAsFixed(2))
        : '0';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8.0, left: 4),
          child: Text(
            'Amount To Pay',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade400, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF22284F),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Text(
                      'Total Amount To Pay',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                Container(
                  constraints: const BoxConstraints(minWidth: 95),
                  margin: const EdgeInsets.all(4),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(color: const Color(0xFFCFDEE9), width: 1),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.white.withValues(alpha: 0.6),
                        blurRadius: 1,
                        spreadRadius: 0,
                        offset: const Offset(0, 2),
                      ),
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 1,
                        spreadRadius: 0,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'USD',
                        style: GoogleFonts.montserrat(
                          fontWeight: FontWeight.w800,
                          fontSize: 10.5,
                          color: const Color(0xFF1E2838),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        displayAmount,
                        style: GoogleFonts.montserrat(
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                          color: const Color(0xFF1E2838),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentMethodSection(SiteSettingData? settings) {
    if (settings == null) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Center(child: Text('Settings could not be loaded.')),
      );
    }

    final hasStripe = settings.stripeIsEnabled == 1;
    final hasBank = settings.bankTransferIsEnabled == 1;
    final hasPayPal = settings.paypalIsEnabled == 1;

    final List<Widget Function(bool isFirst, bool isLast)> availableMethods = [];

    if (hasStripe) {
      availableMethods.add(
        (isFirst, isLast) => _buildPaymentMethodCard(
          'CREDIT / DEBIT CARD',
          const Icon(Icons.credit_card, size: 24, color: Color(0xFF2C3F52)),
          _selectedPaymentMethod == 'CREDIT / DEBIT CARD',
          () async {
            if (_selectedPaymentMethod == 'CREDIT / DEBIT CARD') {
              setState(() => _selectedPaymentMethod = null);
            } else {
              setState(() => _selectedPaymentMethod = 'CREDIT / DEBIT CARD');
              await _initializeStripeIfNeeded();
            }
          },
          _buildStripeCardForm(),
          isFirst: isFirst,
          isLast: isLast,
        ),
      );
    }

    if (hasBank) {
      availableMethods.add(
        (isFirst, isLast) => _buildPaymentMethodCard(
          'BANK TRANSFER',
          const Icon(Icons.account_balance, size: 24, color: Color(0xFF2C3F52)),
          _selectedPaymentMethod == 'BANK TRANSFER',
          () {
            setState(() {
              if (_selectedPaymentMethod == 'BANK TRANSFER') {
                _selectedPaymentMethod = null;
              } else {
                _selectedPaymentMethod = 'BANK TRANSFER';
              }
            });
          },
          _buildBankTransferForm(settings),
          isFirst: isFirst,
          isLast: isLast,
        ),
      );
    }

    if (hasPayPal) {
      availableMethods.add(
        (isFirst, isLast) => _buildPaymentMethodCard(
          'PAYPAL',
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: Colors.blue.shade700,
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Center(
              child: Text(
                'P',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ),
          _selectedPaymentMethod == 'PAYPAL',
          () {
            setState(() {
              if (_selectedPaymentMethod == 'PAYPAL') {
                _selectedPaymentMethod = null;
              } else {
                _selectedPaymentMethod = 'PAYPAL';
              }
            });
          },
          _buildPayPalForm(settings),
          isFirst: isFirst,
          isLast: isLast,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8.0, left: 4),
          child: Text(
            'Payment Method',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFFFFFF), Color(0xFFBED4E3), Color(0xFF97BAD6)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white, width: 0.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                spreadRadius: 0,
                blurRadius: 5,
                offset: const Offset(2, 2),
              ),
            ],
          ),
          child: Column(
            children: availableMethods.isEmpty
                ? [
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Text(
                        'No payment methods available',
                        style: GoogleFonts.poppins(color: Colors.black54),
                      ),
                    ),
                  ]
                : List.generate(availableMethods.length, (index) {
                    return availableMethods[index](
                      index == 0,
                      index == availableMethods.length - 1,
                    );
                  }),
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentMethodCard(
    String title,
    Widget leadingWidget,
    bool isExpanded,
    VoidCallback onTap,
    Widget? expandedContent, {
    bool isFirst = false,
    bool isLast = false,
  }) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.vertical(
            top: isFirst ? const Radius.circular(12) : Radius.zero,
            bottom: (isLast && !isExpanded) ? const Radius.circular(12) : Radius.zero,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                leadingWidget,
                const SizedBox(width: 12),
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const Spacer(),
                Icon(
                  isExpanded ? Icons.arrow_drop_up : Icons.arrow_drop_down,
                  color: Colors.black87,
                  size: 28,
                ),
              ],
            ),
          ),
        ),
        if (isExpanded && expandedContent != null) ...[
          Container(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    spreadRadius: 1,
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: expandedContent,
            ),
          ),
        ],
        if (!isLast && !isExpanded)
          Divider(color: Colors.grey.withValues(alpha: 0.3), height: 1, thickness: 1),
      ],
    );
  }

  Widget _buildStripeCardForm() {
    if (_isLoadingSetupIntent) {
      return SizedBox(
        height: 100.h,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: Color(0xFF24344B)),
              SizedBox(height: 12.h),
              Text(
                'Initializing payment...',
                style: TextStyle(fontSize: 14.sp, color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    if (_clientSecret == null) {
      return Container(
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: Colors.orange.shade50,
          borderRadius: BorderRadius.circular(8.r),
          border: Border.all(color: Colors.orange.shade200),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Icon(Icons.warning, color: Colors.orange.shade700),
                SizedBox(width: 12.w),
                Expanded(
                  child: Text(
                    'Unable to initialize payment. Please try again.',
                    style: TextStyle(color: Colors.orange.shade700, fontSize: 14.sp),
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _createSetupIntent,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  padding: EdgeInsets.symmetric(vertical: 12.h),
                ),
                child: const Text('Retry', style: TextStyle(color: Colors.white)),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        // Name On Card
        _buildInputField(
          'Name On Card',
          'Enter name as shown on card',
          _nameOnCardController,
        ),
        const SizedBox(height: 12),
        // Card Number
        _buildInputField(
          'Card Number',
          'Enter card number',
          _cardNumberController,
          suffixIcons: _buildCardLogos(),
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            CardNumberFormatter(),
          ],
          maxLength: 19, // 16 digits + 3 spaces
        ),
        const SizedBox(height: 12),
        // Expiry Date and CVV
        Row(
          children: [
            Expanded(
              child: _buildInputField(
                'Expiry Date',
                'MM / YY',
                _expiryDateController,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  ExpiryDateFormatter(),
                ],
                maxLength: 7, // MM / YY
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildInputField(
                'CVV',
                'Enter CVV',
                _cvvController,
                suffixIcons: Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: Icon(Icons.credit_card, size: 20, color: Colors.orange.shade700),
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                maxLength: 4, // Up to 4 digits for Amex
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildInputField(
    String label,
    String placeholder,
    TextEditingController controller, {
    bool enabled = true,
    Widget? suffixIcons,
    Color? filledColor,
    List<TextInputFormatter>? inputFormatters,
    TextInputType? keyboardType,
    int? maxLength,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          height: 33,
          alignment: Alignment.center,
          padding: EdgeInsets.only(left: 2.w, right: 2.w),
          decoration: BoxDecoration(
            color: filledColor ?? Colors.white,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: Colors.grey.shade300, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 0.5,
                spreadRadius: 0.5,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4.r),
            child: TextFormField(
              controller: controller,
              enabled: enabled,
              keyboardType: keyboardType,
              inputFormatters: inputFormatters,
              maxLength: maxLength,
              textAlignVertical: TextAlignVertical.center,
              decoration: InputDecoration(
                hintText: placeholder,
                counterText: '',
                hintStyle: GoogleFonts.poppins(fontSize: 12, color: Colors.grey.shade400),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 4.h),
                isDense: true,
                suffixIcon: suffixIcons != null
                    ? UnconstrainedBox(child: suffixIcons)
                    : null,
                suffixIconConstraints: const BoxConstraints(
                  maxHeight: 31,
                ),
              ),
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: enabled ? Colors.black87 : Colors.black54,
              ),
            ),
          ),
        ),
      ],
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
        const SizedBox(width: 8),
      ],
    );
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
          BoxShadow(color: Colors.black12, blurRadius: 1, offset: Offset(0, 1)),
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
          BoxShadow(color: Colors.black12, blurRadius: 1, offset: Offset(0, 1)),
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
                      color: const Color(0xFFF79E1B).withAlpha(230),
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
                shadows: [Shadow(color: Colors.black45, blurRadius: 1)],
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
          BoxShadow(color: Colors.black12, blurRadius: 1, offset: Offset(0, 1)),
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
          BoxShadow(color: Colors.black12, blurRadius: 1, offset: Offset(0, 1)),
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

  Widget _buildPayPalForm(SiteSettingData? settings) {
    final paypalUrl =
        settings?.paypalUrl ?? 'https://www.paypal.com/paypalme/sekaiichikk';
    final paypalId =
        settings?.paypalClientId ??
        settings?.paypalSecretKey ??
        'sushant.godghate@sekai-ichi.com';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () {},
          child: Text(
            paypalUrl,
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.blue.shade700,
            ),
          ),
        ),
        const SizedBox(height: 16),
        _buildInputField(
          'Send Payment To Paypal ID',
          paypalId,
          TextEditingController(text: paypalId),
          enabled: false,
          filledColor: const Color(0xFFE2E1E1),
        ),
      ],
    );
  }

  Widget _buildBankTransferForm(SiteSettingData? settings) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (settings != null) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bank Account Details',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF334155),
                  ),
                ),
                const SizedBox(height: 12),
                _buildBankDetailRow('Bank Name', settings.bankName),
                _buildBankDetailRow('Account Name', settings.bankAccountName),
                _buildBankDetailRow('Account Number', settings.bankAccountNumber),
                _buildBankDetailRow('Branch Name', settings.bankBranchName),
                _buildBankDetailRow('SWIFT Code', settings.bankSwiftCode),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        _buildInputField(
          'Reference Number',
          'Enter reference number',
          _referenceNumberController,
        ),
        const SizedBox(height: 16),
        Text(
          'Payment Receipt',
          style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: _pickReceiptImage,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: _receiptImage != null ? Colors.green : const Color(0xFFCBD5E1),
                width: _receiptImage != null ? 2 : 1,
              ),
            ),
            child: _receiptImage != null
                ? Column(
                    children: [
                      Image.file(_receiptImage!, height: 150, fit: BoxFit.contain),
                      const SizedBox(height: 8),
                      Text(
                        _receiptImage!.path.split('/').last,
                        style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _pickReceiptImage,
                        child: const Text('Change Image'),
                      ),
                    ],
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.cloud_upload, color: Colors.grey),
                      const SizedBox(width: 8),
                      Text(
                        'Upload Payment Receipt',
                        style: GoogleFonts.poppins(color: Colors.grey, fontSize: 12),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildBankDetailRow(String label, String? value) {
    if (value == null || value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(bottom: 8.0.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120.w,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14.sp,
                color: const Color(0xFF64748B),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14.sp,
                color: const Color(0xFF334155),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }



  Widget _buildBottomNavigation() {
    return Row(
      children: [
        Expanded(
          child: _buildNavButton(
            text: 'CANCEL',
            onTap: _isProcessing ? null : () => Navigator.pop(context),
            isDark: false,
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: _buildNavButton(
            text: 'CONTINUE',
            onTap: _isProcessing ? null : _onContinuePressed,
            isDark: true,
            isProcessing: false,
          ),
        ),
      ],
    );
  }

  Widget _buildNavButton({
    required String text,
    VoidCallback? onTap,
    required bool isDark,
    bool isProcessing = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 42.h,
        padding: EdgeInsets.symmetric(horizontal: 22.w),
        decoration: BoxDecoration(
          gradient: isDark ? null : AppTheme.inactiveTabGradient,
          color: isDark ? const Color(0xFF1E2D3D) : null,
          borderRadius: BorderRadius.circular(30.r),
          border: Border.all(color: AppTheme.white, width: 1.w),
          boxShadow: [
            if (!isDark)
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 20.r,
                offset: Offset(4.w, 4.h),
                spreadRadius: 0,
              )
            else
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 6.r,
                offset: const Offset(0, 2),
              ),
          ],
        ),
        alignment: Alignment.center,
        child: isProcessing
            ? SizedBox(
                height: 16.h,
                width: 16.w,
                child: CircularProgressIndicator(
                  strokeWidth: 2.w,
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : Text(
                text,
                style: TextStyle(
                  color: isDark ? Colors.white : const Color(0xFF1E2D3D),
                  fontSize: 12.5.sp,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                ),
              ),
      ),
    );
  }

  Widget _buildFinalPaymentDetails() {
    final method = _selectedPaymentMethod ?? '-';
    String status = _isProcessing ? 'BEING PROCESSED' : 'READY TO PAY';

    final formattedMethod = method.toUpperCase() == 'CREDIT / DEBIT CARD'
        ? 'CREDIT/DEBIT CARD'
        : method.toUpperCase();

    final currentDateStr = DateFormat('E, MMM d .yyyy').format(DateTime.now());
    final currentTimeStr = DateFormat('HH:mm:ss').format(DateTime.now());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8.0, left: 4),
          child: Text(
            'Final Payment Details',
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFFFFFF), Color(0xFFBED4E3), Color(0xFF97BAD6)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.black, width: 0.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                spreadRadius: 0,
                blurRadius: 10,
                offset: const Offset(10, 10),
              ),
            ],
          ),
          child: Column(
            children: [
              _buildPaymentDetailRow(
                'Payment Method:',
                formattedMethod,
                isGreyValue: formattedMethod == '-',
              ),
              _buildPaymentDetailRow('Payment Status:', status),
              _buildPaymentDetailRow('Payment Date:', currentDateStr),
              _buildPaymentDetailRow('Payment Time', currentTimeStr),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentDetailRow(String label, String value, {bool isGreyValue = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.white, width: 1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: isGreyValue ? FontWeight.w500 : FontWeight.bold,
              color: isGreyValue ? Colors.grey.shade500 : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  void _onContinuePressed() {
    if (_selectedPaymentMethod == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a payment method'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (_selectedPaymentMethod == 'CREDIT / DEBIT CARD') {
      if (_nameOnCardController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter the name on card'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
      final cardNumber = _cardNumberController.text.replaceAll(' ', '');
      final expiry = _expiryDateController.text;
      final cvv = _cvvController.text;

      if (cardNumber.length < 15) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter a valid card number'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
      if (!expiry.contains('/') || expiry.length < 5) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter a valid expiry date (MM/YY)'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
      final parts = expiry.split('/');
      final month = int.tryParse(parts[0]) ?? 0;
      final yearShort = int.tryParse(parts.length > 1 ? parts[1] : '') ?? 0;
      final year = 2000 + yearShort;
      final now = DateTime.now();

      if (month < 1 || month > 12) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter a valid month (01-12)'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
      if (year < now.year || (year == now.year && month < now.month)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Card has expired'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
      if (cvv.length < 3) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter a valid CVV'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
      if (_cardFieldDetails == null || !_cardFieldDetails!.complete) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter complete card details'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
    } else if (_selectedPaymentMethod == 'BANK TRANSFER') {
      if (_referenceNumberController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter the reference number'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
      if (_receiptImage == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please upload the payment receipt'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
    }

    final container = ProviderScope.containerOf(context);
    final confirmationPage = PaymentConfirmationPage(
      amount: widget.amount,
      paymentMethod: _selectedPaymentMethod!,
      referenceNumber: _referenceNumberController.text.trim(),
      receiptImage: _receiptImage,
      clientSecret: _clientSecret,
      stripePaymentMethodId: _stripePaymentMethodId,
      cardFieldDetails: _cardFieldDetails,
      nameOnCard: _nameOnCardController.text.trim(),
      subscriptionId: widget.subscriptionId,
    );

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) =>
            UncontrolledProviderScope(container: container, child: confirmationPage),
      ),
    );
  }

  Future<void> _createSetupIntent() async {
    if (_isLoadingSetupIntent) return;
    setState(() => _isLoadingSetupIntent = true);

    try {
      final response = await _authRepository.createStripeSetupIntent();
      if (mounted) {
        setState(() {
          _clientSecret = response.clientSecret;
          _isLoadingSetupIntent = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingSetupIntent = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to initialize payment: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _pickReceiptImage() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );
      if (image != null) {
        setState(() => _receiptImage = File(image.path));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to pick image: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}

class CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var text = newValue.text.replaceAll(' ', '');
    if (text.length > 16) {
      text = text.substring(0, 16);
    }

    var buffer = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      buffer.write(text[i]);
      var nonZeroIndex = i + 1;
      if (nonZeroIndex % 4 == 0 && nonZeroIndex != text.length) {
        buffer.write(' ');
      }
    }
    var string = buffer.toString();
    return newValue.copyWith(
      text: string,
      selection: TextSelection.collapsed(offset: string.length),
    );
  }
}

class CardExpirationFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final newText = newValue.text;
    final oldText = oldValue.text;

    if (newText.isEmpty) {
      return newValue;
    }

    // Handle backspace / deletion
    if (newText.length < oldText.length) {
      if (oldText.endsWith('/') &&
          newText == oldText.substring(0, oldText.length - 1)) {
        if (newText.length == 2 &&
            newText.startsWith('0') &&
            newText[1] != '0') {
          return const TextEditingValue(
            text: '',
            selection: TextSelection.collapsed(offset: 0),
          );
        }
        final truncated = newText.substring(0, newText.length - 1);
        return TextEditingValue(
          text: truncated,
          selection: TextSelection.collapsed(offset: truncated.length),
        );
      }
      return newValue;
    }

    // Only allow digits
    final digits = newText.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    // If only 1 digit entered
    if (digits.length == 1) {
      final first = int.parse(digits[0]);
      if (newText.contains('/')) {
        return TextEditingValue(
          text: '0$digits/',
          selection: const TextSelection.collapsed(offset: 3),
        );
      }
      if (first > 1) {
        // Digits 2-9 cannot have another digit following them to form a valid month (e.g. 20-99).
        // Automatically format to '0X/'
        return TextEditingValue(
          text: '0$digits/',
          selection: const TextSelection.collapsed(offset: 3),
        );
      }
      return TextEditingValue(
        text: digits,
        selection: const TextSelection.collapsed(offset: 1),
      );
    }

    // 2 or more digits entered: validate month
    final monthStr = digits.substring(0, 2);
    final month = int.tryParse(monthStr) ?? 0;
    if (month < 1 || month > 12) {
      // Month cannot be 00 or greater than 12 -> block typing this digit
      return oldValue;
    }

    final buffer = StringBuffer();
    buffer.write(monthStr);
    buffer.write('/');

    // Handle year (max 2 digits: YY)
    if (digits.length > 2) {
      final yearDigits =
          digits.substring(2, digits.length > 4 ? 4 : digits.length);
      buffer.write(yearDigits);
    }

    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class CardCvvFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var text = newValue.text;
    if (text.length > 4) {
      text = text.substring(0, 4);
    }
    return newValue.copyWith(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

class ExpiryDateFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (text.isEmpty) {
      return newValue;
    }

    if (text.length == 1) {
      final first = int.parse(text[0]);
      if (first > 1) {
        return const TextEditingValue(
          text: '',
          selection: TextSelection.collapsed(offset: 0),
        );
      }
      return newValue;
    }

    if (text.length >= 2) {
      final month = int.tryParse(text.substring(0, 2)) ?? 0;
      if (month < 1 || month > 12) {
        return oldValue;
      }
    }

    final buffer = StringBuffer();
    for (int i = 0; i < text.length && i < 4; i++) {
      buffer.write(text[i]);
      if (i == 1 && text.length > 2) {
        buffer.write(' / ');
      }
    }
    final string = buffer.toString();
    return TextEditingValue(
      text: string,
      selection: TextSelection.collapsed(offset: string.length),
    );
  }
}

