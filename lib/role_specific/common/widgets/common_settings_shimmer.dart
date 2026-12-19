import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/role_specific/common/widgets/common_general_settings_cards.dart';

const Color _kBase = Color(0xFFCBE0F0);
const Color _kHighlight = Color(0xFFF0F7FF);

/// Shimmer Skeleton for General Settings Tab (Exact 1:1 match to data card heights & layout)
class CommonGeneralSettingsShimmer extends StatelessWidget {
  const CommonGeneralSettingsShimmer({super.key});

  Widget _buildParamRow({
    required double labelWidth,
    required double valueHeight,
    double? valueRadius,
  }) {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Container(
            height: 14.h,
            width: labelWidth,
            alignment: Alignment.centerLeft,
            child: Container(
              height: 14.h,
              width: labelWidth,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4.r),
              ),
            ),
          ),
        ),
        SizedBox(width: 7.18.w),
        Expanded(
          flex: 3,
          child: Container(
            height: valueHeight,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(valueRadius ?? 7.r),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUtilizationRow() {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Container(
            height: 14.h,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4.r),
            ),
          ),
        ),
        Expanded(
          flex: 2,
          child: Container(
            height: 34.h,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(7.r),
            ),
          ),
        ),
        SizedBox(width: 8.w),
        Expanded(
          flex: 2,
          child: Container(
            height: 34.h,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(7.r),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: CommonGeneralSettingsTabCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Card 1: General Parameters Shimmer (Exact match to CommonGeneralParametersCard)
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 10.3),
              decoration: BoxDecoration(
                gradient: AppTheme.userCardGradient,
                borderRadius: BorderRadius.circular(15.r),
                border: Border.all(color: Colors.white, width: 1.r),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.14),
                    blurRadius: 8,
                    spreadRadius: 1,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Shimmer.fromColors(
                baseColor: _kBase,
                highlightColor: _kHighlight,
                child: Column(
                  children: [
                    // Consumption Tax (height: 31.h)
                    _buildParamRow(labelWidth: 100.w, valueHeight: 31.h),
                    SizedBox(height: 10.h),
                    // Tax Registration Number (height: 31.h)
                    _buildParamRow(labelWidth: 130.w, valueHeight: 31.h),
                    SizedBox(height: 10.h),
                    // Applicable Currency (height: 31.h)
                    _buildParamRow(labelWidth: 110.w, valueHeight: 31.h),
                    SizedBox(height: 10.h),
                    // Feedback & Review Switch (height: 34.h)
                    _buildParamRow(
                      labelWidth: 110.w,
                      valueHeight: 34.h,
                      valueRadius: 20.r,
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 10.h),
            // Card 2: Club Utilization Shimmer (Exact match to CommonRoleUtilizationCard)
            Container(
              width: double.infinity,
              padding: EdgeInsets.only(
                left: 8.w,
                right: 8.w,
                top: 12.h,
                bottom: 10.h,
              ),
              decoration: BoxDecoration(
                gradient: AppTheme.userCardGradient,
                borderRadius: BorderRadius.circular(15.r),
                border: Border.all(color: Colors.white, width: 1.r),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.14),
                    blurRadius: 8,
                    spreadRadius: 1,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Shimmer.fromColors(
                baseColor: _kBase,
                highlightColor: _kHighlight,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title "Club Utilization"
                    Container(
                      height: 14.h,
                      width: 120.w,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4.r),
                      ),
                    ),
                    SizedBox(height: 10.h),
                    // Table Header Row
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: Container(
                            height: 12.h,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(3.r),
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Container(
                            height: 12.h,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(3.r),
                            ),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Expanded(
                          flex: 2,
                          child: Container(
                            height: 12.h,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(3.r),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 10.h),
                    // Row 1: < 50%
                    _buildUtilizationRow(),
                    SizedBox(height: 10.h),
                    // Row 2: 50% To 75%
                    _buildUtilizationRow(),
                    SizedBox(height: 10.h),
                    // Row 3: > 75%
                    _buildUtilizationRow(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shimmer Skeleton for Finance & Audit Settings Tab (Exact match to CommonFinanceAuditCard)
class CommonFinanceAuditSettingsShimmer extends StatelessWidget {
  const CommonFinanceAuditSettingsShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 227.h,
      padding: EdgeInsets.only(left: 6.w, right: 6.w, top: 8.h, bottom: 6.h),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: Colors.white, width: 1.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Container(
        width: double.infinity,
        height: double.infinity,
        padding: EdgeInsets.all(14.r),
        decoration: BoxDecoration(
          gradient: AppTheme.userCardGradient,
          borderRadius: BorderRadius.circular(15.r),
          border: Border.all(color: Colors.white, width: 1.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.14),
              blurRadius: 8,
              spreadRadius: 1,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Shimmer.fromColors(
          baseColor: _kBase,
          highlightColor: _kHighlight,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Add New Payment Method button skeleton (height: 27.h)
              Container(
                height: 27.h,
                width: 175.w,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24.r),
                ),
              ),
              SizedBox(height: 22.h),
              // Financial Year section
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 110.w,
                          height: 16.h,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4.r),
                          ),
                        ),
                        SizedBox(height: 6.h),
                        Container(
                          width: double.infinity,
                          height: 10.h,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(3.r),
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Container(
                          width: 140.w,
                          height: 10.h,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(3.r),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 8.w),
                  // Right month boxes (START MONTH + END MONTH)
                  Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 65.w,
                            height: 10.h,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(3.r),
                            ),
                          ),
                          SizedBox(height: 4.h),
                          Container(
                            width: 96.w,
                            height: 28.h,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(6.r),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(width: 6.w),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 60.w,
                            height: 10.h,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(3.r),
                            ),
                          ),
                          SizedBox(height: 4.h),
                          Container(
                            width: 96.w,
                            height: 28.h,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(6.r),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shimmer Skeleton for Business Days Settings Tab
class CommonBusinessDaysSettingsShimmer extends StatelessWidget {
  const CommonBusinessDaysSettingsShimmer({super.key});

  Widget _shimmerCard(Widget child) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 10.3),
      decoration: BoxDecoration(
        gradient: AppTheme.userCardGradient,
        borderRadius: BorderRadius.circular(15.r),
        border: Border.all(color: Colors.white, width: 1.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 8,
            spreadRadius: 1,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Shimmer.fromColors(
        baseColor: _kBase,
        highlightColor: _kHighlight,
        child: child,
      ),
    );
  }

  Widget _box({required double height, double? width, double radius = 5}) {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius.r),
      ),
    );
  }

  Widget _daysGrid({int count = 7}) {
    return Wrap(
      spacing: 8.w,
      runSpacing: 10.h,
      children: List.generate(
        count,
        (_) => _box(width: 66.w, height: 48.h, radius: 5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Card 1: Weekdays & Weekends
        _shimmerCard(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _box(width: 165.w, height: 15.h, radius: 4),
              SizedBox(height: 8.h),
              _box(width: double.infinity, height: 11.h, radius: 3),
              SizedBox(height: 16.h),
              _box(width: 115.w, height: 13.h, radius: 4),
              SizedBox(height: 12.h),
              _daysGrid(count: 7),
              SizedBox(height: 18.h),
              _box(width: 115.w, height: 13.h, radius: 4),
              SizedBox(height: 12.h),
              _daysGrid(count: 7),
            ],
          ),
        ),
        SizedBox(height: 15.h),
        // Card 2: National Holidays
        _shimmerCard(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _box(width: 135.w, height: 15.h, radius: 4),
              SizedBox(height: 8.h),
              _box(width: double.infinity, height: 11.h, radius: 3),
              SizedBox(height: 16.h),
              _box(width: 115.w, height: 13.h, radius: 4),
              SizedBox(height: 10.h),
              Row(
                children: [
                  Expanded(child: _box(height: 36.h, radius: 7)),
                  SizedBox(width: 12.w),
                  _box(width: 110.w, height: 36.h, radius: 30),
                ],
              ),
              SizedBox(height: 16.h),
              _box(width: 90.w, height: 13.h, radius: 4),
              SizedBox(height: 10.h),
              ...List.generate(
                2,
                (index) => Padding(
                  padding: EdgeInsets.only(bottom: index == 0 ? 10.h : 0),
                  child: Row(
                    children: [
                      Expanded(flex: 3, child: _box(height: 34.h, radius: 6)),
                      SizedBox(width: 6.w),
                      Expanded(flex: 5, child: _box(height: 34.h, radius: 6)),
                      SizedBox(width: 6.w),
                      _box(width: 30.w, height: 30.w, radius: 30),
                      SizedBox(width: 6.w),
                      _box(width: 30.w, height: 30.w, radius: 30),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 15.h),
        // Card 3: Court Closed Days
        _shimmerCard(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _box(width: 140.w, height: 15.h, radius: 4),
              SizedBox(height: 8.h),
              _box(width: double.infinity, height: 11.h, radius: 3),
              SizedBox(height: 14.h),
              _daysGrid(count: 8),
            ],
          ),
        ),
      ],
    );
  }
}
