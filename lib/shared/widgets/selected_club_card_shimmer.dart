import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shimmer/shimmer.dart';

const Color _kBorderColor = Color(0xFFE4E8EF);

class SkeletonBox extends StatelessWidget {
  final double? width;
  final double? height;
  final BorderRadiusGeometry? borderRadius;
  final BoxShape shape;

  const SkeletonBox({
    super.key,
    this.width,
    this.height,
    this.borderRadius,
    this.shape = BoxShape.rectangle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: shape,
        borderRadius: shape == BoxShape.circle 
            ? null 
            : (borderRadius ?? BorderRadius.circular(4.r)),
      ),
    );
  }
}

class SelectedClubCardShimmer extends StatelessWidget {
  const SelectedClubCardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: _kBorderColor,
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header "Selected Club" text placeholder
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 2.h),
            child: Shimmer.fromColors(
              baseColor: const Color(0xFFE5E7EB),
              highlightColor: const Color(0xFFF8FAFC),
              child: SkeletonBox(
                width: 100.w,
                height: 16.h,
                borderRadius: BorderRadius.circular(4.r),
              ),
            ),
          ),
          SizedBox(height: 14.h),
          // Inner content container
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: const Border(
                top: BorderSide(color: _kBorderColor, width: 1.5),
              ),
              borderRadius: BorderRadius.only(
                bottomRight: Radius.circular(20.r),
                bottomLeft: Radius.circular(20.r),
              ),
            ),
            child: Shimmer.fromColors(
              baseColor: const Color(0xFFE5E7EB),
              highlightColor: const Color(0xFFF8FAFC),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Club name & location badge header
                  Padding(
                    padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 14.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SkeletonBox(width: 180.w, height: 16.h),
                                  SizedBox(height: 6.h),
                                  SkeletonBox(width: 120.w, height: 16.h),
                                ],
                              ),
                            ),
                            SizedBox(width: 8.w),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SkeletonBox(width: 15.w, height: 15.h, borderRadius: BorderRadius.circular(3.r)),
                                SizedBox(width: 4.w),
                                SkeletonBox(width: 45.w, height: 12.h),
                              ],
                            ),
                          ],
                        ),
                        SizedBox(height: 14.h),
                        Row(
                          children: [
                            Expanded(
                              child: SkeletonBox(
                                height: 26.h,
                                borderRadius: BorderRadius.circular(30.r),
                              ),
                            ),
                            SizedBox(width: 10.w),
                            SkeletonBox(
                              width: 70.w,
                              height: 26.h,
                              borderRadius: BorderRadius.circular(30.r),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  _buildDivider(),

                  // 2. Stats row
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
                    child: Row(
                      children: [
                        // Rating section (flex 5)
                        Expanded(
                          flex: 5,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SkeletonBox(width: 42.w, height: 26.h),
                              SizedBox(height: 6.h),
                              Row(
                                children: List.generate(
                                  5,
                                  (index) => Padding(
                                    padding: EdgeInsets.only(right: 2.w),
                                    child: SkeletonBox(width: 11.w, height: 11.h),
                                  ),
                                ),
                              ),
                              SizedBox(height: 4.h),
                              SkeletonBox(width: 60.w, height: 8.h),
                            ],
                          ),
                        ),
                        Container(width: 1, height: 48.h, color: _kBorderColor),
                        SizedBox(width: 8.w),
                        // Branches & Courts (flex 7)
                        Expanded(
                          flex: 7,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              Expanded(
                                child: Column(
                                  children: [
                                    SkeletonBox(width: 40.w, height: 8.h),
                                    SizedBox(height: 6.h),
                                    SkeletonBox(width: 42.w, height: 24.h, borderRadius: BorderRadius.circular(8.r)),
                                  ],
                                ),
                              ),
                              SizedBox(width: 4.w),
                              Expanded(
                                child: Column(
                                  children: [
                                    SkeletonBox(width: 40.w, height: 8.h),
                                    SizedBox(height: 6.h),
                                    SkeletonBox(width: 42.w, height: 24.h, borderRadius: BorderRadius.circular(8.r)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Container(width: 1, height: 48.h, color: _kBorderColor),
                        SizedBox(width: 8.w),
                        // Discount box
                        SkeletonBox(
                          width: 65.w,
                          height: 38.h,
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                      ],
                    ),
                  ),
                  _buildDivider(),

                  // 3. Sports & Coaches section
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SkeletonBox(width: 80.w, height: 9.h),
                              SizedBox(height: 8.h),
                              Wrap(
                                spacing: 6.w,
                                runSpacing: 6.h,
                                children: [
                                  SkeletonBox(width: 60.w, height: 22.h, borderRadius: BorderRadius.circular(8.r)),
                                  SkeletonBox(width: 70.w, height: 22.h, borderRadius: BorderRadius.circular(8.r)),
                                  SkeletonBox(width: 55.w, height: 22.h, borderRadius: BorderRadius.circular(8.r)),
                                ],
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 16.w),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            SkeletonBox(width: 30.w, height: 9.h),
                            SizedBox(height: 8.h),
                            SizedBox(
                              height: 28.h,
                              width: 64.w,
                              child: Stack(
                                children: List.generate(
                                  3,
                                  (index) => Positioned(
                                    left: index * 18.w,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(color: Colors.white, width: 2),
                                      ),
                                      child: SkeletonBox(
                                        width: 24.w,
                                        height: 24.h,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  _buildDivider(),

                  // 4. Action buttons
                  Padding(
                    padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 16.h),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: SkeletonBox(
                                height: 36.h,
                                borderRadius: BorderRadius.circular(30.r),
                              ),
                            ),
                            SizedBox(width: 8.w),
                            Expanded(
                              child: SkeletonBox(
                                height: 36.h,
                                borderRadius: BorderRadius.circular(30.r),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 8.h),
                        Row(
                          children: [
                            Expanded(
                              child: SkeletonBox(
                                height: 36.h,
                                borderRadius: BorderRadius.circular(30.r),
                              ),
                            ),
                            SizedBox(width: 8.w),
                            Expanded(
                              child: SkeletonBox(
                                height: 36.h,
                                borderRadius: BorderRadius.circular(30.r),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 8.h),
                        SkeletonBox(
                          width: double.infinity,
                          height: 36.h,
                          borderRadius: BorderRadius.circular(30.r),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() => const Divider(height: 1, thickness: 1, color: _kBorderColor);
}
