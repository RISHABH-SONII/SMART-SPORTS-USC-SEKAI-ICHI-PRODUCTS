import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_strings.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/shared/widgets/role_sidebar_theme.dart';

class PremiumSearchBar extends StatefulWidget {
  final Function(String) onSearch;
  final Function(int) onEntriesChanged;
  final int initialEntries;
  final int totalEntries;
  final bool showEntries;
  final bool showSearch;
  final UserRole? role;

  const PremiumSearchBar({
    super.key,
    required this.onSearch,
    required this.onEntriesChanged,
    this.initialEntries = 10,
    this.totalEntries = 0,
    this.showEntries = true,
    this.showSearch = true,
    this.role,
  });

  @override
  State<PremiumSearchBar> createState() => _PremiumSearchBarState();
}

class _PremiumSearchBarState extends State<PremiumSearchBar> {
  late int _selectedEntries;
  final TextEditingController _searchController = TextEditingController();
  final Color _navyColor = const Color(0xFF232534);
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _selectedEntries = widget.initialEntries;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        bool isMobile = constraints.maxWidth < 600;

        if (isMobile) {
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (widget.showEntries) Center(child: _buildEntriesSelector()),
              if (widget.showEntries && widget.showSearch) SizedBox(height: 16.h),
              if (widget.showSearch) _buildSearchInput(),
            ],
          );
        }

        return Row(
          children: [
            if (widget.showEntries) _buildEntriesSelector(),
            if (widget.showEntries && widget.showSearch) const Spacer(),
            if (widget.showSearch)
              Container(
                constraints: BoxConstraints(maxWidth: 400.w),
                child: _buildSearchInput(),
              ),
          ],
        );
      },
    );
  }

  Widget _buildEntriesSelector() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          AppStrings.show,
          style: GoogleFonts.poppins(
            fontSize: 15.sp,
            fontWeight: FontWeight.w600,
            color: _navyColor,
          ),
        ),
        SizedBox(width: 12.w),
        Container(
          height: 40.h,
          padding: EdgeInsets.symmetric(horizontal: 4.w),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: _navyColor.withOpacity(0.8), width: 1.5),
            borderRadius: BorderRadius.circular(8.r),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: _selectedEntries,
              icon: Icon(Icons.arrow_drop_down, color: _navyColor, size: 20.sp),
              style: GoogleFonts.poppins(
                fontSize: 15.sp,
                fontWeight: FontWeight.w600,
                color: _navyColor,
              ),
              items: [10, 25, 50, 100].where((value) {
                // If total entries is <= 10, only show 10
                if (widget.totalEntries <= 10) return value <= 10;
                // Otherwise, only show options that make sense for the total count
                if (value == 10) return true;
                if (value == 25) return widget.totalEntries > 10;
                if (value == 50) return widget.totalEntries > 25;
                if (value == 100) return widget.totalEntries > 50;
                return true;
              }).map((int value) {
                return DropdownMenuItem<int>(
                  value: value,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4.w),
                    child: Text(value.toString()),
                  ),
                );
              }).toList(),
              onChanged: (newValue) {
                if (newValue != null) {
                  setState(() => _selectedEntries = newValue);
                  widget.onEntriesChanged(newValue);
                }
              },
            ),
          ),
        ),
        SizedBox(width: 12.w),
        Text(
          AppStrings.entries,
          style: GoogleFonts.poppins(
            fontSize: 15.sp,
            fontWeight: FontWeight.w600,
            color: _navyColor,
          ),
        ),
      ],
    );
  }

  Widget _buildSearchInput() {
    final Gradient roleGradient = widget.role != null
        ? (RoleSidebarThemes.of(widget.role!).background as LinearGradient)
        : const LinearGradient(
            colors: [Color(0xFF232534), Color(0xFF232534)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          );

    return Container(
      height: 38.h,
      decoration: BoxDecoration(
        gradient: roleGradient,
        borderRadius: BorderRadius.circular(22.r),
        boxShadow: [
          BoxShadow(
            color: _navyColor.withOpacity(0.15),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              margin: const EdgeInsets.all(2),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20.r),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 20.w),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) {
                    if (_debounce?.isActive ?? false) _debounce!.cancel();
                    _debounce = Timer(const Duration(milliseconds: 500), () {
                      widget.onSearch(value);
                    });
                  },
                  style: GoogleFonts.poppins(
                    fontSize: 15.sp,
                    color: _navyColor,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlignVertical: TextAlignVertical.center,
                  decoration: InputDecoration(
                    hintText: AppStrings.searchHere,
                    hintStyle: GoogleFonts.poppins(
                      fontSize: 15.sp,
                      color: _navyColor.withOpacity(0.5),
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            ),
          ),
          Container(
            width: 56.w,
            alignment: Alignment.center,
            child: Icon(Icons.search, color: Colors.white, size: 22.sp),
          ),
        ],
      ),
    );
  }
}
