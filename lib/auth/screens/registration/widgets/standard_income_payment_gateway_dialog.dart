import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/services/stripe_connect_service.dart';
import '../../../../shared/widgets/snack_bar_utils.dart';
import '../../../providers/auth_provider.dart';
import '../../../../profile/services/stripe_manual_download_service.dart';
import '../../../../profile/widgets/profile_tabs/sub_widgets/stripe_connect_button.dart';
import '../../../../shared/providers/stripe_onboarding_manual_provider.dart';
import '../../../../shared/widgets/app_download_progress_bar.dart';
import 'stripe_skip_button.dart';

/// Standard Sign Up Step Dialog: "My Income Payment Gateway"
/// Designed for all non-Club roles (Coach, Freelancer, Merchandiser, Corporate, Member).
/// Styled strictly according to the Sign Up screen design language & user screenshot:
/// - Outer container using [AppTheme.userCardGradient], 1.5px white border & soft shadow.
/// - Top header pill using [AppTheme.collapseArrowGradient].
/// - Inner section bordered with "SET UP STRIPE ONBOARDING" header cutout.
/// - Subtitle: "If You Organize Events/Tournaments, You Will Be Able To Receive The Payments Using Following Settings"
/// - [Connect Stripe] and [SKIP] action buttons side-by-side.
/// - "Manual For Stripe Onboarding" card with exact red PDF SVG icon (`assets/icons/pdf_icon.svg`),
///   document metadata, [Preview] and [Download] buttons.
/// - Bottom buttons: [Cancel], [Back], [Next] (compact 35.h height).
class StandardIncomePaymentGatewayDialog extends ConsumerStatefulWidget {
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

  const StandardIncomePaymentGatewayDialog({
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

  /// Helper static method to display the dialog cleanly
  static Future<bool?> show(
    BuildContext context, {
    String? role,
    String? noticeText,
    VoidCallback? onCancel,
    VoidCallback? onBack,
    VoidCallback? onNext,
    VoidCallback? onConnectStripe,
    VoidCallback? onSkip,
    bool initialConnected = false,
    bool initialSkipped = false,
    int? userId,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      // Scope a transparent ScaffoldMessenger inside the dialog route so SnackBars render above the dialog.
      builder: (ctx) => ScaffoldMessenger(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          resizeToAvoidBottomInset: false,
          body: StandardIncomePaymentGatewayDialog(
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
    );
  }

  @override
  ConsumerState<StandardIncomePaymentGatewayDialog> createState() =>
      _StandardIncomePaymentGatewayDialogState();
}

class _StandardIncomePaymentGatewayDialogState
    extends ConsumerState<StandardIncomePaymentGatewayDialog> {
  late bool _isConnected;
  late bool _isSkipped;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _isConnected = widget.initialConnected;
    _isSkipped = widget.initialSkipped;
  }

  Future<void> _handleConnectStripe() async {
    if (widget.onConnectStripe != null) {
      widget.onConnectStripe!();
      return;
    }

    setState(() => _isLoading = true);

    try {
      final authState = ref.read(authStateProvider);
      final user = ref.read(currentUserProvider);
      final email = (user?.email ?? '').trim().isNotEmpty
          ? user!.email.trim()
          : (await StorageService().getString('login_email') ??
              await StorageService().getString('user_email') ??
              '');
      final details = authState.signInResponse?.detailsData;
      final detailsCountry = (details?.coach?.address?.country ??
              details?.corporate?.address?.country ??
              details?.freelancer?.address?.country ??
              details?.merchandizer?.address?.country ??
              '')
          .trim();
      final signupCountry =
          (await StorageService().getString('signup_country') ?? '').trim();
      final country = (user?.country ?? '').trim().isNotEmpty
          ? user!.country!.trim()
          : detailsCountry.isNotEmpty
              ? detailsCountry
              : signupCountry;

      if (!mounted) return;

      final service = ref.read(stripeConnectServiceProvider);
      final result = await service.startOnboarding(
        context: context,
        ref: ref,
        email: email,
        country: country,
        currency: user?.currency,
        isClub: false,
      );

      if (!mounted) return;

      if (result.isSuccess) {
        setState(() {
          _isConnected = true;
          _isSkipped = false;
        });
        SnackBarUtils.showSuccess(
          context,
          message: result.message ?? 'Stripe account connected successfully!',
        );
      } else {
        SnackBarUtils.showError(
          context,
          message: result.message ?? 'Failed to connect Stripe account.',
        );
      }
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(context, message: 'Connection error: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _proceedToNext() {
    if (widget.onNext != null) {
      widget.onNext!();
      return;
    }
    Navigator.of(context).maybePop(true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Proceeding to next step...'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _handleSkip() {
    if (widget.onSkip != null) {
      widget.onSkip!();
      return;
    }

    setState(() {
      _isSkipped = true;
    });
    _proceedToNext();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      // Full width dialog with minimal horizontal padding as requested
      insetPadding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 16.h),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.90,
        ),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            // Matches Sign Up screen design: AppTheme.userCardGradient
            gradient: AppTheme.userCardGradient,
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(color: Colors.white, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 14.h),
          // Dynamic height depending strictly on content, scrollable on compact screens
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // A. Top Header Pill: "My Income Payment Gateway"
              _buildTopHeaderPill(),
              SizedBox(height: 12.h),

              // B. Inner Bordered Card: "SET UP STRIPE ONBOARDING"
              Flexible(
                child: SingleChildScrollView(
                  child: _buildStripeOnboardingBox(),
                ),
              ),
              SizedBox(height: 12.h),

              // C. Bottom Navigation Buttons: [Cancel], [Back], [Next]
              _buildBottomActionButtons(),
            ],
          ),
        ),
      ),
    );
  }

  /// Top centered pill badge: "My Income Payment Gateway"
  Widget _buildTopHeaderPill() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 8.h),
      decoration: BoxDecoration(
        gradient: AppTheme.collapseArrowGradient,
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: Colors.white, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        'My Income Payment Gateway',
        textAlign: TextAlign.center,
        style: GoogleFonts.nunitoSans(
          fontSize: 14.sp,
          fontWeight: FontWeight.w800,
          color: AppTheme.onboardingActiveNavy,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  /// Inner Box: Bordered with "SET UP STRIPE ONBOARDING"
  Widget _buildStripeOnboardingBox() {
    final defaultNotice =
        'If You Organize Events/Tournaments, You Will Be Able To Receive The Payments Using Following Settings';

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Border Container
        Container(
          margin: EdgeInsets.only(top: 10.h),
          padding: EdgeInsets.fromLTRB(10.w, 18.h, 10.w, 16.h),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.28),
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(
              color: Colors.white,
              width: 1.2,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Notice Text (Screenshot 1)
              Text(
                widget.noticeText ?? defaultNotice,
                style: GoogleFonts.nunitoSans(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1E293B),
                  height: 1.35,
                ),
              ),
              SizedBox(height: 14.h),

              // 2. Action Buttons: [Connect Stripe] and [SKIP] (Screenshot 1)
              Wrap(
                spacing: 12.w,
                runSpacing: 8.h,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StripeConnectButton(
                    isConnected: _isConnected,
                    isLoading: _isLoading,
                    padding:
                        EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
                    onConnect: _handleConnectStripe,
                  ),
                  if (!_isConnected)
                    StripeSkipButton(
                      isSkipped: _isSkipped,
                      useBlueStyle: true,
                      padding:
                          EdgeInsets.symmetric(horizontal: 18.w, vertical: 6.h),
                      onSkip: _handleSkip,
                    ),
                ],
              ),
              SizedBox(height: 16.h),

              // 3. Manual For Stripe Onboarding Card (Exact Profile layout & PDF SVG icon)
              _buildManualSection(),
            ],
          ),
        ),

        // Section Title Cutout: "SET UP STRIPE ONBOARDING"
        Positioned(
          left: 16.w,
          top: 0,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
            decoration: BoxDecoration(
              color: const Color(0xFFDFEAF1),
              borderRadius: BorderRadius.circular(6.r),
              border: Border.all(
                  color: Colors.white.withValues(alpha: 0.8), width: 0.8),
            ),
            child: Text(
              'SET UP STRIPE ONBOARDING',
              style: GoogleFonts.nunitoSans(
                fontSize: 11.sp,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF1B263B),
                letterSpacing: 0.4,
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// 3. "Manual For Stripe Onboarding" Card
  /// Contains title inside the card, exact red PDF SVG icon, metadata & action buttons
  Widget _buildManualSection() {
    final manualAsync = ref.watch(stripeOnboardingManualProvider);
    final isDownloading = ref.watch(stripeManualIsDownloadingProvider);
    final downloadProgress = ref.watch(stripeManualDownloadProgressProvider);
    final pdfItem = manualAsync.value?.pdf;

    final fileName = pdfItem != null && pdfItem.name.isNotEmpty
        ? pdfItem.name
        : 'Manual_Stripe_Onboarding.pdf';
    final uploadDate = pdfItem != null && pdfItem.uploadedAt.isNotEmpty
        ? pdfItem.formattedUploadedDate(ref)
        : '';
    final fileSize = pdfItem != null && pdfItem.size > 0
        ? pdfItem.formattedSize
        : '0 KB';

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header inside card
          Text(
            'Manual For Stripe Onboarding',
            style: GoogleFonts.nunitoSans(
              fontSize: 11.5.sp,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF333333),
            ),
          ),
          SizedBox(height: 8.h),

          // File Info Row (PDF icon + metadata)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Exact Red PDF SVG Icon used in Profile screen
              SvgPicture.asset(
                'assets/icons/pdf_icon.svg',
                width: 38.r,
                height: 38.r,
              ),
              SizedBox(width: 10.w),

              // File Metadata
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      fileName,
                      style: GoogleFonts.nunitoSans(
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF333333),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      'uploaded on: $uploadDate',
                      style: GoogleFonts.nunitoSans(
                        fontSize: 9.5.sp,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF333333),
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      'size: $fileSize',
                      style: GoogleFonts.nunitoSans(
                        fontSize: 9.sp,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF333333),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),

          // Action Buttons: [Preview] and [Download] spanning full width below
          Row(
            children: [
              // Preview Button
              Expanded(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () =>
                        StripeManualDownloadService.previewManual(context),
                    borderRadius: BorderRadius.circular(5.r),
                    child: _buildOutlinedActionBtn(
                      icon: Icons.visibility_outlined,
                      label: 'Preview',
                    ),
                  ),
                ),
              ),
              SizedBox(width: 10.w),

              // Download Button / Progress Bar
              Expanded(
                child: isDownloading
                    ? AppDownloadProgressBar(
                        progress: downloadProgress,
                        height: 26.h,
                        borderRadius: 5.r,
                        borderColor: const Color(0xFF666666),
                        gradient: AppTheme.darkNavyGradient,
                      )
                    : Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () =>
                              StripeManualDownloadService.downloadManual(
                            context,
                            ref: ref,
                          ),
                          borderRadius: BorderRadius.circular(5.r),
                          child: _buildOutlinedActionBtn(
                            icon: Icons.file_download_outlined,
                            label: 'Download',
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Outlined Action Button matching Profile, VersionCard and Screenshot
  Widget _buildOutlinedActionBtn({
    required IconData icon,
    required String label,
  }) {
    return Container(
      height: 26.h,
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(5.r),
        border: Border.all(
          color: const Color(0xFF666666),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 14.r,
            color: Colors.black87,
          ),
          SizedBox(width: 5.w),
          Text(
            label,
            style: GoogleFonts.nunitoSans(
              fontSize: 10.sp,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF000000),
            ),
          ),
        ],
      ),
    );
  }

  /// Bottom Navigation Buttons: [Cancel], [Back], [Next] (Compact 35.h height)
  Widget _buildBottomActionButtons() {
    return Row(
      children: [
        // Back Button
        Expanded(
          child: _buildPillActionButton(
            label: 'Back',
            isDark: false,
            onTap: widget.onBack ?? () => Navigator.of(context).maybePop(false),
          ),
        ),
        SizedBox(width: 10.w),

        // Next Button
        Expanded(
          child: _buildPillActionButton(
            label: 'Next',
            isDark: true,
            onTap: _proceedToNext,
          ),
        ),
      ],
    );
  }

  Widget _buildPillActionButton({
    required String label,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return Container(
      height: 35.h,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1B263B) : null,
        gradient: isDark
            ? const LinearGradient(
                colors: [Color(0xFF1B263B), Color(0xFF263238)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              )
            : AppTheme.selectionGradient,
        borderRadius: BorderRadius.circular(30.r),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.08),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(30.r),
          onTap: onTap,
          child: Center(
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 13.sp,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : const Color(0xFF1B263B),
                letterSpacing: 0.2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
