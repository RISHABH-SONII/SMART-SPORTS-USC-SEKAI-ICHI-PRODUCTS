import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shimmer/shimmer.dart';

import '../../shared/widgets/selected_club_card_shimmer.dart';

const Color _kShimmerBase = Color(0xFFE2E8F0);
const Color _kShimmerHighlight = Color(0xFFF8FAFF);

/// Shimmer loading skeleton matching the sections of [ViewBookingScreen].
class ViewBookingShimmer extends StatelessWidget {
  const ViewBookingShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildMainBookingCardShimmer(),
          _buildBookingScheduleShimmer(),
          _buildTitledCardShimmer(titleWidth: 70, showThreeColumns: true),
          _buildTitledCardShimmer(titleWidth: 80, showThreeColumns: false),
          _buildTeamsSectionShimmer(),
          _buildGuestSeatingShimmer(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _shimmerWrap({required Widget child}) {
    return Shimmer.fromColors(
      baseColor: _kShimmerBase,
      highlightColor: _kShimmerHighlight,
      child: child,
    );
  }

  Widget _buildCardShell({
    required Widget child,
    double radius = 16,
    bool useBorder = false,
    EdgeInsetsGeometry margin = const EdgeInsets.symmetric(
      horizontal: 16,
      vertical: 8,
    ),
  }) {
    return Padding(
      padding: margin,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(radius),
          border: useBorder
              ? Border.all(color: Colors.grey.shade300, width: 1.5)
              : null,
          boxShadow: useBorder
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: _shimmerWrap(child: child),
        ),
      ),
    );
  }

  Widget _buildMainBookingCardShimmer() {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 24.h, 16.w, 8.h),
      child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(16.r),
              bottomRight: Radius.circular(16.r),
            ),
            border: Border.all(color: Colors.grey.shade300, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(16.r),
              bottomRight: Radius.circular(16.r),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top bar matching BookedClubCard header
                ColoredBox(
                  color: const Color(0xFF27354F),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.w,
                      vertical: 8.h,
                    ),
                    child: Shimmer.fromColors(
                      baseColor: Colors.white.withValues(alpha: 0.25),
                      highlightColor: Colors.white.withValues(alpha: 0.55),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          SkeletonBox(width: 130.w, height: 11.h),
                          SkeletonBox(
                            width: 62.w,
                            height: 16.h,
                            borderRadius: BorderRadius.circular(20.r),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                // Card body
                Padding(
                  padding: EdgeInsets.all(8.r),
                  child: _shimmerWrap(
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Left column (30%)
                          Expanded(
                            flex: 30,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    SkeletonBox(
                                      height: 72.h,
                                      borderRadius: BorderRadius.circular(12.r),
                                    ),
                                    SizedBox(height: 5.h),
                                    SkeletonBox(
                                      height: 20.h,
                                      borderRadius: BorderRadius.circular(6.r),
                                    ),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    SizedBox(height: 8.h),
                                    SkeletonBox(
                                      height: 18.h,
                                      borderRadius: BorderRadius.circular(6.r),
                                    ),
                                    SizedBox(height: 6.h),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: SkeletonBox(
                                            height: 22.h,
                                            borderRadius: BorderRadius.circular(
                                              6.r,
                                            ),
                                          ),
                                        ),
                                        SizedBox(width: 4.w),
                                        Expanded(
                                          child: SkeletonBox(
                                            height: 22.h,
                                            borderRadius: BorderRadius.circular(
                                              6.r,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: 8.w),
                          // Right column (70%)
                          Expanded(
                            flex: 70,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          flex: 4,
                                          child: SkeletonBox(
                                            width: 80.w,
                                            height: 12.h,
                                          ),
                                        ),
                                        SizedBox(width: 8.w),
                                        Expanded(
                                          flex: 5,
                                          child: Row(
                                            children: [
                                              SkeletonBox(
                                                width: 36.w,
                                                height: 10.h,
                                              ),
                                              SizedBox(width: 6.w),
                                              SkeletonBox(
                                                width: 16.r,
                                                height: 16.r,
                                                shape: BoxShape.circle,
                                              ),
                                              SizedBox(width: 2.w),
                                              SkeletonBox(
                                                width: 16.r,
                                                height: 16.r,
                                                shape: BoxShape.circle,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: 8.h),
                                    Row(
                                      children: [
                                        Expanded(
                                          flex: 4,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              SkeletonBox(
                                                width: 55.w,
                                                height: 9.h,
                                              ),
                                              SizedBox(height: 4.h),
                                              SkeletonBox(
                                                width: 75.w,
                                                height: 10.h,
                                              ),
                                            ],
                                          ),
                                        ),
                                        SizedBox(width: 8.w),
                                        Expanded(
                                          flex: 5,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              SkeletonBox(
                                                width: 35.w,
                                                height: 9.h,
                                              ),
                                              SizedBox(height: 4.h),
                                              SkeletonBox(
                                                width: 70.w,
                                                height: 10.h,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: 10.h),
                                    SkeletonBox(width: 110.w, height: 10.h),
                                    SizedBox(height: 4.h),
                                    SkeletonBox(width: 170.w, height: 10.h),
                                  ],
                                ),
                                SizedBox(height: 12.h),
                                Row(
                                  children: [
                                    Expanded(
                                      child: SkeletonBox(
                                        height: 22.h,
                                        borderRadius: BorderRadius.circular(
                                          20.r,
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: 4.w),
                                    Expanded(
                                      child: SkeletonBox(
                                        height: 22.h,
                                        borderRadius: BorderRadius.circular(
                                          20.r,
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: 4.w),
                                    Expanded(
                                      child: SkeletonBox(
                                        height: 22.h,
                                        borderRadius: BorderRadius.circular(
                                          20.r,
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: 8.w),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        SkeletonBox(width: 24.w, height: 9.h),
                                        SizedBox(height: 3.h),
                                        SkeletonBox(width: 42.w, height: 9.h),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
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

  Widget _buildBookingScheduleShimmer() {
    return _buildCardShell(
      radius: 12,
      useBorder: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SkeletonBox(width: 140, height: 18),
          const SizedBox(height: 16),
          const Center(child: SkeletonBox(width: 150, height: 14)),
          const SizedBox(height: 16),
          Row(
            children: [
              const SkeletonBox(width: 24, height: 64),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: SkeletonBox(
                            height: 44,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SkeletonBox(
                            height: 44,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: SkeletonBox(
                            height: 44,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SkeletonBox(
                            height: 44,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTitledCardShimmer({
    required double titleWidth,
    required bool showThreeColumns,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _shimmerWrap(child: SkeletonBox(width: titleWidth, height: 18)),
          const SizedBox(height: 8),
          _buildCardShell(
            radius: 12,
            useBorder: true,
            margin: EdgeInsets.zero,
            child: Row(
              children: [
                const SkeletonBox(
                  width: 40,
                  height: 40,
                  shape: BoxShape.circle,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SkeletonBox(width: 135, height: 14),
                      const SizedBox(height: 8),
                      if (showThreeColumns)
                        Row(
                          children: const [
                            Expanded(child: SkeletonBox(height: 10)),
                            SizedBox(width: 12),
                            Expanded(child: SkeletonBox(height: 10)),
                            SizedBox(width: 12),
                            Expanded(child: SkeletonBox(height: 10)),
                          ],
                        )
                      else
                        const SkeletonBox(width: 200, height: 10),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTeamsSectionShimmer() {
    return _buildCardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              SkeletonBox(width: 70, height: 18),
              SkeletonBox(width: 160, height: 12),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    SkeletonBox(
                      height: 36,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    const SizedBox(height: 10),
                    SkeletonBox(
                      height: 34,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: [
                    SkeletonBox(
                      height: 36,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    const SizedBox(height: 10),
                    SkeletonBox(
                      height: 34,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGuestSeatingShimmer() {
    return _buildCardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SkeletonBox(width: 160, height: 18),
              SkeletonBox(
                width: 90,
                height: 26,
                borderRadius: BorderRadius.circular(16),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SkeletonBox(
            height: 68,
            borderRadius: BorderRadius.circular(12),
          ),
        ],
      ),
    );
  }
}
