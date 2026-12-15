import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/onboarding/screens/onboarding_screen.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/shared/navigation/role_navigation_manager.dart';
import 'package:smart_sports/shared/widgets/circular_back_button.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final UserRole? role;
  final String? actionText;
  final IconData? actionIcon;
  final VoidCallback? onActionTap;
  final VoidCallback? onMenuTap;
  final List<Widget>? actions;
  final Color backgroundColor;
  final Gradient? actionGradient;
  final bool uppercaseTitle;
  final double? actionWidth;
  final double? actionHeight;
  final bool isLoading;
  final bool isActionEnabled;
  final VoidCallback? onBackTap;

  const CustomAppBar({
    super.key,
    required this.title,
    this.role,
    this.actionText,
    this.actionIcon,
    this.onActionTap,
    this.onMenuTap,
    this.actions,
    this.backgroundColor = AppTheme.appBarBackground,
    this.actionGradient,
    this.uppercaseTitle = true,
    this.actionWidth,
    this.actionHeight,
    this.isLoading = false,
    this.isActionEnabled = true,
    this.onBackTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: backgroundColor,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      toolbarHeight: 55.h,
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      title: Padding(
        padding: EdgeInsets.symmetric(horizontal: 1.w),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Circular Back Button, Optional Drawer Menu Icon & Title
            Expanded(
              child: Row(
                children: [
                  CircularBackButton(
                    size: 30.r,
                    iconSize: 18.r,
                    borderWidth: 1.5.r,
                    onTap: onBackTap ?? () {
                      final modalRoute = ModalRoute.of(context);
                      if (modalRoute != null && !modalRoute.isFirst) {
                        Navigator.of(context).pop();
                      } else if (role != null) {
                        RoleNavigationManager.navigateToScreen(
                          context,
                          role!,
                          0,
                          closeDrawer: false,
                        );
                      } else {
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(builder: (_) => const OnboardingScreen()),
                          (route) => false,
                        );
                      }
                    },
                  ),
                  if (onMenuTap != null) ...[
                    SizedBox(width: 8.w),
                    GestureDetector(
                      onTap: onMenuTap,
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 2.w),
                        child: Image.asset(
                          'assets/images/custom_menu_icon.png',
                          width: 34.r,
                          height: 34.r,
                          color: AppTheme.reviewsBorderDark,
                        ),
                      ),
                    ),
                  ],
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Text(
                      uppercaseTitle ? title.toUpperCase() : title,
                      style: GoogleFonts.montserrat(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.reviewsTextDark,
                        letterSpacing: 0.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            // Action Button or custom actions list
            if (actions != null)
              Row(mainAxisSize: MainAxisSize.min, children: actions!)
            else if (actionText != null)
              GestureDetector(
                onTap: (isLoading || !isActionEnabled) ? null : onActionTap,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: isActionEnabled ? 1.0 : 0.5,
                  child: Container(
                    width: actionWidth,
                    height: actionHeight ?? 28.h,
                    padding: actionWidth != null
                        ? EdgeInsets.zero
                        : EdgeInsets.symmetric(horizontal: 16.w, vertical: 2.h),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20.r),
                      border: Border.all(
                        color: isActionEnabled
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.6),
                        width: 1.r,
                      ),
                      boxShadow: isActionEnabled
                          ? [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.15),
                                blurRadius: 6,
                                offset: const Offset(0, 3),
                              ),
                            ]
                          : null,
                      gradient: isActionEnabled
                          ? (actionGradient ?? AppTheme.darkNavyGradient)
                          : const LinearGradient(
                              colors: [Color(0xFF64748B), Color(0xFF475569)],
                            ),
                    ),
                    child: isLoading
                        ? SizedBox(
                            width: 14.r,
                            height: 14.r,
                            child: const CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (actionIcon != null) ...[
                                Icon(actionIcon, color: Colors.white, size: 12.r),
                                SizedBox(width: 4.w),
                              ],
                              Text(
                                actionText!,
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.w600,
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
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(45.h);
}
