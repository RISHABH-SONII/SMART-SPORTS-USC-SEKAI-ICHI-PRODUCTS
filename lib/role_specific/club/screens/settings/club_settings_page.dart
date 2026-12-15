import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/role_specific/common/widgets/common_business_days_setting_card.dart';
import 'package:smart_sports/shared/widgets/role_sidebar.dart';
import 'package:smart_sports/shared/navigation/role_navigation_manager.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/core/utils/auth_utils.dart';
import 'package:smart_sports/shared/widgets/custom_app_bar.dart';
import 'package:smart_sports/shared/widgets/tab_selector.dart';
import 'package:smart_sports/role_specific/common/widgets/common_general_settings_cards.dart';
import 'package:smart_sports/role_specific/common/widgets/common_finance_settings_cards.dart';
// import 'package:smart_sports/role_specific/common/widgets/common_slack_settings_cards.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/core/exceptions/api_exception.dart';
import 'package:smart_sports/core/services/payment_settings_service.dart';
import 'package:smart_sports/core/widgets/loading_widget.dart';
import 'package:smart_sports/role_specific/club/screens/settings/provider/business_days_provider.dart';
import 'package:smart_sports/role_specific/common/widgets/common_settings_shimmer.dart';

class ClubSettingsPage extends ConsumerStatefulWidget {
  const ClubSettingsPage({super.key});

  @override
  ConsumerState<ClubSettingsPage> createState() => _ClubSettingsPageState();
}

class _ClubSettingsPageState extends ConsumerState<ClubSettingsPage>
    with TickerProviderStateMixin {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late TabController _tabController;

  // General Settings
  final TextEditingController _consumptionTaxController =
      TextEditingController();
  final TextEditingController _taxRegistrationController =
      TextEditingController();
  String _selectedCurrency = 'USD';
  String _defaultDateFormat = 'DD-MM-YYYY';
  bool _feedbackPublish = false; // false = UNPUBLISH, true = PUBLISH
  bool _isSettingsInitialized = false;
  bool _isLoading = false;

  // Club Utilization Settings
  Color _bgColor1 = const Color(0xFFE74C3C); // Red < 50%
  Color _textColor1 = const Color(0xFFFFFFFF); // White text

  Color _bgColor2 = const Color(0xFFFFFF00); // Yellow 50% To 75%
  Color _textColor2 = const Color(0xFF000000); // Black text

  Color _bgColor3 = const Color(0xFF27AE60); // Green > 75%
  Color _textColor3 = const Color(0xFFFFFFFF); // White text

  bool _isSaving = false;
  bool _allowPop = false;
  int _activeTabIndex = 0;
  bool _isConfirmingTabChange = false;
 
  // Finance & Audit Settings
  String _startMonth = 'January';
  String _endMonth = 'December';

  // Baseline values to track if any field has been modified
  String _initialConsumptionTax = '';
  String _initialTaxRegistration = '';
  String _initialCurrency = 'USD';
  String _initialDefaultDateFormat = 'DD-MM-YYYY';
  bool _initialFeedbackPublish = false;
  String _initialStartMonth = 'January';
  String _initialEndMonth = 'December';
  Color _initialBgColor1 = const Color(0xFFE74C3C);
  Color _initialTextColor1 = const Color(0xFFFFFFFF);
  Color _initialBgColor2 = const Color(0xFFFFFF00);
  Color _initialTextColor2 = const Color(0xFF000000);
  Color _initialBgColor3 = const Color(0xFF27AE60);
  Color _initialTextColor3 = const Color(0xFFFFFFFF);

  void _captureInitialState() {
    _initialConsumptionTax = _consumptionTaxController.text.trim();
    _initialTaxRegistration = _taxRegistrationController.text.trim();
    _initialCurrency = _selectedCurrency;
    _initialDefaultDateFormat = _defaultDateFormat;
    _initialFeedbackPublish = _feedbackPublish;
    _initialStartMonth = _startMonth;
    _initialEndMonth = _endMonth;
    _initialBgColor1 = _bgColor1;
    _initialTextColor1 = _textColor1;
    _initialBgColor2 = _bgColor2;
    _initialTextColor2 = _textColor2;
    _initialBgColor3 = _bgColor3;
    _initialTextColor3 = _textColor3;
  }

  bool get _hasChanges {
    if (!_isSettingsInitialized) return false;
    if (_consumptionTaxController.text.trim() != _initialConsumptionTax) return true;
    if (_taxRegistrationController.text.trim() != _initialTaxRegistration) return true;
    if (_selectedCurrency != _initialCurrency) return true;
    if (_defaultDateFormat != _initialDefaultDateFormat) return true;
    if (_feedbackPublish != _initialFeedbackPublish) return true;
    if (_startMonth != _initialStartMonth) return true;
    if (_endMonth != _initialEndMonth) return true;
    if (_bgColor1.toARGB32() != _initialBgColor1.toARGB32()) return true;
    if (_textColor1.toARGB32() != _initialTextColor1.toARGB32()) return true;
    if (_bgColor2.toARGB32() != _initialBgColor2.toARGB32()) return true;
    if (_textColor2.toARGB32() != _initialTextColor2.toARGB32()) return true;
    if (_bgColor3.toARGB32() != _initialBgColor3.toARGB32()) return true;
    if (_textColor3.toARGB32() != _initialTextColor3.toARGB32()) return true;
    return false;
  }

  // Slack Integration Settings (Commented out)
  // final List<Map<String, dynamic>> _slackWebhooks = [
  //   {
  //     'url': 'https://hooks.slack.com/services/T00000000/B00000000/XXXXXXXXXXXXXXXXXXXXXXXX',
  //     'modules': [
  //       {
  //         'name': 'SMART PLANNER 1',
  //         'channel': 'SMART PLANNER 1',
  //         'enabled': true,
  //       },
  //       {
  //         'name': 'SMART PLANNER 1',
  //         'channel': 'SMART PLANNER 1',
  //         'enabled': false,
  //       },
  //     ],
  //   },
  // ];

  final List<String> _currencies = ['USD', 'EUR', 'GBP', 'JPY', 'CAD'];
  final List<String> _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  Color _parseColor(String? hex, Color defaultColor) {
    if (hex == null || hex.isEmpty) return defaultColor;
    try {
      final clean = hex.replaceAll('#', '').trim();
      if (clean.length == 6) {
        return Color(int.parse('FF$clean', radix: 16));
      } else if (clean.length == 8) {
        return Color(int.parse(clean, radix: 16));
      }
      return defaultColor;
    } catch (_) {
      return defaultColor;
    }
  }

  String _colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
  }

  String _getTabTitle(int index) {
    switch (index) {
      case 0:
        return 'GENERAL SETTING';
      case 1:
        return 'FINANCE & AUDIT';
      case 2:
        return 'Business Days';
      // case 2:
      //   return 'SLACK INTEGRATION';
      default:
        return 'GENERAL SETTING';
    }
  }

  void _applySiteSettings(SiteSettingData settings) {
    if (settings.japanConsumptionTax != null) {
      _consumptionTaxController.text = settings.japanConsumptionTax!;
    }
    if (settings.japanTaxRegistrationNumber != null) {
      _taxRegistrationController.text = settings.japanTaxRegistrationNumber!;
    }
    if (settings.applicableCurrency != null &&
        settings.applicableCurrency!.isNotEmpty) {
      if (!_currencies.contains(settings.applicableCurrency)) {
        _currencies.add(settings.applicableCurrency!);
      }
      _selectedCurrency = settings.applicableCurrency!;
    }
    if (settings.defaultDateFormat != null &&
        settings.defaultDateFormat!.isNotEmpty) {
      _defaultDateFormat = settings.defaultDateFormat!;
    }
    if (settings.isFeedbackReview != null) {
      _feedbackPublish = settings.isFeedbackReview == 1;
    }

    // Financial Year months
    if (settings.financialYearStart != null) {
      final startNum = int.tryParse(settings.financialYearStart!) ?? -1;
      if (startNum >= 1 && startNum <= 12) {
        _startMonth = _months[startNum - 1];
      }
    }
    if (settings.financialYearEnd != null) {
      final endNum = int.tryParse(settings.financialYearEnd!) ?? -1;
      if (endNum >= 1 && endNum <= 12) {
        _endMonth = _months[endNum - 1];
      }
    }

    // Club Utilization colors
    _bgColor1 = _parseColor(
      settings.utilizationBelow50BackgroundColor,
      _bgColor1,
    );
    _textColor1 = _parseColor(
      settings.utilizationBelow50TextColor,
      _textColor1,
    );
    _bgColor2 = _parseColor(
      settings.utilization50To75BackgroundColor,
      _bgColor2,
    );
    _textColor2 = _parseColor(
      settings.utilization50To75TextColor,
      _textColor2,
    );
    _bgColor3 = _parseColor(
      settings.utilizationAbove75BackgroundColor,
      _bgColor3,
    );
    _textColor3 = _parseColor(
      settings.utilizationAbove75TextColor,
      _textColor3,
    );

    _isSettingsInitialized = true;
    _captureInitialState();
  }

  Color _getSnackBarColor(bool isSuccess, int? statusCode) {
    if (!isSuccess) {
      if (statusCode == 422) {
        return const Color(0xFFE65100); // Amber/Orange for validation errors
      }
      return const Color(0xFFD32F2F); // Red for error
    }
    return const Color(0xFF2E7D32); // Green for success
  }

  void _showStatusSnackBar({
    required String message,
    required Color backgroundColor,
    IconData icon = Icons.error_outline_rounded,
    Duration duration = const Duration(seconds: 3),
  }) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: Colors.white, size: 20.sp),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.montserrat(
                  color: Colors.white,
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10.r),
        ),
        duration: duration,
      ),
    );
  }

  void _performBackNavigation() {
    final modalRoute = ModalRoute.of(context);
    if (modalRoute != null && !modalRoute.isFirst) {
      Navigator.of(context).pop();
    } else {
      RoleNavigationManager.navigateToScreen(
        context,
        UserRole.club,
        0,
        closeDrawer: false,
      );
    }
  }

  Future<bool?> _showDiscardChangesDialog({bool? isBusinessDays}) {
    final businessDaysState = ref.read(businessDaysControllerProvider);
    final checkBusinessDays = isBusinessDays ?? businessDaysState.hasChanges;
    final message = checkBusinessDays
        ? 'You have unsaved updates or newly added holidays. Are you sure you want to cancel your changes?'
        : 'You have unsaved changes. Are you sure you want to cancel your changes?';

    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: EdgeInsets.symmetric(horizontal: 24.w),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 340.w),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.all(20.w),
            decoration: BoxDecoration(
              color: const Color(0xFFE3F0FB),
              borderRadius: BorderRadius.circular(24.r),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: 18.w,
                    vertical: 20.h,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD7EBFC).withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(
                      color: const Color(0xFFB5DAF6),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Discard Changes?',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.onboardingActiveNavy,
                        ),
                      ),
                      SizedBox(height: 8.h),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          fontSize: 13.sp,
                          height: 1.4,
                          color: const Color(0xFF1F2D3D),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 20.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    InkWell(
                      onTap: () => Navigator.of(dialogContext).pop(false),
                      borderRadius: BorderRadius.circular(25.r),
                      child: Container(
                        width: 108.w,
                        height: 40.h,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(25.r),
                          border: Border.all(color: Colors.white, width: 1.5),
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFFF6FAFE), Color(0xFFD6E4F0)],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.12),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Text(
                          'Cancel',
                          style: GoogleFonts.poppins(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.onboardingActiveNavy,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 14.w),
                    InkWell(
                      onTap: () => Navigator.of(dialogContext).pop(true),
                      borderRadius: BorderRadius.circular(25.r),
                      child: Container(
                        width: 108.w,
                        height: 40.h,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(25.r),
                          border: Border.all(color: Colors.white, width: 1.5),
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFFFF684E), Color(0xFFEB4127)],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.14),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Text(
                          'Discard',
                          style: GoogleFonts.poppins(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _discardSiteSettingsChanges() {
    final cached = ref.read(paymentSettingsServiceProvider).value;
    if (cached != null) {
      _applySiteSettings(cached);
    }
  }

  Future<void> _switchTabWithGuard({
    required int fromIndex,
    required int toIndex,
    bool snapBackBeforePrompt = false,
  }) async {
    final businessDaysState = ref.read(businessDaysControllerProvider);
    final shouldPrompt =
        (fromIndex == 2 && toIndex != 2 && businessDaysState.hasChanges) ||
        (fromIndex != 2 && toIndex == 2 && _hasChanges);

    if (!shouldPrompt) {
      _activeTabIndex = toIndex;
      if (!snapBackBeforePrompt) {
        _tabController.animateTo(toIndex);
      }
      if (mounted) setState(() {});
      return;
    }

    _isConfirmingTabChange = true;
    if (snapBackBeforePrompt) {
      _tabController.animateTo(fromIndex);
    }

    final shouldDiscard = await _showDiscardChangesDialog(
      isBusinessDays: fromIndex == 2,
    );
    if (!mounted) {
      _isConfirmingTabChange = false;
      return;
    }

    if (shouldDiscard == true) {
      if (fromIndex == 2) {
        ref.read(businessDaysControllerProvider.notifier).discardChanges();
      } else {
        _discardSiteSettingsChanges();
      }
      _activeTabIndex = toIndex;
      _tabController.animateTo(toIndex);
    }
    _isConfirmingTabChange = false;
    setState(() {});
  }

  Future<void> _handleTabSwitch(int targetIndex) async {
    final currentIndex = _tabController.index;
    if (targetIndex == currentIndex || _isConfirmingTabChange) return;

    final businessDaysState = ref.read(businessDaysControllerProvider);
    if (businessDaysState.isSaving || _isSaving) return;

    await _switchTabWithGuard(fromIndex: currentIndex, toIndex: targetIndex);
  }

  Future<void> _handleBackNavigation() async {
    final businessDaysState = ref.read(businessDaysControllerProvider);
    if (businessDaysState.isSaving || _isSaving) return;

    final hasUnsavedChanges = businessDaysState.hasChanges || _hasChanges;
    if (!hasUnsavedChanges) {
      _performBackNavigation();
      return;
    }

    final shouldDiscard = await _showDiscardChangesDialog();
    if (shouldDiscard == true && mounted) {
      ref.read(businessDaysControllerProvider.notifier).discardChanges();
      setState(() => _allowPop = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _performBackNavigation();
        }
      });
    }
  }

  Future<void> _handleSaveBusinessDays() async {
    final businessDaysState = ref.read(businessDaysControllerProvider);
    if (businessDaysState.isSaving) return;

    if (!businessDaysState.hasChanges) {
      _showStatusSnackBar(
        message: 'No changes made to update.',
        backgroundColor: const Color(0xFF455A64),
        icon: Icons.info_outline_rounded,
        duration: const Duration(seconds: 2),
      );
      return;
    }

    if (businessDaysState.hasEmptyNewHolidayName) {
      _showStatusSnackBar(
        message: 'Please enter an event name for the added holiday.',
        backgroundColor: const Color(0xFFE65100),
        icon: Icons.error_outline_rounded,
      );
      return;
    }

    bool isLoaderVisible = false;
    try {
      AppLoader.show(context);
      isLoaderVisible = true;
      final response = await ref
          .read(businessDaysControllerProvider.notifier)
          .saveBusinessDays();
      if (isLoaderVisible && mounted) {
        AppLoader.hide(context);
        isLoaderVisible = false;
      }

      final isSuccess = response.success;
      final apiMessage = response.message.trim().isNotEmpty
          ? response.message
          : (isSuccess
              ? 'Business days settings updated successfully.'
              : 'Failed to update business days settings.');

      _showStatusSnackBar(
        message: apiMessage,
        backgroundColor: _getSnackBarColor(isSuccess, response.statusCode),
        icon: isSuccess
            ? Icons.check_circle_rounded
            : Icons.error_outline_rounded,
      );
    } on ApiException catch (e) {
      if (isLoaderVisible && mounted) {
        AppLoader.hide(context);
        isLoaderVisible = false;
      }
      final errorMsg = e.message.trim().isNotEmpty
          ? e.message
          : 'Failed to update business days settings.';
      _showStatusSnackBar(
        message: errorMsg,
        backgroundColor: _getSnackBarColor(false, e.statusCode),
      );
    } catch (e) {
      if (isLoaderVisible && mounted) {
        AppLoader.hide(context);
        isLoaderVisible = false;
      }
      final errorMsg = e.toString().replaceAll('Exception: ', '').trim();
      _showStatusSnackBar(
        message: errorMsg.isNotEmpty
            ? errorMsg
            : 'An unexpected error occurred.',
        backgroundColor: const Color(0xFFD32F2F),
      );
    } finally {
      if (isLoaderVisible && mounted) {
        AppLoader.hide(context);
      }
    }
  }

  Future<void> _handleSaveSettings() async {
    if (_isSaving) return;

    if (!_hasChanges) {
      _showStatusSnackBar(
        message: 'No changes made to update.',
        backgroundColor: const Color(0xFF455A64),
        icon: Icons.info_outline_rounded,
        duration: const Duration(seconds: 2),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final startIdx = _months.indexOf(_startMonth);
      final endIdx = _months.indexOf(_endMonth);
      final financialYearStart = startIdx != -1
          ? (startIdx + 1).toString().padLeft(2, '0')
          : null;
      final financialYearEnd = endIdx != -1
          ? (endIdx + 1).toString().padLeft(2, '0')
          : null;

      final payload = <String, dynamic>{
        'japan_consumption_tax': _consumptionTaxController.text.trim(),
        'consumption_tax': _consumptionTaxController.text.trim(),
        'japan_tax_registration_number': _taxRegistrationController.text.trim(),
        'tax_registration_number': _taxRegistrationController.text.trim(),
        'applicable_currency': _selectedCurrency,
        'default_date_format': _defaultDateFormat,
        'is_feedback_review': _feedbackPublish ? 1 : 0,
        'feedback_review': _feedbackPublish ? 1 : 0,
        'financial_year_start': financialYearStart,
        'financial_year_end': financialYearEnd,
        'utilization_below_50_background_color': _colorToHex(_bgColor1),
        'utilization_below_50_text_color': _colorToHex(_textColor1),
        'utilization_50_to_75_background_color': _colorToHex(_bgColor2),
        'utilization_50_to_75_text_color': _colorToHex(_textColor2),
        'utilization_above_75_background_color': _colorToHex(_bgColor3),
        'utilization_above_75_text_color': _colorToHex(_textColor3),
      };

      final response = await ref
          .read(paymentSettingsServiceProvider.notifier)
          .updateSettings(payload);

      final isSuccess = response.success;
      if (isSuccess) {
        _captureInitialState();
      }
      final apiMessage = response.message.trim().isNotEmpty
          ? response.message
          : (isSuccess ? 'Settings updated successfully.' : 'Failed to update settings.');

      final snackColor = _getSnackBarColor(isSuccess, response.statusCode);

      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  isSuccess ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                  color: Colors.white,
                  size: 20.sp,
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: Text(
                    apiMessage,
                    style: GoogleFonts.montserrat(
                      color: Colors.white,
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: snackColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10.r),
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        final errorMsg = e.message.trim().isNotEmpty
            ? e.message
            : 'Failed to save settings.';
        final snackColor = _getSnackBarColor(false, e.statusCode);

        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  color: Colors.white,
                  size: 20.sp,
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: Text(
                    errorMsg,
                    style: GoogleFonts.montserrat(
                      color: Colors.white,
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: snackColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10.r),
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final errorMsg = e.toString().replaceAll('Exception: ', '').trim();
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  color: Colors.white,
                  size: 20.sp,
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: Text(
                    errorMsg.isNotEmpty ? errorMsg : 'An unexpected error occurred.',
                    style: GoogleFonts.montserrat(
                      color: Colors.white,
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFFD32F2F),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10.r),
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void _onTextChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void initState() {
    super.initState();
    // _tabController = TabController(length: 3, vsync: this);
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        final newIdx = _tabController.index;
        if (newIdx != _activeTabIndex && !_isConfirmingTabChange) {
          _switchTabWithGuard(
            fromIndex: _activeTabIndex,
            toIndex: newIdx,
            snapBackBeforePrompt: true,
          );
        } else {
          setState(() {});
        }
      }
    });

    _consumptionTaxController.addListener(_onTextChanged);
    _taxRegistrationController.addListener(_onTextChanged);

    _isLoading = true;

    // Call GET API immediately when page loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchLatestSettings();
    });
  }

  Future<void> _fetchLatestSettings() async {
    try {
      final refreshed = await ref
          .read(paymentSettingsServiceProvider.notifier)
          .refreshSettings();
      if (refreshed != null && mounted) {
        setState(() {
          _applySiteSettings(refreshed);
        });
      }
    } catch (e) {
      debugPrint('Error fetching site settings on page load: $e');
      final cached = ref.read(paymentSettingsServiceProvider).value;
      if (cached != null && !_isSettingsInitialized && mounted) {
        setState(() {
          _applySiteSettings(cached);
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _consumptionTaxController.removeListener(_onTextChanged);
    _taxRegistrationController.removeListener(_onTextChanged);
    _consumptionTaxController.dispose();
    _taxRegistrationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<SiteSettingData?>>(
      paymentSettingsServiceProvider,
      (prev, next) {
        final settings = next.value;
        if (settings != null && !_isSettingsInitialized) {
          setState(() {
            _applySiteSettings(settings);
          });
        }
      },
    );

    final isBusinessDaysTab = _tabController.index == 2;
    final businessDaysState = ref.watch(businessDaysControllerProvider);
    final hasUnsavedChanges = businessDaysState.hasChanges || _hasChanges;
    final isBusySaving = businessDaysState.isSaving || _isSaving;

    return PopScope(
      canPop: _allowPop || (!hasUnsavedChanges && !isBusySaving),
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _handleBackNavigation();
      },
      child: Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFFF1F6FA),
      drawer: Drawer(
        elevation: 0,
        child: SafeArea(
          child: RoleSidebar(
            role: UserRole.club,
            selectedIndex: 10, // Settings is index 10
            edgeToEdge: true,
            onSelectIndex: (i) => RoleNavigationManager.navigateToScreen(
              context,
              UserRole.club,
              i,
            ),
            onProfileTap: () => RoleNavigationManager.navigateToProfile(
              context,
              UserRole.club,
            ),
            onSignOut: () => AuthUtils.handleLogout(context, ref),
          ),
        ),
      ),
      appBar: CustomAppBar(
        title: _getTabTitle(_tabController.index),
        role: UserRole.club,
        actionText: 'Save',
        isLoading: isBusinessDaysTab ? businessDaysState.isSaving : _isSaving,
        isActionEnabled:
            isBusinessDaysTab ? businessDaysState.hasChanges : _hasChanges,
        actionWidth: 52.w,
        actionHeight: 30.h,
        actionGradient: AppTheme.darkNavyGradient,
        onActionTap:
            isBusinessDaysTab ? _handleSaveBusinessDays : _handleSaveSettings,
        onBackTap: _handleBackNavigation,
        onMenuTap: () => _scaffoldKey.currentState?.openDrawer(),
      ),
      body: GestureDetector(
            onTap: () => FocusScope.of(context).unfocus(),
            behavior: HitTestBehavior.opaque,
            child: LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth < 768) {
                    // Mobile layout - TabBarView
                    const tabNames = [
                      'General',
                      'Finance & Audit',
                      'Business Days'
                      // 'Slack Integration',
                    ];
                    final currentTab = tabNames[
                        _tabController.index.clamp(0, tabNames.length - 1)];
                    return Column(
                      children: [
                        Padding(
                          padding: EdgeInsets.symmetric(
                              horizontal: 10.w, vertical: 8.h),
                          child: TabSelector(
                            minTabs: tabNames.length,
                            items: tabNames,
                            selectedItem: currentTab,
                            onChanged: (selected) {
                              final idx = tabNames.indexOf(selected);
                              if (idx != -1) {
                                _handleTabSwitch(idx);
                              }
                            },
                          ),
                        ),
                        Expanded(
                          child: TabBarView(
                            controller: _tabController,
                            children: [
                              _buildGeneralTab(),
                              _buildFinanceAuditTab(),
                              _buildBusinessDaysTab(),

                              // _buildSlackIntegrationTab(),
                            ],
                          ),
                        ),
                      ],
                    );
                  } else {
                    // Desktop layout - Side by side
                    return Row(
                      children: [
                        // Sidebar
                        Container(
                          width: 200,
                          color: Colors.grey[200],
                          child: Column(
                            children: [
                              const SizedBox(height: 20),
                              _buildSidebarItem('General', 0, Icons.settings),
                              _buildSidebarItem('Finance & Audit', 1, Icons.account_balance,),
                              _buildSidebarItem('Business Days', 2, Icons.calendar_month,),
                              // _buildSidebarItem(
                              //   'Slack Integration',
                              //   2,
                              //   Icons.integration_instructions,
                              // ),
                            ],
                          ),
                        ),
                        // Main content
                        Expanded(
                          child: TabBarView(
                            controller: _tabController,
                            children: [
                              _buildGeneralTab(),
                              _buildFinanceAuditTab(),
                              _buildBusinessDaysTab(),
                              // _buildSlackIntegrationTab(),
                            ],
                          ),
                        ),
                      ],
                    );
                  }
                },
              ),
            ),
      ),
    );
  }

  Widget _buildSidebarItem(String title, int index, IconData icon) {
    final isSelected = _tabController.index == index;
    return InkWell(
      onTap: () => _handleTabSwitch(index),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? Colors.blue[100] : Colors.transparent,
          border: isSelected
              ? const Border(left: BorderSide(color: Colors.blue, width: 3))
              : null,
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.blue[700] : Colors.grey[600],
              size: 20,
            ),
            const SizedBox(width: 12),
            Text(
              title,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? Colors.blue[700] : Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGeneralTab() {
    if (_isLoading) {
      return SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
        child: const CommonGeneralSettingsShimmer(),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        final refreshed = await ref
            .read(paymentSettingsServiceProvider.notifier)
            .refreshSettings();
        if (refreshed != null && mounted) {
          setState(() {
            _applySiteSettings(refreshed);
          });
        }
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
        child: Center(
          child: CommonGeneralSettingsTabCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CommonGeneralParametersCard(
                  consumptionTaxController: _consumptionTaxController,
                  taxRegistrationController: _taxRegistrationController,
                  selectedCurrency: _selectedCurrency,
                  defaultDateFormat: _defaultDateFormat,
                  currencies: _currencies,
                  onCurrencyChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedCurrency = value;
                      });
                    }
                  },
                  onDefaultDateFormatChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _defaultDateFormat = value;
                      });
                    }
                  },
                  feedbackPublish: _feedbackPublish,
                  onFeedbackPublishChanged: (val) {
                    setState(() {
                      _feedbackPublish = val;
                    });
                  },
                ),
                SizedBox(height: 10.h),
                CommonRoleUtilizationCard(
                  title: 'Club Utilization',
                  bgColor1: _bgColor1,
                  textColor1: _textColor1,
                  onBg1Changed: (c) => setState(() => _bgColor1 = c),
                  onText1Changed: (c) => setState(() => _textColor1 = c),
                  bgColor2: _bgColor2,
                  textColor2: _textColor2,
                  onBg2Changed: (c) => setState(() => _bgColor2 = c),
                  onText2Changed: (c) => setState(() => _textColor2 = c),
                  bgColor3: _bgColor3,
                  textColor3: _textColor3,
                  onBg3Changed: (c) => setState(() => _bgColor3 = c),
                  onText3Changed: (c) => setState(() => _textColor3 = c),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFinanceAuditTab() {
    if (_isLoading) {
      return SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 8.h),
        child: const CommonFinanceAuditSettingsShimmer(),
      );
    }

    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 8.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CommonFinanceAuditCard(
            startMonth: _startMonth,
            endMonth: _endMonth,
            months: _months,
            onStartMonthChanged: (value) {
              if (value != null) {
                setState(() => _startMonth = value);
              }
            },
            onEndMonthChanged: (value) {
              if (value != null) {
                setState(() => _endMonth = value);
              }
            },
            onAddPaymentMethodTap: () {
              // Add Payment Method action
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBusinessDaysTab() {
    return RefreshIndicator(
      onRefresh: () async {
        final refreshed = await ref.refresh(businessDaysProvider.future);
        if (mounted) {
          ref
              .read(businessDaysControllerProvider.notifier)
              .syncFromApi(refreshed);
        }
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
        child: Center(
          child: CommonGeneralSettingsTabCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CommonBusinessDaysSettingCard(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /*
  Widget _buildSlackIntegrationTab() {
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 8.h),
      child: CommonSlackIntegrationCard(
        webhooks: _slackWebhooks,
        onAddWebhookTap: () {
          _showAddSlackWebhookDialog();
        },
        onAddModuleTap: (webhookIndex) {
          _showAddModuleDialog(webhookIndex);
        },
        onDeleteWebhookTap: (webhookIndex) {
          setState(() {
            _slackWebhooks.removeAt(webhookIndex);
          });
        },
        onDeleteModuleTap: (webhookIndex, moduleIndex) {
          setState(() {
            _slackWebhooks[webhookIndex]['modules'].removeAt(moduleIndex);
          });
        },
        onToggleModule: (webhookIndex, moduleIndex, enabled) {
          setState(() {
            _slackWebhooks[webhookIndex]['modules'][moduleIndex]['enabled'] =
                enabled;
          });
        },
        onUrlChanged: (webhookIndex, newUrl) {
          _slackWebhooks[webhookIndex]['url'] = newUrl;
        },
        onModuleNameChanged: (webhookIndex, moduleIndex, newName) {
          _slackWebhooks[webhookIndex]['modules'][moduleIndex]['name'] = newName;
        },
        onSlackChannelChanged: (webhookIndex, moduleIndex, newChannel) {
          _slackWebhooks[webhookIndex]['modules'][moduleIndex]['channel'] =
              newChannel;
        },
      ),
    );
  }

  void _showAddSlackWebhookDialog() {
    showDialog(
      context: context,
      builder: (context) => CommonAddSlackWebhookDialog(
        onAdd: (url, moduleName, channel) {
          setState(() {
            _slackWebhooks.add({
              'url': url,
              'modules': [
                {
                  'name': moduleName,
                  'channel': channel,
                  'enabled': true,
                },
              ],
            });
          });
        },
      ),
    );
  }

  void _showAddModuleDialog(int webhookIndex) {
    showDialog(
      context: context,
      builder: (context) => CommonAddModuleDialog(
        initialWebhookUrl: _slackWebhooks[webhookIndex]['url'],
        onAdd: (moduleName, channel) {
          setState(() {
            _slackWebhooks[webhookIndex]['modules'].add({
              'name': moduleName,
              'channel': channel,
              'enabled': true,
            });
          });
        },
      ),
    );
  }
  */
}