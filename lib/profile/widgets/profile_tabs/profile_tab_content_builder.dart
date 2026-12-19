import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:smart_sports/auth/repository/auth_repository.dart';
import 'package:smart_sports/shared/widgets/form/profile_city_search_field.dart';
import 'package:smart_sports/shared/widgets/form/profile_phone_code_dropdown.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/core/constants/registration_constants.dart';
import 'package:smart_sports/core/services/storage_service.dart';
import 'package:smart_sports/core/utils/validators.dart';
import 'package:smart_sports/shared/widgets/change_password_dialog.dart';

import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/shared/widgets/snack_bar_utils.dart';
import 'package:smart_sports/core/utils/app_date_utils.dart';
import 'package:smart_sports/core/widgets/loading_widget.dart';

// Profile Tab Content Builder
class ProfileTabContentBuilder extends StatefulWidget {
  final Color roleColor;
  final bool isMobile;
  final bool isEditMode;
  final ValueChanged<bool>? onEditModeChanged;
  final TextEditingController firstNameController;
  final TextEditingController lastNameController;
  final TextEditingController passwordController;
  final TextEditingController addressLine1Controller;
  final TextEditingController addressLine2Controller;
  final TextEditingController cityController;
  final TextEditingController pincodeController;
  final TextEditingController companyNameController;
  final TextEditingController designationController;
  final TextEditingController departmentController;
  final TextEditingController telephoneController;
  final TextEditingController faxController;
  final TextEditingController mobileController;
  final TextEditingController websiteController;
  final String selectedTelephoneCode;
  final String selectedFaxCode;
  final String selectedMobileCode;
  final ValueChanged<String> onTelephoneCodeChanged;
  final ValueChanged<String> onFaxCodeChanged;
  final ValueChanged<String> onMobileCodeChanged;
  final TextEditingController stateController;
  final TextEditingController countryController;
  final String roleLabel;
  final String userEmail;
  final String? profileImageUrl;
  final Future<void> Function(File)? onImageUpload;
  final Future<void> Function()? onImageRemove;

  /// When true, the inline Edit/Save button is hidden (e.g. when Edit is in the app bar).
  final bool hideInlineEditButton;

  /// Optional content rendered inside Personal Details right below Date Format.
  final Widget? personalDetailsExtraContent;

  final Widget? extraContent;

  /// Title for the extra content section divider pill (defaults to "Preferences").
  final String? extraSectionTitle;

  /// Whether to display the section divider pill above extraContent.
  final bool showExtraSectionDivider;

  /// Current timezone identifier (e.g. "Asia/Kolkata"). Used to pre-select.
  final String? initialTimeZone;

  /// Called with the new timezone identifier whenever the user changes it.
  final ValueChanged<String?>? onTimeZoneChanged;

  /// Optional controller for the user's default date format.
  final TextEditingController? dateFormatController;

  /// Current default date format string (e.g. "DD MM d, yy" or "dd-mm-yyyy").
  final String? initialDateFormat;

  /// Called when the user picks a new date format from the bottom sheet.
  final ValueChanged<String?>? onDateFormatChanged;

  const ProfileTabContentBuilder({
    super.key,
    required this.roleColor,
    required this.isMobile,
    this.isEditMode = true,
    this.onEditModeChanged,
    required this.firstNameController,
    required this.lastNameController,
    required this.passwordController,
    required this.addressLine1Controller,
    required this.addressLine2Controller,
    required this.cityController,
    required this.pincodeController,
    required this.companyNameController,
    required this.designationController,
    required this.departmentController,
    required this.telephoneController,
    required this.faxController,
    required this.mobileController,
    required this.websiteController,
    required this.stateController,
    required this.countryController,
    required this.selectedTelephoneCode,
    required this.selectedFaxCode,
    required this.selectedMobileCode,
    required this.onTelephoneCodeChanged,
    required this.onFaxCodeChanged,
    required this.onMobileCodeChanged,
    required this.roleLabel,
    required this.userEmail,
    this.profileImageUrl,
    this.onImageUpload,
    this.onImageRemove,
    this.hideInlineEditButton = true,
    this.personalDetailsExtraContent,
    this.extraContent,
    this.extraSectionTitle = 'Preferences',
    this.showExtraSectionDivider = true,
    this.initialTimeZone,
    this.onTimeZoneChanged,
    this.dateFormatController,
    this.initialDateFormat,
    this.onDateFormatChanged,
  });

  @override
  State<ProfileTabContentBuilder> createState() =>
      _ProfileTabContentBuilderState();
}

class _ProfileTabContentBuilderState extends State<ProfileTabContentBuilder> {
  File? _localImageFile;
  Map<String, String> _authHeaders = {};

  List<TimeZoneItem> _timeZones = [];
  TimeZoneItem? _selectedTimeZone;
  bool _timeZonesLoading = false;

  @override
  void initState() {
    super.initState();
    _loadAuthToken();
    _loadTimeZones();
    widget.countryController.addListener(_onCountryChanged);
  }

  @override
  void didUpdateWidget(ProfileTabContentBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.countryController != widget.countryController) {
      oldWidget.countryController.removeListener(_onCountryChanged);
      widget.countryController.addListener(_onCountryChanged);
    }
    // Re-match selected timezone if initialTimeZone changed (e.g. after profile loads)
    if (oldWidget.initialTimeZone != widget.initialTimeZone &&
        _timeZones.isNotEmpty) {
      _matchTimeZone();
    }
  }

  @override
  void dispose() {
    widget.countryController.removeListener(_onCountryChanged);
    super.dispose();
  }

  void _onCountryChanged() {
    if (_timeZones.isEmpty) return;
    final country = widget.countryController.text.trim();
    if (country.isEmpty) return;

    String? tzId = RegistrationConstants.countryToTimeZone[country];
    if (tzId == null) {
      final lower = country.toLowerCase();
      for (final e in RegistrationConstants.countryToTimeZone.entries) {
        if (e.key.toLowerCase() == lower) {
          tzId = e.value;
          break;
        }
      }
    }

    TimeZoneItem? match;
    if (tzId != null) {
      match = _timeZones.cast<TimeZoneItem?>().firstWhere(
        (tz) => tz!.timeZone == tzId,
        orElse: () => null,
      );
    }
    if (match == null && _timeZones.isNotEmpty) match = _timeZones.first;

    if (mounted && match != null && match != _selectedTimeZone) {
      setState(() => _selectedTimeZone = match);
      widget.onTimeZoneChanged?.call(match.timeZone);
    }
  }

  Future<void> _loadAuthToken() async {
    final token = await StorageService().getString('auth_token');
    if (token != null && mounted) {
      setState(() {
        _authHeaders = {'Authorization': 'Bearer $token'};
      });
    }
  }

  Future<void> _loadTimeZones() async {
    if (_timeZonesLoading) return;
    setState(() => _timeZonesLoading = true);
    try {
      final list = await AuthRepository().getTimeZones();
      if (mounted) {
        setState(() {
          _timeZones = list;
          _timeZonesLoading = false;
        });
        _matchTimeZone();
        // If initialTimeZone was empty/unset, fall back to auto-matching from country.
        // Also handles the case where the user selected a city before timezones finished loading.
        if (_selectedTimeZone == null) {
          _onCountryChanged();
        }
      }
    } catch (_) {
      if (mounted) setState(() => _timeZonesLoading = false);
    }
  }

  void _matchTimeZone() {
    final identifier = widget.initialTimeZone;
    if (identifier == null || identifier.isEmpty) return;
    final match = _timeZones.cast<TimeZoneItem?>().firstWhere(
      (tz) => tz!.timeZone == identifier,
      orElse: () => null,
    );
    if (mounted) setState(() => _selectedTimeZone = match);
  }

  // Getters so helper methods can reference these without widget. prefix
  Color get roleColor => widget.roleColor;

  bool get isMobile => widget.isMobile;

  bool get isEditMode => true;

  String? get profileImageUrl => widget.profileImageUrl;

  TextEditingController get firstNameController => widget.firstNameController;

  TextEditingController get lastNameController => widget.lastNameController;

  TextEditingController get passwordController => widget.passwordController;

  TextEditingController get addressLine1Controller =>
      widget.addressLine1Controller;

  TextEditingController get addressLine2Controller =>
      widget.addressLine2Controller;

  TextEditingController get cityController => widget.cityController;

  TextEditingController get stateController => widget.stateController;

  TextEditingController get countryController => widget.countryController;

  TextEditingController get pincodeController => widget.pincodeController;

  TextEditingController get companyNameController =>
      widget.companyNameController;

  TextEditingController get designationController =>
      widget.designationController;

  TextEditingController get departmentController => widget.departmentController;

  TextEditingController get telephoneController => widget.telephoneController;

  String get selectedTelephoneCode => widget.selectedTelephoneCode;

  ValueChanged<String> get onTelephoneCodeChanged =>
      widget.onTelephoneCodeChanged;

  TextEditingController get faxController => widget.faxController;

  String get selectedFaxCode => widget.selectedFaxCode;

  ValueChanged<String> get onFaxCodeChanged => widget.onFaxCodeChanged;

  TextEditingController get mobileController => widget.mobileController;

  String get selectedMobileCode => widget.selectedMobileCode;

  ValueChanged<String> get onMobileCodeChanged => widget.onMobileCodeChanged;

  TextEditingController get websiteController => widget.websiteController;

  String get roleLabel => widget.roleLabel;

  String get userEmail => widget.userEmail;

  bool get hideInlineEditButton => widget.hideInlineEditButton;

  ValueChanged<bool>? get onEditModeChanged => widget.onEditModeChanged;

  Widget? get extraContent => widget.extraContent;

  Future<void> _handleImagePick(BuildContext context) async {
    if (widget.onImageUpload == null) return;
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
        maxWidth: 1024,
        maxHeight: 1024,
      );

      if (image != null) {
        setState(() => _localImageFile = File(image.path));

        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Uploading image...')));
        }

        await widget.onImageUpload!(File(image.path));

        if (context.mounted) {
          SnackBarUtils.showSuccess(
            context,
            message: 'Image uploaded successfully',
          );
        }
      }
    } catch (e) {
      setState(() => _localImageFile = null);
      if (context.mounted) {
        final message = e
            .toString()
            .replaceAll('Exception: ', '')
            .replaceAll('ApiException: ', '');
        SnackBarUtils.showError(context, message: 'Upload failed: $message');
      }
    }
  }

  Future<void> _handleRemoveImage(BuildContext context) async {
    if (widget.onImageRemove == null) return;

    // Confirm removal
    final verify = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Photo'),
        content: const Text(
          'Are you sure you want to remove your profile photo?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (verify != true) return;

    if (context.mounted) AppLoader.show(context);
    try {
      setState(() => _localImageFile = null);

      await widget.onImageRemove!();

      if (context.mounted) {
        SnackBarUtils.showSuccess(
          context,
          message: 'Image removed successfully',
        );
      }
    } catch (e) {
      if (context.mounted) {
        SnackBarUtils.showError(context, message: 'Failed to remove: $e');
      }
    } finally {
      if (context.mounted) {
        AppLoader.hide(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final states = [
      'New York',
      'California',
      'Texas',
      'Florida',
      'Illinois',
      'Maharashtra',
      'Karnataka',
      'Delhi',
    ];
    final countries = [
      'United States',
      'Canada',
      'United Kingdom',
      'Australia',
      'India',
    ];
    final countryCodes = ['+1', '+44', '+91', '+61', '+86'];

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          // Single Unified Outer Card Container matching reference image
          Container(
            decoration: BoxDecoration(
              gradient: AppTheme.userCardGradient,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white, width: 1.0),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Basic Information Section
                _buildBasicInfoSection(context),

                // Personal Details Section Divider
                _buildPillSectionDivider('Personal Details'),
                const SizedBox(height: 12),

                // Personal Details Section Content
                _buildPersonalDetailsSection(states, countries),

                // Company Details Section Divider
                _buildPillSectionDivider('Company Details'),
                const SizedBox(height: 12),

                // Company Details Section Content
                _buildCompanyDetailsSection(countryCodes),

                // Extra Content (if present)
                if (extraContent != null) ...[
                  if (widget.showExtraSectionDivider) ...[
                    _buildPillSectionDivider(
                      widget.extraSectionTitle ?? 'Preferences',
                    ),
                    const SizedBox(height: 12),
                  ] else
                    const SizedBox(height: 8),
                  extraContent!,
                ],
              ],
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    ),
    );
  }

  Widget _buildPillSectionDivider(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18.0),
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          Container(
            height: 3.0,
            decoration: const BoxDecoration(
              gradient: AppTheme.sectionDividerLineGradient,
            ),
          ),
          Container(
            margin: const EdgeInsets.only(left: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(50),
              boxShadow: const [AppTheme.sectionHeaderPillShadow],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(50),
              child: Stack(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 3,
                    ),
                    decoration: const BoxDecoration(
                      gradient: AppTheme.sectionHeaderPillGradient,
                    ),
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.profileCardText,
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient:
                              AppTheme.sectionHeaderPillInnerShadowGradient,
                        ),
                      ),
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

  Widget _buildBasicInfoSection(BuildContext context) {
    final fullName = [
      firstNameController.text.trim(),
      lastNameController.text.trim(),
    ].where((s) => s.isNotEmpty).join(' ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top Row: Avatar on Left, Name on Right (Dynamic height matching)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildAvatarBox(context),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isEditMode) ...[
                      ProfileCardFormField(
                        label: 'First Name',
                        controller: firstNameController,
                        enabled: true,
                        isRequired: true,
                        validator: (v) =>
                            Validators.required(v, field: 'First Name'),
                      ),
                      const SizedBox(height: 8),
                      ProfileCardFormField(
                        label: 'Last Name',
                        controller: lastNameController,
                        enabled: true,
                        isRequired: true,
                        validator: (v) =>
                            Validators.required(v, field: 'Last Name'),
                      ),
                    ] else
                      ProfileCardFormField(
                        label: 'User Name',
                        value: fullName.isEmpty ? 'N/A' : fullName,
                        enabled: false,
                        readOnly: true,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        ProfileCardFormField(
          label: 'Role',
          value: roleLabel,
          enabled: false,
          readOnly: true,
        ),
        const SizedBox(height: 8),
        // Middle Row: Email on Left, Password on Right
        Row(
          children: [
            Expanded(
              child: Tooltip(
                message: userEmail,
                triggerMode: TooltipTriggerMode.tap,
                showDuration: const Duration(seconds: 3),
                child: ProfileCardFormField(
                  label: 'Email',
                  value: userEmail,
                  enabled: false,
                  readOnly: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ProfileCardFormField(
                label: 'Password',
                controller: passwordController,
                enabled: false,
                readOnly: true,
                obscureText: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Bottom Row: Change Password Button on Right
        Align(
          alignment: Alignment.centerRight,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => ChangePasswordDialog.show(context),
              borderRadius: BorderRadius.circular(24),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  gradient: AppTheme.darkNavyGradient,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [AppTheme.changePasswordBtnShadow],
                ),
                child: const Text(
                  'Change Password',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAvatarBox(BuildContext context) {
    const avatarSize = 96.0;
    return GestureDetector(
      onTap: () => _onAvatarTap(context),
      child: Container(
        width: 124,
        height: double.infinity,
        decoration: BoxDecoration(
          color: AppTheme.profileCardBackground,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: Colors.white, width: 1.0),
        ),
        padding: const EdgeInsets.all(6),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: avatarSize,
              height: avatarSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: ClipOval(
                child: _localImageFile != null
                    ? Image.file(
                        _localImageFile!,
                        fit: BoxFit.cover,
                        width: avatarSize,
                        height: avatarSize,
                      )
                    : profileImageUrl != null && profileImageUrl!.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: profileImageUrl!,
                        httpHeaders: _authHeaders,
                        fit: BoxFit.cover,
                        width: avatarSize,
                        height: avatarSize,
                        placeholder: (context, url) => const Center(
                          child: ThemeRotatingLoader(size: 24, strokeWidth: 2),
                        ),
                        errorWidget: (context, url, error) => Center(
                          child: Icon(
                            Icons.person,
                            size: avatarSize * 0.5,
                            color: const Color(0xFF24344B),
                          ),
                        ),
                      )
                    : Center(
                        child: Icon(
                          Icons.person,
                          size: avatarSize * 0.5,
                          color: const Color(0xFF24344B),
                        ),
                      ),
              ),
            ),
            if (isEditMode)
              Positioned(
                right: 4,
                bottom: 4,
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [AppTheme.profileAvatarBadgeShadow],
                  ),
                  child: const Icon(
                    Icons.camera_alt,
                    size: 14,
                    color: Color(0xFF24344B),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _onAvatarTap(BuildContext context) {
    if (!isEditMode) return;
    if (widget.onImageRemove != null &&
        ((profileImageUrl != null && profileImageUrl!.isNotEmpty) ||
            _localImageFile != null)) {
      showModalBottomSheet(
        context: context,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (ctx) => SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Choose Photo'),
                onTap: () {
                  Navigator.pop(ctx);
                  _handleImagePick(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text(
                  'Remove Photo',
                  style: TextStyle(color: Colors.red),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _handleRemoveImage(context);
                },
              ),
            ],
          ),
        ),
      );
    } else {
      _handleImagePick(context);
    }
  }

  Widget _buildPersonalDetailsSection(
    List<String> states,
    List<String> countries,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProfileCardFormField(
          label: 'Address Line 1',
          hint: 'Enter Address Line 1',
          controller: addressLine1Controller,
          enabled: isEditMode,
          isRequired: true,
          validator: (v) => Validators.addressLine(v, field: 'Address Line 1'),
        ),
        const SizedBox(height: 8),
        ProfileCardFormField(
          label: 'Address Line 2',
          hint: 'Enter Address Line 2',
          controller: addressLine2Controller,
          enabled: isEditMode,
        ),
        const SizedBox(height: 8),

        // City & State Row
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: isEditMode
                  ? ProfileCardFormField(
                      label: 'City',
                      isRequired: true,
                      controller: cityController,
                      validator: (v) => Validators.required(
                        cityController.text,
                        field: 'City',
                      ),
                      child: ProfileCitySearchField(
                        cityController: cityController,
                        stateController: stateController,
                        countryController: countryController,
                        enabled: isEditMode,
                        isCardStyle: true,
                        label: null,
                      ),
                    )
                  : ProfileCardFormField(
                      label: 'City',
                      hint: 'Enter City',
                      controller: cityController,
                      enabled: false,
                    ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ProfileCardFormField(
                label: 'State',
                hint: 'Enter State',
                controller: stateController,
                enabled: false,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Pin Code & Country Row
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ProfileCardFormField(
                label: 'Pin Code',
                hint: 'Enter Pin Code',
                controller: pincodeController,
                enabled: isEditMode,
                isRequired: true,
                keyboardType: TextInputType.number,
                validator: (v) =>
                    Validators.zipCode(v, isRequired: true, field: 'Pin Code'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ProfileCardFormField(
                label: 'Country',
                hint: 'Enter Country',
                controller: countryController,
                enabled: false,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Time Zone Field
        _buildTimeZoneField(),
        const SizedBox(height: 8),

        // Date Field
        _buildDateFormatField(),

        if (widget.personalDetailsExtraContent != null) ...[
          const SizedBox(height: 12),
          widget.personalDetailsExtraContent!,
        ],
      ],
    );
  }

  Widget _buildTimeZoneField() {
    final label =
        _selectedTimeZone?.displayName ?? widget.initialTimeZone ?? '';
    return ProfileCardFormField(
      label: 'Time Zone',
      hint: 'Enter Time Zone',
      value: label,
      enabled: false,
      readOnly: true,
    );
  }

  Widget _buildDateFormatField() {
    final formatText = widget.dateFormatController?.text.isNotEmpty == true
        ? widget.dateFormatController!.text
        : (widget.initialDateFormat?.isNotEmpty == true
              ? widget.initialDateFormat!
              : AppDateUtils.defaultFormatString);

    final displayLabel = AppDateUtils.getDisplayLabel(formatText);

    return GestureDetector(
      onTap: isEditMode
          ? () async {
              FocusScope.of(context).unfocus();
              final selected = await AppDateUtils.showDateFormatSelectionSheet(
                context: context,
                currentFormat: formatText,
              );
              if (selected != null && selected.isNotEmpty) {
                final apiFormat = AppDateUtils.getApiFormat(selected);
                if (widget.dateFormatController != null) {
                  widget.dateFormatController!.text = apiFormat;
                }
                widget.onDateFormatChanged?.call(apiFormat);
                if (mounted) setState(() {});
              }
            }
          : null,
      child: ProfileCardFormField(
        label: 'Date Format',
        hint: 'Select Date Format',
        value: displayLabel,
        enabled: isEditMode,
        readOnly: true,
      ),
    );
  }

  Widget _buildCompanyDetailsSection(List<String> countryCodes) {
    final teleDisplay = _formatPhone(
      selectedTelephoneCode,
      telephoneController.text,
    );
    final faxDisplay = _formatPhone(selectedFaxCode, faxController.text);
    final mobileDisplay = _formatPhone(
      selectedMobileCode,
      mobileController.text,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProfileCardFormField(
          label: 'Company Name',
          hint: 'Enter Company Name',
          controller: companyNameController,
          enabled: isEditMode,
        ),
        const SizedBox(height: 8),

        // Designation & Department Row
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ProfileCardFormField(
                label: 'Designation',
                hint: 'Enter Designation',
                controller: designationController,
                enabled: isEditMode,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ProfileCardFormField(
                label: 'Department',
                hint: 'Enter Department',
                controller: departmentController,
                enabled: isEditMode,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Telephone & Fax Row
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: isEditMode
                  ? _buildPhoneCardField(
                      label: 'Telephone',
                      controller: telephoneController,
                      code: selectedTelephoneCode,
                      onCodeChanged: onTelephoneCodeChanged,
                      hint: 'Enter Telephone',
                    )
                  : Tooltip(
                      message: teleDisplay,
                      triggerMode: TooltipTriggerMode.tap,
                      showDuration: const Duration(seconds: 3),
                      child: ProfileCardFormField(
                        label: 'Telephone',
                        hint: 'Enter Telephone',
                        value: teleDisplay,
                        enabled: false,
                      ),
                    ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: isEditMode
                  ? _buildPhoneCardField(
                      label: 'Fax',
                      controller: faxController,
                      code: selectedFaxCode,
                      onCodeChanged: onFaxCodeChanged,
                      hint: 'Enter Fax',
                    )
                  : Tooltip(
                      message: faxDisplay,
                      triggerMode: TooltipTriggerMode.tap,
                      showDuration: const Duration(seconds: 3),
                      child: ProfileCardFormField(
                        label: 'Fax',
                        hint: 'Enter Fax',
                        value: faxDisplay,
                        enabled: false,
                      ),
                    ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Mobile & Website Row
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: isEditMode
                  ? _buildPhoneCardField(
                      label: 'Mobile',
                      controller: mobileController,
                      code: selectedMobileCode,
                      onCodeChanged: onMobileCodeChanged,
                      hint: 'Enter Mobile',
                      isRequired: true,
                    )
                  : Tooltip(
                      message: mobileDisplay,
                      triggerMode: TooltipTriggerMode.tap,
                      showDuration: const Duration(seconds: 3),
                      child: ProfileCardFormField(
                        label: 'Mobile',
                        hint: 'Enter Mobile',
                        value: mobileDisplay,
                        enabled: false,
                      ),
                    ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Tooltip(
                message: websiteController.text.trim(),
                triggerMode: isEditMode
                    ? TooltipTriggerMode.longPress
                    : TooltipTriggerMode.tap,
                showDuration: const Duration(seconds: 3),
                child: ProfileCardFormField(
                  label: 'Website',
                  hint: 'Enter Website',
                  controller: websiteController,
                  enabled: isEditMode,
                  keyboardType: TextInputType.url,
                  validator: isEditMode ? Validators.url : null,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _formatPhone(String code, String number) {
    final trimmedNumber = number.trim();
    if (trimmedNumber.isEmpty) return '';
    final trimmedCode = code.trim();
    if (trimmedCode.isEmpty) return trimmedNumber;
    return '$trimmedCode $trimmedNumber';
  }

  Widget _buildPhoneCardField({
    required String label,
    required TextEditingController controller,
    required String code,
    required ValueChanged<String> onCodeChanged,
    required String hint,
    bool isRequired = false,
    String? Function(String?)? validator,
  }) {
    final effectiveValidator =
        validator ??
        (isRequired
            ? (String? v) =>
                  Validators.requiredPhone(v, field: label, countryCode: code)
            : (String? v) =>
                  Validators.phone(v, field: label, countryCode: code));

    return ProfileCardFormField(
      label: label,
      isRequired: isRequired,
      controller: controller,
      validator: effectiveValidator,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ProfilePhoneCodeDropdown(
            value: code.isNotEmpty ? code : null,
            onChanged: (v) {
              if (v != null) onCodeChanged(v);
            },
            enabled: isEditMode,
            isPrefix: true,
          ),
          const SizedBox(width: 2),
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: TextInputType.phone,
              enabled: isEditMode,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.profileCardText,
              ),
              decoration: InputDecoration(
                filled: false,
                fillColor: Colors.transparent,
                isDense: true,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                hintText: hint,
                hintStyle: const TextStyle(
                  color: AppTheme.profileCardHintText,
                  fontSize: 13,
                  fontWeight: FontWeight.normal,
                ),
              ),
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileCardFormField extends StatefulWidget {
  final String label;
  final String? hint;
  final TextEditingController? controller;
  final String? value;
  final bool enabled;
  final bool readOnly;
  final bool obscureText;
  final bool isRequired;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;
  final Widget? child;

  const ProfileCardFormField({
    super.key,
    required this.label,
    this.hint,
    this.controller,
    this.value,
    this.enabled = true,
    this.readOnly = false,
    this.obscureText = false,
    this.isRequired = false,
    this.keyboardType = TextInputType.text,
    this.validator,
    this.child,
  });

  @override
  State<ProfileCardFormField> createState() => _ProfileCardFormFieldState();
}

class _ProfileCardFormFieldState extends State<ProfileCardFormField> {
  final GlobalKey<FormFieldState<String>> _fieldKey =
      GlobalKey<FormFieldState<String>>();

  @override
  void initState() {
    super.initState();
    widget.controller?.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant ProfileCardFormField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_onControllerChanged);
      widget.controller?.addListener(_onControllerChanged);
    }
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) {
      _fieldKey.currentState?.didChange(widget.controller?.text);
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final effectiveValidator =
        widget.validator ??
        (widget.isRequired
            ? (String? v) {
                final val = widget.controller != null
                    ? widget.controller!.text
                    : (widget.value ?? v ?? '');
                if (val.trim().isEmpty) {
                  return 'Please enter ${widget.label}';
                }
                return null;
              }
            : null);

    final displayValue =
        widget.value ??
        (widget.controller != null ? widget.controller!.text : '');
    final effectiveHint = widget.hint ?? 'Enter ${widget.label}';

    if (effectiveValidator == null) {
      return _buildCardContainer(
        context: context,
        displayValue: displayValue,
        effectiveHint: effectiveHint,
        hasError: false,
      );
    }

    return FormField<String>(
      key: _fieldKey,
      initialValue: displayValue,
      validator: (v) {
        final valToValidate = widget.controller != null
            ? widget.controller!.text
            : (widget.value ?? v ?? '');
        return effectiveValidator(valToValidate);
      },
      autovalidateMode: AutovalidateMode.onUserInteraction,
      builder: (FormFieldState<String> state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildCardContainer(
              context: context,
              displayValue: displayValue,
              effectiveHint: effectiveHint,
              hasError: state.hasError,
              onChanged: (val) => state.didChange(val),
            ),
            if (state.hasError && state.errorText != null)
              Padding(
                padding: const EdgeInsets.only(top: 4, left: 6),
                child: Text(
                  state.errorText!,
                  style: const TextStyle(
                    color: Colors.red,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildCardContainer({
    required BuildContext context,
    required String displayValue,
    required String effectiveHint,
    required bool hasError,
    ValueChanged<String>? onChanged,
  }) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 46),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.profileCardBackground,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: hasError ? Colors.red : Colors.white,
          width: hasError ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          RichText(
            text: TextSpan(
              text: widget.label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppTheme.profileCardText,
              ),
              children: [
                if (widget.isRequired && widget.enabled && !widget.readOnly)
                  const TextSpan(
                    text: ' *',
                    style: TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          if (widget.child != null)
            widget.child!
          else if (widget.enabled &&
              !widget.readOnly &&
              widget.controller != null)
            TextField(
              controller: widget.controller,
              enabled: widget.enabled,
              readOnly: widget.readOnly,
              obscureText: widget.obscureText,
              keyboardType: widget.keyboardType,
              onChanged: onChanged,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.profileCardText,
              ),
              decoration: InputDecoration(
                filled: false,
                fillColor: Colors.transparent,
                isDense: true,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                hintText: effectiveHint,
                hintStyle: const TextStyle(
                  color: AppTheme.profileCardHintText,
                  fontSize: 13,
                  fontWeight: FontWeight.normal,
                ),
              ),
            )
          else
            Text(
              displayValue.trim().isEmpty
                  ? effectiveHint
                  : (widget.obscureText ? '••••••••' : displayValue),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: displayValue.trim().isEmpty
                    ? FontWeight.normal
                    : FontWeight.w600,
                color: displayValue.trim().isEmpty
                    ? AppTheme.profileCardHintText
                    : (widget.enabled
                          ? AppTheme.profileCardText
                          : Colors.grey.shade700),
              ),
            ),
        ],
      ),
    );
  }
}
