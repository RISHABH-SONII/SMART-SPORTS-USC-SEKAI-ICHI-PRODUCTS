import 'package:flutter/material.dart';
import 'standard_income_payment_gateway_dialog.dart';

export 'standard_income_payment_gateway_dialog.dart';

/// Full screen wrapper for [StandardIncomePaymentGatewayDialog].
/// Can be opened as a Route or directly as a Dialog via `StandardIncomePaymentGatewayDialog.show(context)`.
class StandardIncomePaymentGatewayPage extends StatelessWidget {
  final String? role;
  final String? noticeText;
  final VoidCallback? onCancel;
  final VoidCallback? onBack;
  final VoidCallback? onNext;
  final VoidCallback? onConnectStripe;
  final VoidCallback? onSkip;
  final bool initialConnected;
  final bool initialSkipped;
  final int? userId;

  const StandardIncomePaymentGatewayPage({
    super.key,
    this.role,
    this.noticeText,
    this.onCancel,
    this.onBack,
    this.onNext,
    this.onConnectStripe,
    this.onSkip,
    this.initialConnected = false,
    this.initialSkipped = false,
    this.userId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black.withValues(alpha: 0.55),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: StandardIncomePaymentGatewayDialog(
              role: role,
              noticeText: noticeText,
              onCancel: onCancel,
              onBack: onBack,
              onNext: onNext,
              onConnectStripe: onConnectStripe,
              onSkip: onSkip,
              initialConnected: initialConnected,
              initialSkipped: initialSkipped,
              userId: userId,
            ),
          ),
        ),
      ),
    );
  }
}
