import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:smart_sports/bookings/services/reservation_timer_manager.dart';
import 'package:smart_sports/core/services/payment_settings_service.dart';
import 'package:smart_sports/shared/widgets/custom_app_bar.dart';

import '../../../role_specific/common/role_router.dart';
import '../../providers/booking_provider.dart';
import '../booking_management_screen.dart';

class PaymentMethodScreen extends ConsumerStatefulWidget {
  final String? selectedClub;
  final String? selectedSport;
  final String? selectedArea;
  final DateTime? selectedDate;
  final RangeValues? distanceRange;
  final UserRole? role;
  final double amountToPay;
  final Map<String, dynamic>? bookingRequestData;
  final int? bookingId;
  final double? totalAmt;
  final String? userCurrency;
  final double? totalAmtInUserCurrency;

  const PaymentMethodScreen({
    super.key,
    this.selectedClub,
    this.selectedSport,
    this.selectedArea,
    this.selectedDate,
    this.distanceRange,
    this.role,
    required this.amountToPay,
    this.bookingRequestData,
    this.bookingId,
    this.totalAmt,
    this.userCurrency,
    this.totalAmtInUserCurrency,
  });

  @override
  ConsumerState<PaymentMethodScreen> createState() => _PaymentMethodScreenState();
}

class _PaymentMethodScreenState extends ConsumerState<PaymentMethodScreen> {
  String selectedPaymentMethod = 'CREDIT/DEBIT CARD';
  bool isCreditCardExpanded = true;
  bool isPayPalExpanded = false;
  bool isZelleExpanded = false;
  bool _isProcessing = false;

  final TextEditingController nameOnCardController = TextEditingController();
  final TextEditingController cardNumberController = TextEditingController();
  final TextEditingController expiryDateController = TextEditingController();
  final TextEditingController cvvController = TextEditingController();

  @override
  void dispose() {
    nameOnCardController.dispose();
    cardNumberController.dispose();
    expiryDateController.dispose();
    cvvController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE5EFF6),
      appBar: CustomAppBar(
        title: 'PAYMENT METHOD',
        role: widget.role,
        backgroundColor: const Color(0xFFE5EFF6),
        onBackTap: () => Navigator.of(context).pop(),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Amount To Pay Section
            _buildAmountToPaySection(),
            const SizedBox(height: 16),

            // Payment Method Section
            _buildPaymentMethodSection(),
            const SizedBox(height: 16),

            // Final Payment Details Section
            _buildFinalPaymentDetailsSection(),
            const SizedBox(height: 80), // Space for bottom buttons
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: const BoxDecoration(color: Color(0xFFE5EFF6)),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFCDE2F0), Color(0xFFE1EDF6)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        spreadRadius: 1,
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: _isProcessing ? null : () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: Text(
                      'Cancel',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF1B2341),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF22284F), Color(0xFF2C3F52)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        spreadRadius: 1,
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: _isProcessing ? null : _handlePayNow,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: _isProcessing
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : Text(
                            'Pay Now',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAmountToPaySection() {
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
                color: Colors.black.withOpacity(0.1),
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
                        (widget.userCurrency ?? "USD").toUpperCase(),
                        style: GoogleFonts.montserrat(
                          fontWeight: FontWeight.w800,
                          fontSize: 10.5,
                          color: const Color(0xFF1E2838),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        widget.totalAmtInUserCurrency != null
                            ? widget.totalAmtInUserCurrency!.toStringAsFixed(0)
                            : widget.amountToPay.toStringAsFixed(0),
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

  Widget _buildPaymentMethodSection() {
    final paymentSettings = ref.read(paymentSettingsServiceProvider.notifier);
    final bool isStripeEnabled = paymentSettings.isStripeEnabled;
    final bool isPaypalEnabled = paymentSettings.isPaypalEnabled;
    final bool isBankTransferEnabled = paymentSettings.isBankTransferEnabled;

    final List<Widget Function(bool isFirst, bool isLast)> availableMethods = [];

    if (isStripeEnabled) {
      availableMethods.add(
        (isFirst, isLast) => _buildPaymentMethodCard(
          'CREDIT / DEBIT CARD',
          const Icon(Icons.credit_card, size: 24, color: Color(0xFF2C3F52)),
          isCreditCardExpanded,
          () {
            setState(() {
              isCreditCardExpanded = !isCreditCardExpanded;
              if (isCreditCardExpanded) {
                isPayPalExpanded = false;
                isZelleExpanded = false;
                selectedPaymentMethod = 'CREDIT/DEBIT CARD';
              }
            });
          },
          _buildCreditCardForm(),
          isFirst: isFirst,
          isLast: isLast,
        ),
      );
    }

    if (isPaypalEnabled) {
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
          isPayPalExpanded,
          () {
            setState(() {
              isPayPalExpanded = !isPayPalExpanded;
              if (isPayPalExpanded) {
                isCreditCardExpanded = false;
                isZelleExpanded = false;
                selectedPaymentMethod = 'PAYPAL';
              }
            });
          },
          _buildPayPalForm(),
          isFirst: isFirst,
          isLast: isLast,
        ),
      );
    }

    if (isBankTransferEnabled) {
      availableMethods.add(
        (isFirst, isLast) => _buildPaymentMethodCard(
          'ZELLE',
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: const Color(0xFF741CE5),
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Center(
              child: Text(
                'Z',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ),
          isZelleExpanded,
          () {
            setState(() {
              isZelleExpanded = !isZelleExpanded;
              if (isZelleExpanded) {
                isCreditCardExpanded = false;
                isPayPalExpanded = false;
                selectedPaymentMethod = 'ZELLE';
              }
            });
          },
          _buildZelleForm(),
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
                color: Colors.black.withOpacity(0.25),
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
                    color: Colors.black.withOpacity(0.05),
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
          Divider(color: Colors.grey.withOpacity(0.3), height: 1, thickness: 1),
      ],
    );
  }

  Widget _buildCreditCardForm() {
    return Column(
      children: [
        // Name On Card
        _buildInputField(
          'Name On Card',
          'Enter name as shown on card',
          nameOnCardController,
        ),
        const SizedBox(height: 12),
        // Card Number
        _buildInputField(
          'Card Number',
          'Enter card number',
          cardNumberController,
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
                expiryDateController,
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
                cvvController,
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

  Widget _buildPayPalForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'https://www.paypal.com/paypalme/sekaiichikk',
          style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Colors.blue.shade700,
          ),
        ),
        const SizedBox(height: 16),
        _buildInputField(
          'Send Payment To Paypal ID',
          'sushant.godghate@sekai-ichi.com',
          TextEditingController(text: 'sushant.godghate@sekai-ichi.com'),
          enabled: false,
          filledColor: const Color(0xFFE2E1E1),
        ),
      ],
    );
  }

  Widget _buildZelleForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'https://www.zelle.com/zelleme/sekaiichikk',
          style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Colors.blue.shade700,
          ),
        ),
        const SizedBox(height: 16),
        _buildInputField(
          'Send Payment To Zelle ID',
          'sushant.godghate@sekai-ichi.com',
          TextEditingController(text: 'sushant.godghate@sekai-ichi.com'),
          enabled: false,
          filledColor: const Color(0xFFE2E1E1),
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
          // Forced uniform height
          alignment: Alignment.center,
          padding: EdgeInsets.only(left: 2.w, right: 2.w),
          decoration: BoxDecoration(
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
                counterText: '', // Hide the max length counter
                hintStyle: GoogleFonts.poppins(fontSize: 12, color: Colors.grey.shade400),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 4.h),
                // Relies on textAlignVertical for centering
                isDense: true,
                suffixIcon: suffixIcons != null
                    ? UnconstrainedBox(child: suffixIcons)
                    : null,
                suffixIconConstraints: const BoxConstraints(
                  maxHeight: 31,
                ), // Prevents icons from blowing up the height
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

  Widget _buildFinalPaymentDetailsSection() {
    final currentDateStr = widget.selectedDate != null
        ? DateFormat('E, MMM d .yyyy').format(widget.selectedDate!)
        : DateFormat('E, MMM d .yyyy').format(DateTime.now());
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
                color: Colors.black.withOpacity(0.25),
                spreadRadius: 0,
                blurRadius: 10,
                offset: const Offset(10, 10),
              ),
            ],
          ),
          child: Column(
            children: [
              _buildPaymentDetailRow('Payment Method:', selectedPaymentMethod),
              _buildPaymentDetailRow('Payment Status:', 'BEING PROCESSED'),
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

  Future<void> _handlePayNow() async {
    // Validate form based on selected payment method
    if (selectedPaymentMethod == 'CREDIT/DEBIT CARD') {
      if (nameOnCardController.text.isEmpty ||
          cardNumberController.text.isEmpty ||
          expiryDateController.text.isEmpty ||
          cvvController.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Please fill in all credit card details',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        );
        return;
      }
    }

    setState(() {
      _isProcessing = true;
    });

    final payload = widget.bookingRequestData;
    if (payload != null) {
      // Check if reservation is still active
      // final isReservationActive = ReservationTimerManager().isReservationActive(payload);
      // if (!isReservationActive) {
      //   setState(() {
      //     _isProcessing = false;
      //   });
      //   if (mounted) {
      //     SlotExpirationDialog.show(context);
      //   }
      //   return;
      // }

      debugPrint('=== Submitting Booking Payload to API ===');
      debugPrint(const JsonEncoder.withIndent('  ').convert(payload));

      if (selectedPaymentMethod == 'CREDIT/DEBIT CARD') {
        try {
          final bookingIdStr = widget.bookingId?.toString() ?? '0';

          final setupIntentBody = <String, dynamic>{
            'booking_id': bookingIdStr,
            'corporate_payment_faild': widget.role == UserRole.corporate ? true : false,
          };

          debugPrint('=== Calling createSetupIntentForBooking ===');
          final setupIntentResponse = await ref
              .read(bookingRepositoryProvider)
              .createSetupIntentForBooking(setupIntentBody);
          final clientSecret = setupIntentResponse['clientSecret'] as String?;
          final customerId = setupIntentResponse['customerId'] as String?;

          if (clientSecret == null) {
            throw Exception('Failed to get clientSecret from create-setup-intent');
          }

          final expiryParts = expiryDateController.text.split('/');
          final expMonth = int.tryParse(expiryParts[0].trim()) ?? 0;
          final expYear = expiryParts.length > 1
              ? int.tryParse('20${expiryParts[1].trim()}') ?? 0
              : 0;

          await Stripe.instance.dangerouslyUpdateCardDetails(
            CardDetails(
              number: cardNumberController.text.replaceAll(' ', ''),
              expirationMonth: expMonth,
              expirationYear: expYear,
              cvc: cvvController.text,
            ),
          );

          final setupIntent = await Stripe.instance.confirmSetupIntent(
            paymentIntentClientSecret: clientSecret,
            params: PaymentMethodParams.card(
              paymentMethodData: PaymentMethodData(
                billingDetails: BillingDetails(name: nameOnCardController.text),
              ),
            ),
          );

          final stripePaymentMethodId = setupIntent.paymentMethodId;

          debugPrint('=== Calling createBookingPayment ===');
          final paymentBody = <String, dynamic>{
            'stripe_payment_method_id': stripePaymentMethodId,
            'customer_id': customerId,
          };

          final paymentResponse = await ref
              .read(bookingRepositoryProvider)
              .createBookingPayment(bookingIdStr, paymentBody);

          debugPrint('=== createBookingPayment Response ===');
          debugPrint(json.encode(paymentResponse));

          debugPrint('=== Calling saveStripePaymentDetails ===');
          final saveDetailsResponse = await ref
              .read(bookingRepositoryProvider)
              .saveStripePaymentDetails(bookingIdStr);

          debugPrint('=== saveStripePaymentDetails Response ===');
          debugPrint(json.encode(saveDetailsResponse));

          // Call delete reserve slot API with the booking ID upon successful save of stripe payment details
          final bookingId = widget.bookingId?.toString() ?? bookingIdStr;
          final payload = widget.bookingRequestData;
          if (payload != null && bookingId.isNotEmpty && bookingId != '0') {
            // debugPrint(
            //   '=== Calling Delete Reserve Slots API after Stripe Payment Success with ID: $bookingId ===',
            // );
            // await ReservationTimerManager().releaseReservation(
            //   payload,
            //   id: bookingId,
            //   force: true,
            // );
            ReservationTimerManager().markAsCompleted(payload);
          }

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Booking and Payment processed successfully!',
                  style: GoogleFonts.poppins(),
                ),
                backgroundColor: Colors.green,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            );
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(
                builder: (context) => BookingManagementScreen(role: widget.role),
              ),
              (route) => route.isFirst,
            );
          }
        } catch (e) {
          debugPrint('Error in Stripe payment flow: $e');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Payment failed: $e', style: GoogleFonts.poppins()),
                backgroundColor: Colors.red,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            );
          }
        } finally {
          if (mounted) {
            setState(() {
              _isProcessing = false;
            });
          }
        }
      } else {
        // Fallback for other methods if any
        if (mounted) {
          setState(() {
            _isProcessing = false;
          });
        }
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'No booking data available to process.',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        );
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  LinearGradient _getRoleGradient(UserRole role) {
    switch (role) {
      case UserRole.club:
        return const LinearGradient(
          colors: [Color(0xFF283048), Color(0xFF859398)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case UserRole.coach:
        return const LinearGradient(
          colors: [Color(0xFF667eea), Color(0xFF764ba2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case UserRole.corporate:
        return const LinearGradient(
          colors: [Color(0xFFf093fb), Color(0xFFf5576c)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case UserRole.merchandiser:
        return const LinearGradient(
          colors: [Color(0xFF009A69), Color(0xFF232534)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case UserRole.member:
        return const LinearGradient(
          colors: [Color(0xFF283048), Color(0xFF859398)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case UserRole.freelancer:
        return const LinearGradient(
          colors: [Color(0xFF007BFF), Color(0xFF0056CC)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
    }
  }
}

class _InnerShadowPainter extends CustomPainter {
  final Color backgroundColor;

  _InnerShadowPainter({this.backgroundColor = Colors.white});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(5));

    // Draw solid background
    final bgPaint = Paint()..color = backgroundColor;
    canvas.drawRRect(rrect, bgPaint);

    canvas.save();
    canvas.clipRRect(rrect);

    final sigma = 4.0 / 2.0;

    // Shadow 1: Figma X: -2, Y: -2, Blur: 4
    final shadowPaint1 = Paint()
      ..color = Colors.black.withOpacity(0.25)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma);
    final path1 = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(rect.inflate(20))
      ..addRRect(rrect.shift(const Offset(-2, -2)));
    canvas.drawPath(path1, shadowPaint1);

    // Shadow 2: Figma X: 2, Y: 2, Blur: 4
    final shadowPaint2 = Paint()
      ..color = Colors.black.withOpacity(0.25)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma);
    final path2 = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(rect.inflate(20))
      ..addRRect(rrect.shift(const Offset(2, 2)));
    canvas.drawPath(path2, shadowPaint2);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text.replaceAll(RegExp(r'\s+'), '');
    final buffer = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      buffer.write(text[i]);
      var nonZeroIndex = i + 1;
      if (nonZeroIndex % 4 == 0 && nonZeroIndex != text.length) {
        buffer.write(' ');
      }
    }
    final string = buffer.toString();
    return TextEditingValue(
      text: string,
      selection: TextSelection.collapsed(offset: string.length),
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
