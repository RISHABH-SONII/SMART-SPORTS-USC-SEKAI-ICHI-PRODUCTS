import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'stripe_connect_button.dart';
import 'stripe_onboarding_manual_pdf_row.dart';

enum StripeBranchPaymentMethod { sameAccountForAll, separateAccountForEach }

class ClubBranchStripeItem {
  final int id;
  final String branchName;
  final bool isConnected;
  final bool isSkipped;
  final bool isLoading;
  final String? country;

  const ClubBranchStripeItem({
    required this.id,
    required this.branchName,
    this.isConnected = false,
    this.isSkipped = false,
    this.isLoading = false,
    this.country,
  });

  ClubBranchStripeItem copyWith({
    int? id,
    String? branchName,
    bool? isConnected,
    bool? isSkipped,
    bool? isLoading,
    String? country,
  }) {
    return ClubBranchStripeItem(
      id: id ?? this.id,
      branchName: branchName ?? this.branchName,
      isConnected: isConnected ?? this.isConnected,
      isSkipped: isSkipped ?? this.isSkipped,
      isLoading: isLoading ?? this.isLoading,
      country: country ?? this.country,
    );
  }
}

/// Club-specific Stripe Onboarding Card (Screenshot 3).
/// Styled strictly according to Figma design inspection.
class ClubStripeOnboardingCard extends StatefulWidget {
  final List<ClubBranchStripeItem> branches;
  final StripeBranchPaymentMethod selectedMethod;
  final ValueChanged<StripeBranchPaymentMethod>? onMethodChanged;
  final void Function(ClubBranchStripeItem branch)? onConnectBranch;
  final VoidCallback? onPreviewManual;
  final VoidCallback? onDownloadManual;
  final String? manualFileName;
  final String? manualUploadDate;
  final String? manualFileSize;
  final bool isLoadingManual;
  final bool isDownloading;
  final double downloadProgress;

  const ClubStripeOnboardingCard({
    super.key,
    required this.branches,
    this.selectedMethod = StripeBranchPaymentMethod.separateAccountForEach,
    this.onMethodChanged,
    this.onConnectBranch,
    this.onPreviewManual,
    this.onDownloadManual,
    this.manualFileName,
    this.manualUploadDate,
    this.manualFileSize,
    this.isLoadingManual = false,
    this.isDownloading = false,
    this.downloadProgress = 0.0,
  });

  @override
  State<ClubStripeOnboardingCard> createState() =>
      _ClubStripeOnboardingCardState();
}

class _ClubStripeOnboardingCardState extends State<ClubStripeOnboardingCard> {
  late StripeBranchPaymentMethod _method;

  @override
  void initState() {
    super.initState();
    _method = widget.selectedMethod;
  }

  @override
  void didUpdateWidget(covariant ClubStripeOnboardingCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedMethod != oldWidget.selectedMethod) {
      _method = widget.selectedMethod;
    }
  }

  void _handleMethodChanged(StripeBranchPaymentMethod newMethod) {
    setState(() => _method = newMethod);
    widget.onMethodChanged?.call(newMethod);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: Colors.white, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Header Title (Figma: Poppins, 600 SemiBold, 11.5sp, #000000, 100% line-height)
          Text(
            'SET UP STRIPE ONBOARDING',
            style: GoogleFonts.poppins(
              fontSize: 11.5.sp,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF000000),
              height: 1.0,
              letterSpacing: 0,
            ),
          ),
          SizedBox(height: 10.h),

          // 2. Subtitle: Manual for Stripe Onboarding (Figma: Nunito Sans, 700 Bold, 11sp, #333333, 100% line-height)
          Text(
            'Manual for Stripe Onboarding',
            style: GoogleFonts.nunitoSans(
              fontSize: 11.sp,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF333333),
              height: 1.0,
              letterSpacing: 0,
            ),
          ),
          SizedBox(height: 10.h),

          // 3. PDF Attachment with Preview and Download (Figma Images 4, 5, 6, 7)
          StripeOnboardingManualPdfRow(
            fileName: widget.manualFileName ?? 'Stripe-Onboarding-Vendor.pdf',
            uploadDate: widget.manualUploadDate ?? '',
            fileSize: widget.manualFileSize ?? '0 KB',
            isLoading: widget.isLoadingManual,
            isDownloading: widget.isDownloading,
            downloadProgress: widget.downloadProgress,
            onPreview: widget.onPreviewManual,
            onDownload: widget.onDownloadManual,
          ),
          SizedBox(height: 16.h),

          // 4. Define Payment Credit Method Section
          Text(
            'Define Payment Credit Method',
            style: GoogleFonts.nunitoSans(
              fontSize: 11.5.sp,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF333333),
              height: 1.0,
              letterSpacing: 0,
            ),
          ),
          SizedBox(height: 7.h),

          // 5. Two Radio Option Cards
          _buildMethodSelectionRow(),
          SizedBox(height: 13.h),

          if (_method == StripeBranchPaymentMethod.sameAccountForAll)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 8.h),
              child: Center(
                child: StripeConnectButton(
                  isConnected: widget.branches.any((b) => b.isConnected),
                  isLoading: widget.branches.any((b) => b.isLoading),
                  padding:
                      EdgeInsets.symmetric(horizontal: 24.w, vertical: 7.h),
                  onConnect: () {
                    final branch = widget.branches.isNotEmpty
                        ? widget.branches.first
                        : const ClubBranchStripeItem(
                            id: 1,
                            branchName: 'All Branches',
                          );
                    widget.onConnectBranch?.call(branch);
                  },
                ),
              ),
            )
          else ...[
            // 6. Branch Name & Stripe Connection Table Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Branch Name',
                  style: GoogleFonts.nunitoSans(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF333333),
                  ),
                ),
                Text(
                  'Stripe Connection',
                  style: GoogleFonts.nunitoSans(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF333333),
                  ),
                ),
              ],
            ),
            SizedBox(height: 8.h),

            // 7. Branch List
            if (widget.branches.isEmpty)
              _buildEmptyBranchesPlaceholder()
            else
              ...widget.branches.map(_buildBranchRow),
          ],
        ],
      ),
    );
  }

  Widget _buildMethodSelectionRow() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 580;

        final card1 = _buildRadioCard(
          method: StripeBranchPaymentMethod.sameAccountForAll,
          title: 'Use The Same Stripe Account For All Branch',
          subtitle: 'One stripe connection will be used across every branch',
        );

        final card2 = _buildRadioCard(
          method: StripeBranchPaymentMethod.separateAccountForEach,
          title: 'Connect A Separate Stripe Account For Each Branch',
          subtitle: 'Each branch will have its own stripe account',
        );

        if (isWide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: card1),
              SizedBox(width: 12.w),
              Expanded(child: card2),
            ],
          );
        }

        return Column(
          children: [
            card1,
            SizedBox(height: 10.h),
            card2,
          ],
        );
      },
    );
  }

  Widget _buildRadioCard({
    required StripeBranchPaymentMethod method,
    required String title,
    required String subtitle,
  }) {
    final isSelected = _method == method;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _handleMethodChanged(method),
        borderRadius: BorderRadius.circular(8.r),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 8.h),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8.r),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF1E293B)
                  : const Color(0xFFCBD5E1),
              width: isSelected ? 1.4 : 1.0,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Custom Radio Circle matching Screenshot 3
              Container(
                margin: EdgeInsets.only(top: 2.h),
                width: 18.r,
                height: 18.r,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF1E293B)
                        : const Color(0xFF64748B),
                    width: 1.6,
                  ),
                ),
                child: isSelected
                    ? Center(
                        child: Container(
                          width: 8.r,
                          height: 8.r,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      )
                    : null,
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.nunitoSans(
                        fontSize: 10.5.sp,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF333333),
                        height: 1.25,
                      ),
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      subtitle,
                      style: GoogleFonts.nunitoSans(
                        fontSize: 9.5.sp,
                        color: const Color(0xFF64748B),
                        fontWeight: FontWeight.w400,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBranchRow(ClubBranchStripeItem branch) {
    final bool isItemConnected =
        _method == StripeBranchPaymentMethod.sameAccountForAll
        ? widget.branches.any((b) => b.isConnected)
        : branch.isConnected;

    return Container(
      margin: EdgeInsets.only(bottom: 8.h),
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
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
          Expanded(
            child: Text(
              branch.branchName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.nunitoSans(
                fontSize: 11.sp,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF333333),
              ),
            ),
          ),
          SizedBox(width: 8.w),
          StripeConnectButton(
            isConnected: isItemConnected,
            isLoading: branch.isLoading,
            onConnect: () => widget.onConnectBranch?.call(branch),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyBranchesPlaceholder() {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 24.h),
      alignment: Alignment.center,
      child: Text(
        'No branches found. Add branches to connect Stripe accounts.',
        style: GoogleFonts.nunitoSans(
          fontSize: 10.5.sp,
          color: const Color(0xFF64748B),
          fontStyle: FontStyle.italic,
        ),
      ),
    );
  }
}
