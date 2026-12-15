import 'package:flutter/material.dart';
import '../../../../profile/widgets/profile_tabs/sub_widgets/club_stripe_onboarding_card.dart';
import '../forms/club/club_income_payment_gateway_dialog.dart';
import 'standard_income_payment_gateway_dialog.dart';

export '../forms/club/club_income_payment_gateway_dialog.dart';
export 'standard_income_payment_gateway_dialog.dart';

/// Unified Entry Point Dialog for Stripe "My Income Payment Gateway" across all roles:
/// - If `role == 'club'`: Renders the multi-branch & payment method UI ([ClubIncomePaymentGatewayDialog]).
/// - For all other roles (`coach`, `freelancer`, `merchandiser`, `corporate`, `member`):
///   Renders the standard event/tournament notice UI ([StandardIncomePaymentGatewayDialog]).
class IncomePaymentGatewayDialog extends StatelessWidget {
  final String role;
  final List<ClubBranchStripeItem>? initialBranches;
  final String? noticeText;
  final VoidCallback? onCancel;
  final VoidCallback? onBack;
  final VoidCallback? onNext;
  final VoidCallback? onConnectStripe;
  final VoidCallback? onSkip;
  final bool initialConnected;
  final bool initialSkipped;
  final int? clubId;
  final int? userId;

  const IncomePaymentGatewayDialog({
    super.key,
    required this.role,
    this.initialBranches,
    this.noticeText,
    this.onCancel,
    this.onBack,
    this.onNext,
    this.onConnectStripe,
    this.onSkip,
    this.initialConnected = false,
    this.initialSkipped = false,
    this.clubId,
    this.userId,
  });

  /// Single unified static helper method to display the dialog for ANY role:
  ///
  /// ```dart
  /// // For Club:
  /// await IncomePaymentGatewayDialog.show(context, role: 'club', initialBranches: branches);
  ///
  /// // For Coach/Freelancer/Corporate etc.:
  /// await IncomePaymentGatewayDialog.show(context, role: 'coach');
  /// ```
  static Future<bool?> show(
    BuildContext context, {
    required String role,
    List<ClubBranchStripeItem>? initialBranches,
    String? noticeText,
    VoidCallback? onCancel,
    VoidCallback? onBack,
    VoidCallback? onNext,
    VoidCallback? onConnectStripe,
    VoidCallback? onSkip,
    bool initialConnected = false,
    bool initialSkipped = false,
    int? clubId,
    int? userId,
  }) {
    final bool isClub = role.trim().toLowerCase() == 'club';

    if (isClub) {
      return ClubIncomePaymentGatewayDialog.show(
        context,
        initialBranches: initialBranches,
        onCancel: onCancel,
        onBack: onBack,
        onNext: onNext,
        clubId: clubId,
        userId: userId,
      );
    }

    return StandardIncomePaymentGatewayDialog.show(
      context,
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isClub = role.trim().toLowerCase() == 'club';

    if (isClub) {
      return ClubIncomePaymentGatewayDialog(
        initialBranches: initialBranches,
        onCancel: onCancel,
        onBack: onBack,
        onNext: onNext,
        clubId: clubId,
        userId: userId,
      );
    }

    return StandardIncomePaymentGatewayDialog(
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
    );
  }
}

