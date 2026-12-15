import 'package:flutter/material.dart';
import '../../../../../profile/widgets/profile_tabs/sub_widgets/club_stripe_onboarding_card.dart';
import 'club_income_payment_gateway_dialog.dart';

export 'club_income_payment_gateway_dialog.dart';

/// Full screen wrapper for [ClubIncomePaymentGatewayDialog].
/// Can be opened as a Route or directly as a Dialog via `ClubIncomePaymentGatewayDialog.show(context)`.
class ClubIncomePaymentGatewayPage extends StatelessWidget {
  final List<ClubBranchStripeItem>? initialBranches;
  final VoidCallback? onCancel;
  final VoidCallback? onBack;
  final VoidCallback? onNext;
  final int? clubId;
  final int? userId;

  const ClubIncomePaymentGatewayPage({
    super.key,
    this.initialBranches,
    this.onCancel,
    this.onBack,
    this.onNext,
    this.clubId,
    this.userId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black.withValues(alpha: 0.55),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: ClubIncomePaymentGatewayDialog(
              initialBranches: initialBranches,
              onCancel: onCancel,
              onBack: onBack,
              onNext: onNext,
              clubId: clubId,
              userId: userId,
            ),
          ),
        ),
      ),
    );
  }
}
