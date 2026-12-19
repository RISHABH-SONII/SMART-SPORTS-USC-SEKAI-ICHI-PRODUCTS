import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/auth/models/sign_in_response.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/shared/widgets/role_sidebar_theme.dart';

String _formatPlanName(String name) {
  final cleaned = name.replaceAll('_', ' ').replaceAll('-', ' ');
  final words = cleaned.split(RegExp(r'\s+'));
  final formatted = words
      .map((word) {
        if (word.isEmpty) return '';
        return word.replaceFirstMapped(
          RegExp(r'([a-zA-Z])(.*)'),
          (m) => m.group(1)!.toUpperCase() + m.group(2)!.toLowerCase(),
        );
      })
      .join(' ');
  final withCapitalizedRoles = formatted.replaceAll(
    RegExp(r'\ball\s+roles\b', caseSensitive: false),
    'All Roles',
  );
  return withCapitalizedRoles.replaceAll(
    RegExp(r'(?<!\()\bAll Roles\b(?!\))'),
    '(All Roles)',
  );
}

// Helper model to standardize display of our gated membership plans
class DisplayPlanInfo {
  final String name;
  final String slug;
  final String amount;
  final String
  status; // 'approved', 'pending', 'requested', 'rejected', 'cancelled', 'unapproved'
  final String serviceType; // 'free', 'paid'
  final bool isTrial;
  final String? description;

  DisplayPlanInfo({
    required String name,
    required this.slug,
    required this.amount,
    required this.status,
    required this.serviceType,
    required this.isTrial,
    this.description,
  }) : name = _formatPlanName(name);
}

// Global helper to filter and categorize membership plans
List<DisplayPlanInfo> getDisplayPlans(SignInResponse signInResponse) {
  final List<DisplayPlanInfo> list = [];

  bool isSlugMatch(String? slugA, String? slugB) {
    if (slugA == null || slugB == null) return false;
    final cleanA = slugA.trim().toLowerCase();
    final cleanB = slugB.trim().toLowerCase();
    if (cleanA == cleanB) return true;

    String cleanPrefixes(String s) {
      for (final r in [
        'member_',
        'club_',
        'coach_',
        'freelancer_',
        'corporate_',
        'merchandiser_',
        'merchandizer_',
      ]) {
        if (s.startsWith(r)) {
          s = s.substring(r.length);
        }
      }
      return s;
    }

    return cleanPrefixes(cleanA) == cleanPrefixes(cleanB);
  }

  final allSubs =
      signInResponse.activeMembershipPlan?.subscribedMembershipPlans ??
      signInResponse.activeMembershipPlan?.subscriptionDetails ??
      [];

  final detailsList = signInResponse.membershipPlanDetailsAsPerUserRole ?? [];
  final role = signInResponse.user.userRole?.trim().toLowerCase() ?? '';
  final trialServices =
      SignInResponse.freeTrialServicesByRole[role] ?? const {};

  for (final plan in detailsList) {
    final name = plan.name ?? plan.nameSlug ?? 'Unknown Plan';
    final slug = plan.nameSlug ?? '';
    final amount = plan.amount ?? '0.00';
    final serviceType = plan.serviceType?.toLowerCase() ?? 'paid';
    final desc = plan.description1 ?? plan.description2;

    final matchingSub = allSubs.firstWhere(
      (sub) =>
          isSlugMatch(sub.membershipNameSlug, slug) ||
          isSlugMatch(sub.membershipPlanSlug, slug),
      orElse: () => SignInSubscriptionDetail(id: -1),
    );

    final isTrialService = trialServices.any((s) => isSlugMatch(s, slug));
    final isTrialEligible = (serviceType == 'free' || isTrialService);
    final isActiveTrial = signInResponse.isFreeTrialActive && isTrialEligible;
    final isApprovedSub =
        matchingSub.id != -1 &&
        matchingSub.itemSubscriptionStatus?.trim().toLowerCase() == 'approved';

    final showInTrialCard =
        isActiveTrial || (isTrialEligible && !isApprovedSub);

    if (showInTrialCard) {
      list.add(
        DisplayPlanInfo(
          name: name,
          slug: slug,
          amount: amount,
          status: signInResponse.isFreeTrialActive ? 'approved' : 'expired',
          serviceType: serviceType,
          isTrial: true,
          description: desc,
        ),
      );
    } else {
      if (matchingSub.id != -1) {
        final subStatus =
            matchingSub.itemSubscriptionStatus?.trim().toLowerCase() ??
            'unapproved';
        list.add(
          DisplayPlanInfo(
            name: name,
            slug: slug,
            amount: amount,
            status: subStatus == 'approved' ? 'approved' : subStatus,
            serviceType: serviceType,
            isTrial: false,
            description: desc,
          ),
        );
      } else {
        list.add(
          DisplayPlanInfo(
            name: name,
            slug: slug,
            amount: amount,
            status: 'unapproved',
            serviceType: serviceType,
            isTrial: false,
            description: desc,
          ),
        );
      }
    }
  }

  // Include any other subscription details not explicitly listed in membershipPlanDetailsAsPerUserRole list
  for (final sub in allSubs) {
    final subSlug = sub.membershipPlanSlug ?? sub.membershipNameSlug;
    final existsInList = detailsList.any(
      (plan) => isSlugMatch(plan.nameSlug, subSlug),
    );
    if (!existsInList) {
      final name =
          sub.membershipPlanName ??
          sub.membershipPlanSlug ??
          sub.membershipNameSlug ??
          'Subscribed Plan';
      final serviceType =
          sub.membershipPlanServiceType?.toLowerCase() ?? 'paid';
      final status =
          sub.itemSubscriptionStatus?.trim().toLowerCase() ?? 'unapproved';
      final isTrialService = trialServices.any((s) => isSlugMatch(s, subSlug));
      final isTrialEligible = (serviceType == 'free' || isTrialService);
      final isActiveTrial = signInResponse.isFreeTrialActive && isTrialEligible;
      final isApprovedSub = status == 'approved';

      final showInTrialCard =
          isActiveTrial || (isTrialEligible && !isApprovedSub);

      if (showInTrialCard) {
        list.add(
          DisplayPlanInfo(
            name: name,
            slug: subSlug ?? '',
            amount: sub.netTotalAmount ?? sub.subscriptionAmount ?? '0.00',
            status: signInResponse.isFreeTrialActive ? 'approved' : 'expired',
            serviceType: serviceType,
            isTrial: true,
            description:
                sub.membershipPlanDetails?.description1 ??
                sub.membershipPlanDetails?.description2,
          ),
        );
      } else {
        list.add(
          DisplayPlanInfo(
            name: name,
            slug: subSlug ?? '',
            amount: sub.netTotalAmount ?? sub.subscriptionAmount ?? '0.00',
            status: status == 'approved' ? 'approved' : status,
            serviceType: serviceType,
            isTrial: false,
            description:
                sub.membershipPlanDetails?.description1 ??
                sub.membershipPlanDetails?.description2,
          ),
        );
      }
    }
  }

  return list;
}

class ActiveMembershipPlansWidget extends StatelessWidget {
  final SignInResponse signInResponse;
  final UserRole? role;

  const ActiveMembershipPlansWidget({
    super.key,
    required this.signInResponse,
    this.role,
  });

  @override
  Widget build(BuildContext context) {
    return ApprovedPlansWidget(signInResponse: signInResponse, role: role);
  }
}

class FreeTrialPlansWidget extends StatelessWidget {
  final SignInResponse signInResponse;
  final UserRole? role;

  const FreeTrialPlansWidget({
    super.key,
    required this.signInResponse,
    this.role,
  });

  @override
  Widget build(BuildContext context) {
    final list = getDisplayPlans(signInResponse);
    final freeTrialPlans = list.where((p) => p.isTrial).toList();

    if (freeTrialPlans.isEmpty) {
      return const SizedBox.shrink();
    }

    final expiry = signInResponse.freeTrialExpiryDate;
    final String expiryText = expiry != null
        ? "${expiry.year}-${expiry.month.toString().padLeft(2, '0')}-${expiry.day.toString().padLeft(2, '0')}"
        : (signInResponse.freeTrial?.endDate ?? '');

    final int remainingDays =
        signInResponse.freeTrial?.remainingDays ??
        (expiry != null ? expiry.difference(DateTime.now()).inDays : 0);
    final displayRemainingDays = remainingDays < 0 ? 0 : remainingDays;
    final isActive = signInResponse.isFreeTrialActive;

    final badgeText = isActive
        ? 'Active ($displayRemainingDays Days Left)'
        : 'Expired';
    final badgeColor = isActive ? Colors.white24 : const Color(0xFFEF4444);

    final gradient = const LinearGradient(
      colors: [Color(0xFF0284C7), Color(0xFF0EA5E9)],
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
    );

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with elegant blue gradient
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
            decoration: BoxDecoration(
              gradient: gradient,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(15.r),
                topRight: Radius.circular(15.r),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(
                        Icons.card_giftcard_rounded,
                        color: Colors.white,
                        size: 20.r,
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: Text(
                          'Free Trial Plans',
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8.w),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Text(
                    badgeText,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 10.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (expiryText.isNotEmpty) ...[
                  Text(
                    isActive
                        ? 'Trial Period Expiry Date: $expiryText'
                        : 'Trial Period Expired on: $expiryText',
                    style: GoogleFonts.poppins(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                  SizedBox(height: 8.h),
                ],
                if (freeTrialPlans.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 12.h,
                    ),
                    decoration: BoxDecoration(
                      color: isActive
                          ? const Color(0xFFF0F9FF)
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(10.r),
                      border: Border.all(
                        color: isActive
                            ? const Color(0xFFE0F2FE)
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: Text(
                      isActive
                          ? 'All standard membership plans and features are accessible under your active Free Trial.'
                          : 'Your Free Trial has expired. Please subscribe to a paid plan to activate these features.',
                      style: GoogleFonts.poppins(
                        fontSize: 12.sp,
                        color: isActive
                            ? const Color(0xFF0369A1)
                            : const Color(0xFF64748B),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: freeTrialPlans.length,
                    itemBuilder: (context, index) {
                      final plan = freeTrialPlans[index];
                      return Container(
                        margin: EdgeInsets.only(
                          bottom: index == freeTrialPlans.length - 1 ? 0 : 8.h,
                        ),
                        padding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 10.h,
                        ),
                        decoration: BoxDecoration(
                          color: isActive
                              ? const Color(0xFFF0F9FF)
                              : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10.r),
                          border: Border.all(
                            color: isActive
                                ? const Color(0xFFE0F2FE)
                                : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    plan.name,
                                    style: GoogleFonts.poppins(
                                      fontSize: 13.sp,
                                      fontWeight: FontWeight.w600,
                                      color: isActive
                                          ? const Color(0xFF0369A1)
                                          : const Color(0xFF475569),
                                    ),
                                  ),
                                  if (plan.description != null &&
                                      plan.description!.isNotEmpty) ...[
                                    SizedBox(height: 4.h),
                                    Text(
                                      plan.description!,
                                      style: GoogleFonts.poppins(
                                        fontSize: 11.sp,
                                        color: isActive
                                            ? const Color(0xFF0284C7)
                                            : const Color(0xFF64748B),
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            SizedBox(width: 8.w),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 10.w,
                                vertical: 4.h,
                              ),
                              decoration: BoxDecoration(
                                color: isActive
                                    ? const Color(0xFFE0F2FE)
                                    : const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(20.r),
                              ),
                              child: Text(
                                isActive ? 'Free Trial' : 'Expired',
                                style: GoogleFonts.poppins(
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.bold,
                                  color: isActive
                                      ? const Color(0xFF0369A1)
                                      : const Color(0xFF64748B),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ApprovedPlansWidget extends StatelessWidget {
  final SignInResponse signInResponse;
  final UserRole? role;

  const ApprovedPlansWidget({
    super.key,
    required this.signInResponse,
    this.role,
  });

  @override
  Widget build(BuildContext context) {
    final list = getDisplayPlans(signInResponse);
    final approvedPlans = list
        .where((p) => p.status == 'approved' && !p.isTrial)
        .toList();

    if (approvedPlans.isEmpty) {
      return const SizedBox.shrink();
    }

    final gradient = role != null
        ? RoleSidebarThemes.of(role!).background
        : const LinearGradient(
            colors: [Color(0xFF15803D), Color(0xFF22C55E)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          );

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with green/approved gradient
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
            decoration: BoxDecoration(
              gradient: gradient,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(15.r),
                topRight: Radius.circular(15.r),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  color: Colors.white,
                  size: 20.r,
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    'Approved Membership Plans',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),

          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
            itemCount: approvedPlans.length,
            itemBuilder: (context, index) {
              final plan = approvedPlans[index];

              return Container(
                margin: EdgeInsets.only(
                  bottom: index == approvedPlans.length - 1 ? 0 : 8.h,
                ),
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10.r),
                  border: Border.all(color: const Color(0xFFF1F5F9)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            plan.name,
                            style: GoogleFonts.poppins(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF1E293B),
                            ),
                          ),
                          if (plan.description != null &&
                              plan.description!.isNotEmpty) ...[
                            SizedBox(height: 4.h),
                            Text(
                              plan.description!,
                              style: GoogleFonts.poppins(
                                fontSize: 11.sp,
                                color: const Color(0xFF64748B),
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                          SizedBox(height: 6.h),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 8.w,
                              vertical: 2.h,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDCFCE7),
                              borderRadius: BorderRadius.circular(6.r),
                            ),
                            child: Text(
                              'Approved',
                              style: GoogleFonts.poppins(
                                fontSize: 10.sp,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF15803D),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Text(
                      plan.amount.toLowerCase() == 'free'
                          ? 'Free'
                          : '\$${plan.amount}',
                      style: GoogleFonts.poppins(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class UnapprovedPlansWidget extends StatelessWidget {
  final SignInResponse signInResponse;
  final UserRole? role;

  const UnapprovedPlansWidget({
    super.key,
    required this.signInResponse,
    this.role,
  });

  @override
  Widget build(BuildContext context) {
    final list = getDisplayPlans(signInResponse);
    final unapprovedPlans = list
        .where((p) => p.status != 'approved' && !p.isTrial)
        .toList();

    if (unapprovedPlans.isEmpty) {
      return const SizedBox.shrink();
    }

    final gradient = const LinearGradient(
      colors: [Color(0xFFE11D48), Color(0xFFF43F5E)],
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
    );

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with red/warning gradient
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
            decoration: BoxDecoration(
              gradient: gradient,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(15.r),
                topRight: Radius.circular(15.r),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.white,
                  size: 20.r,
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    'Unapproved Membership Plans',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),

          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
            itemCount: unapprovedPlans.length,
            itemBuilder: (context, index) {
              final plan = unapprovedPlans[index];
              final status = plan.status;

              // Determine tag colors based on status
              final Color tagBgColor;
              final Color tagTextColor;
              final String displayStatus;
              if (status == 'pending' || status == 'requested') {
                tagBgColor = const Color(0xFFFEF3C7);
                tagTextColor = const Color(0xFFD97706);
                displayStatus = status == 'pending'
                    ? 'Pending Approval'
                    : 'Requested';
              } else if (status == 'rejected' || status == 'cancelled') {
                tagBgColor = const Color(0xFFFEE2E2);
                tagTextColor = const Color(0xFFDC2626);
                displayStatus = status == 'rejected' ? 'Rejected' : 'Cancelled';
              } else {
                tagBgColor = const Color(0xFFF1F5F9);
                tagTextColor = const Color(0xFF64748B);
                displayStatus = 'Unapproved';
              }

              return Container(
                margin: EdgeInsets.only(
                  bottom: index == unapprovedPlans.length - 1 ? 0 : 8.h,
                ),
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10.r),
                  border: Border.all(color: const Color(0xFFF1F5F9)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            plan.name,
                            style: GoogleFonts.poppins(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF1E293B),
                            ),
                          ),
                          if (plan.description != null &&
                              plan.description!.isNotEmpty) ...[
                            SizedBox(height: 4.h),
                            Text(
                              plan.description!,
                              style: GoogleFonts.poppins(
                                fontSize: 11.sp,
                                color: const Color(0xFF64748B),
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                          SizedBox(height: 6.h),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 8.w,
                              vertical: 2.h,
                            ),
                            decoration: BoxDecoration(
                              color: tagBgColor,
                              borderRadius: BorderRadius.circular(6.r),
                            ),
                            child: Text(
                              displayStatus,
                              style: GoogleFonts.poppins(
                                fontSize: 10.sp,
                                fontWeight: FontWeight.bold,
                                color: tagTextColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Text(
                      plan.amount.toLowerCase() == 'free'
                          ? 'Free'
                          : '\$${plan.amount}',
                      style: GoogleFonts.poppins(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
