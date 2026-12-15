import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import '../../../../../core/services/storage_service.dart';
import '../../../../../core/services/stripe_connect_service.dart';
import '../../../../../shared/widgets/snack_bar_utils.dart';
import '../../../../providers/auth_provider.dart';
import '../../../../../profile/services/stripe_manual_download_service.dart';
import '../../../../../profile/widgets/profile_tabs/sub_widgets/club_stripe_onboarding_card.dart';
import '../../../../../profile/widgets/profile_tabs/sub_widgets/stripe_connect_button.dart';
import '../../../../../shared/providers/stripe_onboarding_manual_provider.dart';
import '../../../../../shared/widgets/app_download_progress_bar.dart';
import '../../widgets/stripe_skip_button.dart';

/// Club Sign Up Step Dialog: "My Income Payment Gateway"
/// Styled strictly according to the Sign Up screen design language & user screenshots:
/// - Outer container using [AppTheme.userCardGradient], 1.5px white border & soft shadow.
/// - Top header pill using [AppTheme.collapseArrowGradient].
/// - Inner section bordered with "SET UP STRIPE ONBOARDING" header cutout.
/// - "Manual For Stripe Onboarding" inside a clean white card with exact red PDF SVG icon
///   (`assets/icons/pdf_icon.svg`), document metadata, [Preview] and [Download] buttons.
/// - "Define Payment Credit Method" radio cards arranged in a **Column** (full-width stacked).
/// - "Branch Name" scrollable list showing default 3 branches with a clean scrollbar.
/// - Each branch has [Connect Stripe] and [Skip] side-by-side.
/// - Bottom buttons: [Cancel], [Back], [Next].
class ClubIncomePaymentGatewayDialog extends ConsumerStatefulWidget {
  final List<ClubBranchStripeItem>? initialBranches;
  final VoidCallback? onCancel;
  final VoidCallback? onBack;
  final VoidCallback? onNext;
  final int? clubId;
  final int? userId;

  const ClubIncomePaymentGatewayDialog({
    super.key,
    this.initialBranches,
    this.onCancel,
    this.onBack,
    this.onNext,
    this.clubId,
    this.userId,
  });

  /// Helper static method to display the dialog cleanly
  static Future<bool?> show(
    BuildContext context, {
    List<ClubBranchStripeItem>? initialBranches,
    VoidCallback? onCancel,
    VoidCallback? onBack,
    VoidCallback? onNext,
    int? clubId,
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
          body: ClubIncomePaymentGatewayDialog(
            initialBranches: initialBranches,
            onCancel: onCancel,
            onBack: onBack,
            onNext: onNext,
            clubId: clubId,
            userId: userId,
          ),
        ),
      ),
    );
  }

  @override
  ConsumerState<ClubIncomePaymentGatewayDialog> createState() =>
      _ClubIncomePaymentGatewayDialogState();
}

class _ClubIncomePaymentGatewayDialogState
    extends ConsumerState<ClubIncomePaymentGatewayDialog> {
  StripeBranchPaymentMethod _selectedMethod =
      StripeBranchPaymentMethod.separateAccountForEach;

  late List<ClubBranchStripeItem> _branches;
  final ScrollController _branchScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    // Default 3 branches shown (matches user requirement & screenshot)
    _branches = widget.initialBranches ??
        [
          const ClubBranchStripeItem(
            id: 1,
            branchName: 'Branch 1',
            isConnected: false,
            isSkipped: false,
          ),
          const ClubBranchStripeItem(
            id: 2,
            branchName: 'Branch 2',
            isConnected: false,
            isSkipped: false,
          ),
        ];
    _syncBranchOnboardingFromServer();
  }

  Future<void> _syncBranchOnboardingFromServer() async {
    final onboardedIds =
        await ref.read(stripeConnectServiceProvider).getOnboardedBranchIds();
    if (!mounted || onboardedIds.isEmpty) return;
    setState(() => _syncBranchesByIds(onboardedIds));
  }

  void _syncBranchesByIds(Set<int> connectedIds) {
    _branches = _branches.map((b) {
      final bool isConn = connectedIds.contains(b.id);
      return b.copyWith(
        isConnected: isConn,
        isSkipped: isConn ? false : b.isSkipped,
        isLoading: false,
      );
    }).toList();
  }

  @override
  void dispose() {
    _branchScrollController.dispose();
    super.dispose();
  }

  Future<void> _handleConnectBranch(ClubBranchStripeItem branch) async {
    final index = _branches.indexWhere((b) => b.id == branch.id);
    if (index == -1) return;

    setState(() {
      _branches[index] = _branches[index].copyWith(isLoading: true);
    });

    try {
      final authState = ref.read(authStateProvider);
      final user = ref.read(currentUserProvider);
      final email = (user?.email ?? '').trim().isNotEmpty
          ? user!.email.trim()
          : (await StorageService().getString('login_email') ??
              await StorageService().getString('user_email') ??
              '');

      final isSameAccount =
          _selectedMethod == StripeBranchPaymentMethod.sameAccountForAll;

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

      String? anyBranchCountry;
      if (isSameAccount) {
        anyBranchCountry = _branches
            .where((b) => !b.isSkipped)
            .map((b) => (b.country ?? '').trim())
            .firstWhere((c) => c.isNotEmpty, orElse: () => '');
      }

      final storage = StorageService();
      final clubRegCountry =
          (await storage.getString('club_registration_country') ?? '').trim();
      final signupCountry =
          (await storage.getString('signup_country') ?? '').trim();
      final clubProfileCountry =
          (authState.signInResponse?.detailsData?.club?.address?.country ?? '')
              .trim();

      final country = (branch.country ?? '').trim().isNotEmpty
          ? branch.country!.trim()
          : (anyBranchCountry ?? '').isNotEmpty
              ? anyBranchCountry!
              : (signInBranchCountry ?? '').isNotEmpty
                  ? signInBranchCountry!
                  : clubRegCountry.isNotEmpty
                      ? clubRegCountry
                      : clubProfileCountry.isNotEmpty
                          ? clubProfileCountry
                          : (user?.country ?? '').trim().isNotEmpty
                              ? user!.country!.trim()
                              : signupCountry;

      if (!mounted) return;

      // Exclude skipped branches so their IDs are never sent to the API
      final nonSkippedBranches =
          _branches.where((b) => !b.isSkipped).toList();
      final allBranchIds = nonSkippedBranches
          .map((b) => b.id)
          .where((id) => id > 0)
          .toSet()
          .toList();

      if (isSameAccount && allBranchIds.isEmpty) {
        setState(() {
          _branches[index] = _branches[index].copyWith(isLoading: false);
        });
        _proceedToNext();
        return;
      }

      final int effectiveBranchId = isSameAccount
          ? allBranchIds.first
          : branch.id;
      final List<int> effectiveBranchIds =
          isSameAccount ? allBranchIds : [branch.id];

      final service = ref.read(stripeConnectServiceProvider);
      final result = await service.startOnboarding(
        context: context,
        ref: ref,
        email: email,
        country: country,
        currency: user?.currency,
        branchId: effectiveBranchId,
        branchIds: effectiveBranchIds,
        useSameStripeAccountForAllBranches: isSameAccount,
        isClub: true,
      );

      if (!mounted) return;

      if (result.isSuccess) {
        final connectedIds = result.connectedBranchIds;
        setState(() {
          if (connectedIds != null && connectedIds.isNotEmpty) {
            _syncBranchesByIds(connectedIds);
          } else if (isSameAccount) {
            _branches = _branches
                .map((b) => b.isSkipped
                    ? b.copyWith(isLoading: false)
                    : b.copyWith(
                        isConnected: true,
                        isSkipped: false,
                        isLoading: false,
                      ))
                .toList();
          } else {
            _branches[index] = _branches[index].copyWith(
              isConnected: true,
              isSkipped: false,
              isLoading: false,
            );
          }
        });
        SnackBarUtils.showSuccess(
          context,
          message: isSameAccount
              ? 'Branches connected to Stripe successfully!'
              : 'Stripe connected for ${branch.branchName}!',
        );
      } else {
        final connectedIds = result.connectedBranchIds;
        setState(() {
          if (connectedIds != null && connectedIds.isNotEmpty) {
            _syncBranchesByIds(connectedIds);
          } else {
            _branches[index] = _branches[index].copyWith(isLoading: false);
          }
        });
        SnackBarUtils.showError(
          context,
          message: result.message ?? 'Failed to connect Stripe.',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _branches[index] = _branches[index].copyWith(isLoading: false);
        });
        SnackBarUtils.showError(context, message: 'Connection error: $e');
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

  void _handleSkipAllBranches() {
    setState(() {
      _branches = _branches.map((b) => b.copyWith(isSkipped: true)).toList();
    });
    _proceedToNext();
  }

  void _handleSkipBranch(ClubBranchStripeItem branch) {
    setState(() {
      final index = _branches.indexWhere((b) => b.id == branch.id);
      if (index != -1) {
        _branches[index] = _branches[index].copyWith(isSkipped: true);
      }
    });

    final allHandled = _branches.isNotEmpty &&
        _branches.every((b) => b.isConnected || b.isSkipped);
    if (allHandled) {
      _proceedToNext();
    }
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
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Border Container
        Container(
          margin: EdgeInsets.only(top: 10.h),
          padding: EdgeInsets.fromLTRB(12.w, 16.h, 12.w, 12.h),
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
              // 1. Manual For Stripe Onboarding Card (Profile layout & exact PDF SVG icon)
              _buildManualSection(),
              SizedBox(height: 14.h),

              // 2. Define Payment Credit Method Radio Selector (in Column)
              _buildPaymentMethodSection(),
              SizedBox(height: 14.h),

              // 3. Branch List Table or Single Button Row for All Branches
              if (_selectedMethod ==
                  StripeBranchPaymentMethod.sameAccountForAll)
                _buildSameAccountButtons()
              else
                _buildBranchListTable(),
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
              border: Border.all(color: Colors.white.withValues(alpha: 0.8), width: 0.8),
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

  /// 1. "Manual For Stripe Onboarding" Card
  /// Matches exact layout from screenshot:
  /// - Top Header: "Manual For Stripe Onboarding"
  /// - Document Info Row: Red PDF SVG icon + Name + uploaded on + size
  /// - Bottom Action Row: [Preview] and [Download] buttons placed BELOW, spanning full width
  Widget _buildManualSection() {
    final manualAsync = ref.watch(stripeOnboardingManualProvider);
    final isDownloading = ref.watch(stripeManualIsDownloadingProvider);
    final downloadProgress = ref.watch(stripeManualDownloadProgressProvider);
    final pdfItem = manualAsync.value?.pdf;

    final fileName = pdfItem != null && pdfItem.name.isNotEmpty
        ? pdfItem.name
        : 'Terms_of_service.pdf';
    final uploadDate = pdfItem != null && pdfItem.uploadedAt.isNotEmpty
        ? pdfItem.formattedUploadedDate(ref)
        : 'May 20, 2026  10:30 AM';
    final fileSize = pdfItem != null && pdfItem.size > 0
        ? pdfItem.formattedSize
        : '245 KB';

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
              // Exact Red PDF SVG Icon used across the app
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

  /// 2. "Define Payment Credit Method" - 2 Radio Options arranged in a COLUMN
  Widget _buildPaymentMethodSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Define Payment Credit Method',
          style: GoogleFonts.nunitoSans(
            fontSize: 11.5.sp,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF333333),
          ),
        ),
        SizedBox(height: 8.h),
        // Arranged in a Column as explicitly requested: "redio button hai card hai column me karo"
        Column(
          children: [
            // Option 1: Use The Same Stripe Account For All Branch
            _buildRadioCard(
              method: StripeBranchPaymentMethod.sameAccountForAll,
              title: 'Use The Same Stripe Account For All Branch',
              subtitle:
                  'One stripe connection will be used across every branch',
            ),
            SizedBox(height: 8.h),

            // Option 2: Connect A Separate Stripe Account For Each Branch
            _buildRadioCard(
              method: StripeBranchPaymentMethod.separateAccountForEach,
              title: 'Connect A Separate Stripe Account For Each Branch',
              subtitle: 'Each branch will have its own stripe account',
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRadioCard({
    required StripeBranchPaymentMethod method,
    required String title,
    required String subtitle,
  }) {
    final bool isSelected = _selectedMethod == method;

    return InkWell(
      onTap: () => setState(() => _selectedMethod = method),
      borderRadius: BorderRadius.circular(8.r),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 9.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8.r),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF1E293B)
                : const Color(0xFFCBD5E1),
            width: isSelected ? 1.4 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Custom Radio Circle
            Container(
              width: 18.r,
              height: 18.r,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? Colors.black : const Color(0xFF94A3B8),
                  width: 1.6,
                ),
              ),
              child: isSelected
                  ? Center(
                      child: Container(
                        width: 9.r,
                        height: 9.r,
                        decoration: const BoxDecoration(
                          color: Colors.black,
                          shape: BoxShape.circle,
                        ),
                      ),
                    )
                  : null,
            ),
            SizedBox(width: 9.w),

            // Text Titles
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.nunitoSans(
                      fontSize: 10.5.sp,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1E293B),
                      height: 1.25,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    subtitle,
                    style: GoogleFonts.nunitoSans(
                      fontSize: 9.sp,
                      fontWeight: FontWeight.w400,
                      color: const Color(0xFF64748B),
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Buttons shown when "Use The Same Stripe Account For All Branch" is selected:
  /// Single row with [Connect Stripe] and [SKIP] side-by-side, hiding individual branch rows.
  Widget _buildSameAccountButtons() {
    final bool isItemConnected = _branches.any((b) => b.isConnected);
    final bool isLoading = _branches.any((b) => b.isLoading);
    final bool isAllSkipped =
        _branches.isNotEmpty && _branches.every((b) => b.isSkipped);

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 10.h),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 14.w,
        runSpacing: 8.h,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          StripeConnectButton(
            isConnected: isItemConnected,
            isLoading: isLoading,
            padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 6.5.h),
            fontSize: 11.sp,
            onConnect: () {
              final nonSkipped = _branches.where((b) => !b.isSkipped);
              final branch = nonSkipped.isNotEmpty
                  ? nonSkipped.first
                  : (_branches.isNotEmpty
                      ? _branches.first
                      : const ClubBranchStripeItem(
                          id: 1,
                          branchName: 'All Branches',
                        ));
              _handleConnectBranch(branch);
            },
          ),
          if (!isItemConnected)
            StripeSkipButton(
              isSkipped: isAllSkipped,
              useBlueStyle: true,
              padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 6.5.h),
              fontSize: 11.sp,
              onSkip: _handleSkipAllBranches,
            ),
        ],
      ),
    );
  }

  /// 3. Branch List Table: Scrollable with Default 3 Branches Visible
  Widget _buildBranchListTable() {
    final visibleBranches = _branches.where((b) => !b.isSkipped).toList();
    if (visibleBranches.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: EdgeInsets.fromLTRB(10.w, 10.h, 10.w, 8.h),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: Colors.white.withValues(alpha: 0.8), width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Table Header: "Branch Name" & "Stripe Connection"
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 4.h),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Branch Name',
                  style: GoogleFonts.nunitoSans(
                    fontSize: 11.5.sp,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF333333),
                  ),
                ),
                Text(
                  'Stripe Connection',
                  style: GoogleFonts.nunitoSans(
                    fontSize: 11.5.sp,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF333333),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 6.h),

          // Scrollable Branch List (hides skipped branches)
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: 100.h),
            child: RawScrollbar(
              controller: _branchScrollController,
              thumbVisibility: true,
              thickness: 4.r,
              radius: Radius.circular(4.r),
              thumbColor: Colors.black.withValues(alpha: 0.45),
              child: ListView.builder(
                controller: _branchScrollController,
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: visibleBranches.length,
                itemBuilder: (context, index) =>
                    _buildBranchRow(visibleBranches[index]),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Single Branch Row with [Connect Stripe] and [Skip] Buttons
  Widget _buildBranchRow(ClubBranchStripeItem branch) {
    final bool isItemConnected =
        _selectedMethod == StripeBranchPaymentMethod.sameAccountForAll
            ? _branches.any((b) => b.isConnected)
            : branch.isConnected;

    return Container(
      margin: EdgeInsets.only(bottom: 8.h),
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 7.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Branch Name
          Expanded(
            child: Text(
              branch.branchName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.nunitoSans(
                fontSize: 11.sp,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1E293B),
              ),
            ),
          ),
          SizedBox(width: 8.w),

          // Action Buttons: [Connect Stripe] and [Skip]
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Connect Stripe Button
              StripeConnectButton(
                isConnected: isItemConnected,
                isLoading: branch.isLoading,
                padding:
                    EdgeInsets.symmetric(horizontal: 14.w, vertical: 5.5.h),
                onConnect: () => _handleConnectBranch(branch),
              ),
              if (!isItemConnected && !branch.isSkipped) ...[
                SizedBox(width: 8.w),

                // Skip Button
                StripeSkipButton(
                  isSkipped: branch.isSkipped,
                  padding:
                      EdgeInsets.symmetric(horizontal: 14.w, vertical: 5.5.h),
                  onSkip: () => _handleSkipBranch(branch),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  /// Bottom Navigation Buttons: [Cancel], [Back], [Next]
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

