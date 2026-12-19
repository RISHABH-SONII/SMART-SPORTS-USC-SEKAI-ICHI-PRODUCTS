import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:smart_sports/shared/widgets/app_bar_buttons.dart';
import 'package:smart_sports/core/constants/app_strings.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';

class BookingStepBar extends StatelessWidget {
  final UserRole? role;
  final bool isNextActive;
  final VoidCallback? onCancel;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final bool showCancel;
  final bool showPrevious;
  final bool showNextIcon;
  final String? nextText;
  final IconData? nextIcon;
  final bool isLeftAligned;
  final bool nextIconFirst;
  final EdgeInsetsGeometry? padding;

  const BookingStepBar({
    super.key,
    required this.role,
    required this.isNextActive,
    this.onCancel,
    required this.onPrevious,
    required this.onNext,
    this.showCancel = true,
    this.showPrevious = true,
    this.showNextIcon = false,
    this.nextText,
    this.nextIcon,
    this.isLeftAligned = false,
    this.nextIconFirst = false,
    this.padding,
  });

  Widget _buildDivider() {
    return Container(height: 1.5.h, width: 12.w, color: Colors.white);
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> children = [];

    if (showCancel && onCancel != null) {
      children.add(
        AppBarButtons(
          role: role,
          text: AppStrings.cancel,
          isActive: true,
          isDanger: true,
          onTap: onCancel!,
        ),
      );
    }

    if (showPrevious) {
      if (children.isNotEmpty) {
        children.add(_buildDivider());
      }
      children.add(
        AppBarButtons(
          role: role,
          text: AppStrings.prev,
          isActive: true,
          isDanger: true,
          onTap: onPrevious,
        ),
      );
    }

    if (children.isNotEmpty) {
      children.add(_buildDivider());
    }

    children.add(
      AppBarButtons(
        role: role,
        text: nextText ?? AppStrings.next,
        isActive: isNextActive,
        icon: showNextIcon ? (nextIcon ?? Icons.arrow_forward_ios) : null,
        iconFirst: nextIconFirst,
        onTap: onNext,
      ),
    );

    return Padding(
      padding:
          padding ?? EdgeInsets.only(top: 8.0.h, bottom: 24.0.h, right: 14.0.w),
      child: Row(mainAxisAlignment: MainAxisAlignment.end, children: children),
    );
  }
}
