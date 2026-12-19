import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/onboarding/screens/onboarding_screen.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/registration_constants.dart';
import '../../../core/providers/subscription_provider.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/storage_service.dart';
import '../../providers/auth_provider.dart';
import '../../repository/auth_repository.dart';

class PaymentConfirmationPage extends StatefulWidget {
  final double amount;
  final String paymentMethod;
  final String? referenceNumber;
  final File? receiptImage;
  final String? clientSecret;
  final String? stripePaymentMethodId;
  final CardFieldInputDetails? cardFieldDetails;
  final String? nameOnCard;
  final String? subscriptionId; // Required only when Add Club or Branch

  const PaymentConfirmationPage({
    super.key,
    required this.amount,
    required this.paymentMethod,
    this.referenceNumber,
    this.receiptImage,
    this.clientSecret,
    this.stripePaymentMethodId,
    this.cardFieldDetails,
    this.nameOnCard,
    this.subscriptionId,
  });

  @override
  State<PaymentConfirmationPage> createState() => _PaymentConfirmationPageState();
}

class _PaymentConfirmationPageState extends State<PaymentConfirmationPage> {
  final StorageService _storageService = StorageService();
  final AuthRepository _authRepository = AuthRepository();

  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _storageService.getString('user_role').then((role) {
      final r = role?.trim().toLowerCase();
      if (r == 'member' || r == 'club') {
        AuthService().updateStoredRegistrationStep('5');
        _storageService.saveString('user_subscription_type', 'Paid');
        _storageService.saveString('pending_payment_amount', widget.amount.toString());
        if (widget.subscriptionId != null && widget.subscriptionId!.isNotEmpty) {
          _storageService.saveString('pending_subscription_id', widget.subscriptionId!);
        }
      }
    });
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
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: EdgeInsets.all(4.w),
                      decoration: BoxDecoration(
                        color: Colors.black,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: const Icon(
                        Icons.arrow_back,
                        color: Colors.white,
                        size: 14,
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Text(
                    'Payment Confirmation',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18.sp,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Roboto',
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE2F0FD),
      appBar: _buildAppBar(),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFFE2F0FD),
              Color(0xFFF1F8FE),
              Color(0xFFD3EBFD),
            ],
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
                          padding: EdgeInsets.all(20.w),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildAmountSection(),
                              SizedBox(height: 24.h),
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

  Widget _buildFinalPaymentDetails() {
    final method = widget.paymentMethod;
    String status = _isProcessing ? 'BEING PROCESSED' : 'READY TO PAY';

    final formattedMethod = method.toUpperCase() == 'CREDIT / DEBIT CARD'
        ? 'CREDIT / DEBIT CARD'
        : method.toUpperCase();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Final Payment Details',
          style: TextStyle(
            fontSize: 16.sp,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0F172A),
          ),
        ),
        SizedBox(height: 12.h),
        Container(
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: const Color(0xFFCBE6F9), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8.r,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildCustomDisplayField('Payment Method', formattedMethod),
              SizedBox(height: 14.h),
              _buildCustomDisplayField(
                'Payment Status',
                status,
                valueColor: _isProcessing ? Colors.orange.shade900 : const Color(0xFF24344B),
                bgColor: _isProcessing ? Colors.orange.shade50 : const Color(0xFFE2F0FD),
                borderColor: _isProcessing ? Colors.orange.shade300 : const Color(0xFFB5D3F0),
                trailing: _isProcessing
                    ? SizedBox(
                        width: 16.w,
                        height: 16.h,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.w,
                          color: Colors.orange.shade800,
                        ),
                      )
                    : Icon(
                        Icons.check_circle_rounded,
                        color: const Color(0xFF24344B),
                        size: 20.sp,
                      ),
              ),
              SizedBox(height: 14.h),
              Row(
                children: [
                  Expanded(
                    child: _buildCustomDisplayField('Payment Date', _getCurrentDate()),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: _buildCustomDisplayField('Payment Time', _getCurrentTime()),
                  ),
                ],
              ),
              if (widget.paymentMethod == 'BANK TRANSFER') ...[
                if (widget.referenceNumber != null && widget.referenceNumber!.isNotEmpty) ...[
                  SizedBox(height: 14.h),
                  _buildCustomDisplayField('Reference Number', widget.referenceNumber!),
                ],
                if (widget.receiptImage != null) ...[
                  SizedBox(height: 14.h),
                  _buildCustomLabel('Payment Receipt'),
                  SizedBox(height: 6.h),
                  _buildReceiptPreview(),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCustomLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 14.sp,
        fontWeight: FontWeight.bold,
        color: const Color(0xFF0F172A),
      ),
    );
  }

  Widget _buildCustomDisplayField(
    String label,
    String value, {
    Color? valueColor,
    Color? bgColor,
    Color? borderColor,
    Widget? trailing,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildCustomLabel(label),
        SizedBox(height: 6.h),
        Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
          decoration: BoxDecoration(
            color: bgColor ?? const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(8.r),
            border: Border.all(color: borderColor ?? const Color(0xFFCBD5E1), width: 1),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                    color: valueColor ?? const Color(0xFF0F172A),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (trailing != null) ...[
                SizedBox(width: 8.w),
                trailing,
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildReceiptPreview() {
    if (widget.receiptImage == null) return const SizedBox.shrink();

    return Container(
      padding: EdgeInsets.all(10.w),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            width: 40.w,
            height: 40.h,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6.r),
              image: DecorationImage(
                image: FileImage(widget.receiptImage!),
                fit: BoxFit.cover,
              ),
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(
              widget.receiptImage!.path.split('/').last,
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF0F172A),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const Icon(Icons.check_circle, color: Colors.green, size: 18),
        ],
      ),
    );
  }

  Widget _buildCustomGradientButton({
    required String text,
    required VoidCallback onTap,
    required List<Color> gradientColors,
    required Color textColor,
    bool isProcessing = false,
  }) {
    return GestureDetector(
      onTap: isProcessing ? null : onTap,
      child: Container(
        height: 44.h,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: gradientColors,
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(30.r),
          border: Border.all(color: Colors.white, width: 2.w),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.12),
              blurRadius: 6.r,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: isProcessing
            ? SizedBox(
                height: 18.h,
                width: 18.w,
                child: CircularProgressIndicator(
                  strokeWidth: 2.w,
                  valueColor: AlwaysStoppedAnimation<Color>(textColor),
                ),
              )
            : Text(
                text,
                style: TextStyle(
                  color: textColor,
                  fontSize: 13.sp,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
      ),
    );
  }

  Widget _buildBottomNavigation() {
    return Row(
      children: [
        Expanded(
          flex: 1,
          child: _buildCustomGradientButton(
            text: 'BACK',
            onTap: _isProcessing ? () {} : () => Navigator.pop(context),
            gradientColors: const [
              Color(0xFFE2F0FD),
              Color(0xFFB5D3F0),
            ],
            textColor: const Color(0xFF24344B),
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          flex: 2,
          child: _buildCustomGradientButton(
            text: 'PAY NOW',
            onTap: _isProcessing ? () {} : _processPayment,
            gradientColors: const [
              Color(0xFF24344B),
              Color(0xFF1E293B),
            ],
            textColor: Colors.white,
            isProcessing: _isProcessing,
          ),
        ),
      ],
    );
  }

  String _getCurrentDate() {
    final now = DateTime.now();
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${now.year} ${months[now.month - 1]} ${now.day.toString().padLeft(2, '0')}';
  }

  String _getCurrentTime() {
    final now = DateTime.now();
    return '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
  }

  void _processPayment() async {
    setState(() {
      _isProcessing = true;
    });

    try {
      if (widget.paymentMethod == 'CREDIT / DEBIT CARD') {
        await _processStripePayment();
      } else if (widget.paymentMethod == 'BANK TRANSFER') {
        await _processBankTransferPayment();
      } else if (widget.paymentMethod == 'PAYPAL') {
        await _processPayPalPayment();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Payment failed: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Process Stripe payment
  Future<void> _processStripePayment() async {
    try {
      // Validate card details from CardField
      if (widget.cardFieldDetails == null || !widget.cardFieldDetails!.complete) {
        throw Exception('Please enter complete card details');
      }

      // Create PaymentMethod from CardField details
      // CardField securely tokenizes the card and we can create PaymentMethod
      final paymentMethod = await Stripe.instance.createPaymentMethod(
        params: const PaymentMethodParams.card(paymentMethodData: PaymentMethodData()),
      );

      final paymentMethodId = paymentMethod.id;

      // Save payment information
      // Subscription creation is handled on the backend when payment info is saved
      final paymentInfoRequest = SavePaymentInformationRequest(
        paymentMethod: 'Stripe',
        stripePaymentMethodId: paymentMethodId,
        subscriptionId: widget.subscriptionId,
      );

      await _authRepository.savePaymentInformation(paymentInfoRequest);

      // Show success
      await _showPaymentSuccess();
    } on StripeException catch (e) {
      throw Exception('Stripe error: ${e.error.message ?? e.toString()}');
    } catch (e) {
      rethrow;
    }
  }

  /// Process Bank Transfer payment
  Future<void> _processBankTransferPayment() async {
    if (widget.receiptImage == null) {
      throw Exception('Receipt image is required');
    }

    final paymentInfoRequest = SavePaymentInformationRequest(
      paymentMethod: 'Bank Transfer',
      referenceNumber: widget.referenceNumber,
      paymentReceiptImagePath: widget.receiptImage!.path,
      subscriptionId: widget.subscriptionId,
    );

    await _authRepository.savePaymentInformation(paymentInfoRequest);
    await _showPaymentSuccess();
  }

  /// Process PayPal payment
  Future<void> _processPayPalPayment() async {
    final paymentInfoRequest = SavePaymentInformationRequest(
      paymentMethod: 'Paypal',
      subscriptionId: widget.subscriptionId,
    );

    await _authRepository.savePaymentInformation(paymentInfoRequest);
    await _showPaymentSuccess();
  }

  /// Show payment success dialog
  Future<void> _showPaymentSuccess() async {
    if (!mounted) return;

    setState(() {
      _isProcessing = false;
    });

    // Get user role from storage; fall back to temp role from registration so we don't assign member by mistake
    String? userRoleStr = await _storageService.getString('user_role');
    if (userRoleStr == null || userRoleStr.trim().isEmpty) {
      userRoleStr = await _storageService.getString(RegistrationConstants.KEY_TEMP_ROLE);
      if (userRoleStr != null && userRoleStr.trim().isNotEmpty) {
        await _storageService.saveString('user_role', userRoleStr.trim());
      }
    }

    final role = (userRoleStr ?? '').trim().toLowerCase();
    final isRoleHandled = ['member', 'club', 'merchandiser', 'merchandizer', 'coach', 'corporate', 'freelancer'].contains(role);

    // Clear pending payment data
    await _storageService.remove('pending_payment_amount');
    await _storageService.remove('pending_subscription_id');
    await _storageService.remove(RegistrationConstants.KEY_REGISTRATION_STEP);
    await _storageService.remove(RegistrationConstants.KEY_TEMP_ROLE);

    // Save registration complete
    await _storageService.saveString(
      RegistrationConstants.KEY_REGISTRATION_COMPLETE,
      'true',
    );
    if (isRoleHandled) {
      await AuthService().updateStoredRegistrationStep('End');
      await _storageService.saveString('user_subscription_type', 'Paid');
    } else {
      await _storageService.remove(RegistrationConstants.KEY_LOCAL_REGISTRATION_STEP);
    }

    if (!mounted) return;

    // Unused userRole removed

    // Capture page context and container before showing dialog so we can use them
    // after the dialog is closed (dialog context is deactivated after pop())
    final pageContext = context;
    final container = ProviderScope.containerOf(pageContext);
    final navigator = Navigator.of(pageContext);

    // Show success dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
        elevation: 0,
        backgroundColor: Colors.transparent,
        child: Container(
          padding: EdgeInsets.all(20.w),
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.rectangle,
            borderRadius: BorderRadius.circular(20.r),
            boxShadow: const [
              BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 10)),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.check_rounded, color: Colors.green, size: 48.sp),
              ),
              SizedBox(height: 20.h),
              Text(
                'Payment Successful!',
                style: TextStyle(
                  fontSize: 22.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              SizedBox(height: 12.h),
              Text(
                'Your payment of USD ${widget.amount % 1 == 0 ? widget.amount.toInt().toString() : widget.amount.toStringAsFixed(2)} has been processed successfully.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15.sp, color: Colors.black54, height: 1.4),
              ),
              SizedBox(height: 24.h),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4), // Green 50
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(color: const Color(0xFFBBF7D0)), // Green 200
                ),
                child: Row(
                  children: [
                    Icon(Icons.verified, color: Colors.green, size: 24.sp),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Text(
                        'Your membership has been activated!',
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                          color: Colors.green.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 32.h),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    Navigator.of(dialogContext).pop(); // Close dialog
                    await _storageService.saveString(
                      RegistrationConstants.KEY_REGISTRATION_COMPLETE,
                      'true',
                    );
                    final userRoleStr = await _storageService.getString('user_role');
                    final role = (userRoleStr ?? '').trim().toLowerCase();
                    final isRoleHandled = ['member', 'club', 'merchandiser', 'merchandizer', 'coach', 'corporate', 'freelancer'].contains(role);
                    if (isRoleHandled) {
                      await AuthService().updateStoredRegistrationStep('End');
                      await _storageService.saveString('user_subscription_type', 'Paid');
                    } else {
                      await _storageService.remove(RegistrationConstants.KEY_LOCAL_REGISTRATION_STEP);
                    }
                    await _storageService.remove('pending_payment_amount');
                    await _storageService.remove('pending_subscription_id');
                    await _storageService.remove(RegistrationConstants.KEY_REGISTRATION_STEP);
                    await _storageService.remove(RegistrationConstants.KEY_TEMP_ROLE);
                    // Use captured page refs (dialog context is invalid after pop)
                    try {
                      await container.read(authStateProvider.notifier).refreshProfile();
                    } catch (_) {}
                    container.invalidate(subscriptionsProvider);
                    if (!pageContext.mounted) return;
                    final dashboard = const OnboardingScreen();
                    navigator.pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => dashboard),
                      (route) => false, // Remove all previous routes
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    padding: EdgeInsets.symmetric(vertical: 16.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    'Continue',
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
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
}
