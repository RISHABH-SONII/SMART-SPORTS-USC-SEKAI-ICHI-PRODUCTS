import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';

class AppBarButtons extends StatefulWidget {
  final String text;
  final bool isActive;
  final VoidCallback onTap;
  final IconData? icon;
  final UserRole? role;
  final bool isDanger;
  final bool iconFirst;
  final double? width;
  final double? height;

  const AppBarButtons({
    super.key,
    required this.text,
    required this.isActive,
    required this.onTap,
    this.icon,
    this.role,
    this.isDanger = false,
    this.iconFirst = false,
    this.width,
    this.height,
  });

  @override
  State<AppBarButtons> createState() => _AppBarButtonsState();
}

class _AppBarButtonsState extends State<AppBarButtons> {
  @override
  Widget build(BuildContext context) {
    final bool isCancelBtn = widget.isDanger;

    return GestureDetector(
      onTap: widget.isActive ? widget.onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: widget.width,
        height: widget.height,
        alignment: widget.width != null ? Alignment.center : null,
        padding: widget.width != null
            ? EdgeInsets.symmetric(vertical: 8.h)
            : EdgeInsets.symmetric(horizontal: 18.w, vertical: 8.h),
        decoration: BoxDecoration(
          gradient: isCancelBtn ? AppTheme.userCardGradient : null,
          color: isCancelBtn
              ? null
              : (widget.isActive
                    ? const Color(0xFF1B263B)
                    : const Color(0xFFB0BEC5)),
          borderRadius: BorderRadius.circular(30.r),
          border: Border.all(
            color: isCancelBtn
                ? Colors.white
                : (widget.isActive ? Colors.white : Colors.white70),
            width: 1.5.w,
          ),
          boxShadow: widget.isActive || isCancelBtn
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (widget.icon != null && widget.iconFirst) ...[
              Icon(
                widget.icon,
                color: isCancelBtn
                    ? const Color(0xFF1B263B)
                    : (widget.isActive ? Colors.white : Colors.white70),
                size: 14.sp,
              ),
              SizedBox(width: 5.w),
            ],
            Text(
              widget.text,
              style: GoogleFonts.poppins(
                color: isCancelBtn
                    ? const Color(0xFF1B263B)
                    : (widget.isActive ? Colors.white : Colors.white70),
                fontSize: 13.sp,
                fontWeight: FontWeight.w700,
                height: 1.0,
              ),
            ),
            if (widget.icon != null && !widget.iconFirst) ...[
              SizedBox(width: 5.w),
              Icon(
                widget.icon,
                color: isCancelBtn
                    ? const Color(0xFF1B263B)
                    : (widget.isActive ? Colors.white : Colors.white70),
                size: 14.sp,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
