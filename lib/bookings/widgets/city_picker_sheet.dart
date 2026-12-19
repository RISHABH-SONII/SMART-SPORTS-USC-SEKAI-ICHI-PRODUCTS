import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/clubs/providers/clubs_provider.dart';

import '../../clubs/models/city_response.dart';
import '../../core/constants/app_error_strings.dart';
import '../../core/constants/app_strings.dart';
import '../../shared/widgets/role_sidebar_theme.dart';
import '../providers/city_search_provider.dart';

class CityPickerSheet extends ConsumerStatefulWidget {
  final SidebarThemeData sidebarTheme;
  final String? initialSelectedCity;
  final void Function(String cityName) onCitySelected;

  const CityPickerSheet({
    super.key,
    required this.sidebarTheme,
    required this.initialSelectedCity,
    required this.onCitySelected,
  });

  @override
  ConsumerState<CityPickerSheet> createState() => _CityPickerSheetState();
}

class _CityPickerSheetState extends ConsumerState<CityPickerSheet> {
  late final TextEditingController _ctrl;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController();
    // Reset search on open — post-frame so ProviderScope is ready.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(citySearchQueryProvider.notifier).state = null;
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() {}); // refresh clear icon
    _debounce?.cancel();
    if (value.trim().isEmpty) {
      ref.read(citySearchQueryProvider.notifier).state = null;
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 500), () {
      ref.read(citySearchQueryProvider.notifier).state = value.trim();
    });
  }

  void _clearSearch() {
    _ctrl.clear();
    _debounce?.cancel();
    setState(() {});
    ref.read(citySearchQueryProvider.notifier).state = null;
  }

  // ── Shared sub-widgets ──────────────────────────────────────────────────────

  Widget _loading() => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const CircularProgressIndicator(
        valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1B263B)),
      ),
      SizedBox(height: 16.h),
      Text(
        AppStrings.fetchingCities,
        style: GoogleFonts.poppins(color: const Color(0xFF1B263B).withValues(alpha: 0.7)),
      ),
    ],
  );

  Widget _empty() => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(
        Icons.location_city_outlined,
        color: Colors.grey[400],
        size: 48.w,
      ),
      SizedBox(height: 12.h),
      Text(
        AppStrings.noCitiesFound,
        style: GoogleFonts.poppins(
          color: Colors.grey[600],
          fontSize: 14.sp,
        ),
      ),
    ],
  );

  Widget _error(VoidCallback onRetry) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.error_outline, color: Colors.redAccent, size: 48.w),
      SizedBox(height: 12.h),
      Text(
        AppErrorStrings.failedToLoadCities,
        style: GoogleFonts.poppins(
          fontWeight: FontWeight.w600,
          color: const Color(0xFF1B263B),
        ),
      ),
      SizedBox(height: 16.h),
      ElevatedButton.icon(
        onPressed: onRetry,
        icon: Icon(Icons.refresh, size: 18.w),
        label: Text(AppStrings.retry),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF1B263B).withValues(alpha: 0.1),
          foregroundColor: const Color(0xFF1B263B),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
        ),
      ),
    ],
  );

  Widget _list(List<CityItem> cities) => ListView.separated(
    itemCount: cities.length,
    separatorBuilder: (_, __) =>
        const Divider(color: Color(0xFFE2E8F0), height: 1),
    itemBuilder: (_, i) {
      final city = cities[i];
      final selected = widget.initialSelectedCity == city.name;
      return ListTile(
        onTap: () {
          widget.onCitySelected(city.name);
          Navigator.pop(context);
        },
        leading: Icon(
          selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
          color: selected
              ? const Color(0xFF1B263B)
              : Colors.grey[400],
        ),
        title: Text(
          city.name,
          style: GoogleFonts.poppins(
            fontSize: 16.sp,
            color: const Color(0xFF1B263B),
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
        trailing: selected
            ? const Icon(Icons.check_circle, color: Color(0xFF1B263B))
            : null,
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final isSearchActive = ref.watch(citySearchQueryProvider) != null;

    // Determine city list content
    Widget cityContent;
    if (isSearchActive) {
      final async = ref.watch(citySearchResultsProvider);
      cityContent = async.when(
        loading: () => Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(vertical: 20.h),
            child: _loading(),
          ),
        ),
        error: (_, __) => Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(vertical: 20.h),
            child: _error(() => ref.refresh(citySearchResultsProvider)),
          ),
        ),
        data: (cities) => (cities == null || cities.isEmpty)
            ? Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(vertical: 20.h),
                  child: _empty(),
                ),
              )
            : _list(cities),
      );
    } else {
      final async = ref.watch(citiesProvider);
      cityContent = async.when(
        loading: () => Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(vertical: 20.h),
            child: _loading(),
          ),
        ),
        error: (_, __) => Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(vertical: 20.h),
            child: _error(() => ref.refresh(citiesProvider)),
          ),
        ),
        data: (cities) => cities.isEmpty
            ? Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(vertical: 20.h),
                  child: _empty(),
                ),
              )
            : _list(cities),
      );
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      padding: EdgeInsets.only(
        left: 20.w,
        right: 20.w,
        top: 12.h,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20.h,
      ),
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
      child: Column(
        // mainAxisSize MUST be max so Expanded inside cityContent works.
        mainAxisSize: MainAxisSize.max,
        children: [
          // Handle bar
          Container(
            width: 40.w,
            height: 4.h,
            margin: EdgeInsets.only(bottom: 16.h),
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2.r),
            ),
          ),
          // Title
          Text(
            AppStrings.selectAreaAndCity,
            style: GoogleFonts.poppins(
              fontSize: 18.sp,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1B263B),
            ),
          ),
          SizedBox(height: 16.h),
          // Search Field
          TextField(
            controller: _ctrl,
            style: GoogleFonts.poppins(color: const Color(0xFF1B263B), fontSize: 14.sp),
            decoration: InputDecoration(
              hintText: 'Search city…',
              hintStyle: GoogleFonts.poppins(
                color: Colors.grey[500],
                fontSize: 14.sp,
              ),
              prefixIcon: Icon(
                Icons.search_rounded,
                color: Colors.grey[600],
                size: 22.w,
              ),
              suffixIcon: _ctrl.text.isNotEmpty
                  ? IconButton(
                      icon: Icon(
                        Icons.close_rounded,
                        color: Colors.grey[600],
                        size: 20.w,
                      ),
                      onPressed: _clearSearch,
                    )
                  : null,
              filled: true,
              fillColor: const Color(0xFFF1F5F9),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: const BorderSide(
                  color: Color(0xFFCBD5E1),
                  width: 1.5,
                ),
              ),
              contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 13.h),
            ),
            onChanged: _onSearchChanged,
          ),
          SizedBox(height: 12.h),
          // City list / status wrapped in Expanded to prevent layout overflow when keyboard is open
          Expanded(child: cityContent),
          SizedBox(height: 8.h),
        ],
      ),
    );
  }
}
