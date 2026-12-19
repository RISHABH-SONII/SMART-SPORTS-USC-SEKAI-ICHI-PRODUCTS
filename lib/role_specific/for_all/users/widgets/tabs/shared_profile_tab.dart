import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/shared/widgets/role_sidebar_theme.dart';
import 'package:smart_sports/role_specific/for_all/users/providers/common_users_provider.dart';

import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:smart_sports/auth/repository/auth_repository.dart';
import 'package:smart_sports/shared/widgets/form/phone_code_dropdown.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/role_specific/for_all/users/models/common_user_profile_model.dart';
import 'package:smart_sports/shared/widgets/section_header_with_line.dart';
import 'package:smart_sports/shared/widgets/custom_add_user_field.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/role_specific/for_all/users/widgets/common_user_card_shimmer.dart';
import 'package:smart_sports/core/utils/validators.dart';

class SharedProfileTab extends ConsumerStatefulWidget {
  final UserRole role;
  final int? userId;
  final String? defaultRoleName;
  final bool? isEditMode;

  const SharedProfileTab({
    super.key,
    required this.role,
    this.userId,
    this.defaultRoleName,
    this.isEditMode,
  });

  @override
  ConsumerState<SharedProfileTab> createState() => SharedProfileTabState();
}

class SharedProfileTabState extends ConsumerState<SharedProfileTab> {
  final _formKey = GlobalKey<FormState>();

  // Form controllers
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _roleController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final TextEditingController _addressLine1Controller = TextEditingController();
  final TextEditingController _addressLine2Controller = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _stateController = TextEditingController();
  final TextEditingController _postalCodeController = TextEditingController();
  final TextEditingController _countryController = TextEditingController();
  final TextEditingController _companyNameController = TextEditingController();
  final TextEditingController _designationController = TextEditingController();
  final TextEditingController _departmentController = TextEditingController();
  final TextEditingController _telephoneController = TextEditingController();
  final TextEditingController _faxController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _websiteController = TextEditingController();

  // Form state
  final AuthRepository _authRepository = AuthRepository();
  bool _isCityLoading = false;
  String _selectedTelephoneCountry = '+91';
  String _selectedFaxCountry = '+91';
  String _selectedMobileCountry = '+91';

  File? _profileImage;
  bool _isSubmitting = false;
  bool _isEditMode = false;
  bool _hasPrefilled = false;
  Map<String, String> _fieldErrors = {};

  bool get isSubmitting => _isSubmitting;
  bool get isEditMode => _isEditMode;

  Future<bool> submitForm() async {
    final theme = RoleSidebarThemes.of(widget.role);
    final accentColor = theme.background.colors.last;
    return await _submitForm(accentColor);
  }

  void cancelEdit() {
    setState(() {
      _isEditMode = false;
      _passwordController.clear();
      _confirmPasswordController.clear();
      _hasPrefilled = false;
    });
  }

  @override
  void initState() {
    super.initState();
    _isEditMode = widget.isEditMode ?? (widget.userId == null);
    if (widget.defaultRoleName == 'Admin' ||
        widget.defaultRoleName == 'Employee') {
      _roleController.text = widget.defaultRoleName!;
    } else {
      _roleController.text = _getDefaultRoleText(widget.role);
    }
  }

  @override
  void didUpdateWidget(SharedProfileTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isEditMode != null && widget.isEditMode != oldWidget.isEditMode) {
      setState(() {
        _isEditMode = widget.isEditMode!;
      });
    }
    if (oldWidget.role != widget.role ||
        oldWidget.defaultRoleName != widget.defaultRoleName) {
      if (widget.defaultRoleName == 'Admin' ||
          widget.defaultRoleName == 'Employee') {
        _roleController.text = widget.defaultRoleName!;
      } else {
        _roleController.text = _getDefaultRoleText(widget.role);
      }
    }
  }

  void _prefillData(CommonUserProfileModel user) {
    final firstName = user.firstname ?? '';
    final lastName = user.lastname ?? '';
    _firstNameController.text = [
      firstName,
      lastName,
    ].where((s) => s.isNotEmpty).join(' ');
    _lastNameController.text = lastName; // Keep it updated just in case
    _emailController.text = user.loginEmail ?? '';

    if (user.role != null && user.role!.isNotEmpty) {
      _roleController.text = user.role!;
    }

    _addressLine1Controller.text = user.addressLine1 ?? '';
    _addressLine2Controller.text = user.addressLine2 ?? '';
    _cityController.text = user.city ?? '';
    _stateController.text = user.state ?? '';
    _postalCodeController.text = user.zipCode ?? '';
    _countryController.text = user.country ?? '';

    _companyNameController.text = user.companyName ?? '';
    _designationController.text = user.designation ?? '';
    _departmentController.text = user.department ?? '';

    _websiteController.text = user.companyWebsite ?? '';

    _telephoneController.text = user.officePhone ?? '';
    if (user.officePhoneExt != null && user.officePhoneExt!.isNotEmpty) {
      final code = user.officePhoneExt!.trim();
      _selectedTelephoneCountry = code.startsWith('+') ? code : '+$code';
    }

    _faxController.text = user.faxNumber ?? '';
    if (user.faxCodeExt != null && user.faxCodeExt!.isNotEmpty) {
      final code = user.faxCodeExt!.trim();
      _selectedFaxCountry = code.startsWith('+') ? code : '+$code';
    }

    _mobileController.text = user.mobilePhone ?? '';
    if (user.mobilePhoneExt != null && user.mobilePhoneExt!.isNotEmpty) {
      final code = user.mobilePhoneExt!.trim();
      _selectedMobileCountry = code.startsWith('+') ? code : '+$code';
    }
  }

  String _getDefaultRoleText(UserRole role) {
    switch (role) {
      case UserRole.club:
        return 'Club';
      case UserRole.coach:
        return 'Coach';
      case UserRole.corporate:
        return 'Corporate';
      case UserRole.freelancer:
        return 'Freelancer';
      case UserRole.merchandiser:
        return 'Merchandiser';
      case UserRole.member:
        return 'Member';
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _roleController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _addressLine1Controller.dispose();
    _addressLine2Controller.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _postalCodeController.dispose();
    _countryController.dispose();
    _companyNameController.dispose();
    _designationController.dispose();
    _departmentController.dispose();
    _telephoneController.dispose();
    _faxController.dispose();
    _mobileController.dispose();
    _websiteController.dispose();
    super.dispose();
  }

  void _showImagePickerOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  'Select Photo',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: Colors.black87),
                title: Text('Photo Library', style: GoogleFonts.poppins()),
                onTap: () async {
                  Navigator.of(context).pop();
                  final XFile? image = await ImagePicker().pickImage(
                    source: ImageSource.gallery,
                  );
                  if (image != null) {
                    setState(() => _profileImage = File(image.path));
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera, color: Colors.black87),
                title: Text('Camera', style: GoogleFonts.poppins()),
                onTap: () async {
                  Navigator.of(context).pop();
                  final XFile? image = await ImagePicker().pickImage(
                    source: ImageSource.camera,
                  );
                  if (image != null) {
                    setState(() => _profileImage = File(image.path));
                  }
                },
              ),
              if (_profileImage != null)
                ListTile(
                  leading: const Icon(Icons.delete, color: Colors.red),
                  title: Text(
                    'Remove Photo',
                    style: GoogleFonts.poppins(color: Colors.red),
                  ),
                  onTap: () {
                    Navigator.of(context).pop();
                    setState(() => _profileImage = null);
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Future<bool> _submitForm(Color accentColor) async {
    if (!_formKey.currentState!.validate()) return false;

    if (widget.userId == null || _isEditMode) {
      if (_passwordController.text != _confirmPasswordController.text) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Passwords do not match'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return false;
      }
    }

    if (_profileImage != null) {
      final ext = _profileImage!.path.split('.').last.toLowerCase();
      if (!['jpeg', 'png', 'jpg', 'gif'].contains(ext)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Company logo must be jpeg, png, jpg, or gif'),
            backgroundColor: Colors.red,
          ),
        );
        return false;
      }
    }

    setState(() {
      _isSubmitting = true;
      _fieldErrors = {};
    });

    String extractCode(String fullCode) {
      final match = RegExp(r'\((.*?)\)').firstMatch(fullCode);
      return match != null ? match.group(1) ?? '' : fullCode;
    }

    final nameParts = _firstNameController.text.trim().split(' ');
    final firstName = nameParts.isNotEmpty ? nameParts.first : '';
    final lastName = nameParts.length > 1
        ? nameParts.sublist(1).join(' ')
        : firstName;

    String userListType = '';
    final String defaultRole = widget.defaultRoleName?.toLowerCase() ?? '';
    if (defaultRole.contains('internal')) {
      userListType = 'internal_user';
    } else if (defaultRole.contains('privilege') ||
        defaultRole.contains('privileged')) {
      userListType = 'privilege_user';
    } else if (widget.role != UserRole.corporate) {
      userListType = 'privilege_user';
    }

    String effectiveUserRole;
    if (widget.defaultRoleName == 'Employee') {
      effectiveUserRole = 'employee';
    } else if (widget.defaultRoleName == 'Admin') {
      effectiveUserRole = 'admin';
    } else if (widget.role == UserRole.merchandiser) {
      effectiveUserRole = 'merchandizer';
    } else {
      effectiveUserRole = widget.role.name;
    }

    final fields = {
      'firstname': firstName,
      'lastname': lastName,
      'user_role': effectiveUserRole,
      if (userListType.isNotEmpty) ...{
        'user_list_type': userListType,
        'user_type': userListType,
      } else if (widget.role != UserRole.corporate) ...{
        'user_list_type': 'privilege_user',
        'user_type': 'privilege_user',
      },
      'email': _emailController.text,
      'password': _passwordController.text,
      'address_line_1': _addressLine1Controller.text,
      'address_line_2': _addressLine2Controller.text,
      'address_line_3': '', // Optional based on request
      'city': _cityController.text,
      'state': _stateController.text,
      'zip_code': _postalCodeController.text,
      'country': _countryController.text,
      'company_name': _companyNameController.text,
      'designation': _designationController.text,
      'department': _departmentController.text,
      'office_phone_ext': extractCode(_selectedTelephoneCountry),
      'office_phone': _telephoneController.text.replaceAll(
        RegExp(r'[^0-9]'),
        '',
      ),
      'mobile_phone_ext': extractCode(_selectedMobileCountry),
      'mobile_phone': _mobileController.text.replaceAll(RegExp(r'[^0-9]'), ''),
      'fax_code_ext': extractCode(_selectedFaxCountry),
      'fax_number': _faxController.text.replaceAll(RegExp(r'[^0-9]'), ''),
      'company_website': _websiteController.text,
    };

    final providerNotifier = ref.read(
      commonUsersProvider(widget.role).notifier,
    );
    final idToSave = widget.userId != null && widget.userId! > 0
        ? widget.userId!
        : 0;

    final result = await providerNotifier.addUser(
      fields,
      companyLogo: _profileImage,
      userId: idToSave,
    );

    setState(() {
      _isSubmitting = false;
      if (!result.success) {
        _fieldErrors = result.fieldErrors;
      }
    });

    if (!mounted) return result.success;

    if (result.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.message ?? 'User saved successfully!',
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop();
    } else {
      final errorMsg = (result.message != null && result.message!.isNotEmpty)
          ? result.message!
          : 'Failed to save user.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMsg, style: GoogleFonts.poppins()),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    return result.success;
  }

  @override
  Widget build(BuildContext context) {
    final theme = RoleSidebarThemes.of(widget.role);
    final accentColor = theme.background.colors.last;
    final backgroundTheme = theme.background as LinearGradient;

    if (widget.userId != null) {
      final profileAsync = ref.watch(commonUserProfileProvider(widget.userId!));
      return profileAsync.when(
        loading: () => const ProfileTabShimmer(),
        error: (e, st) => Center(child: Text('Error: $e')),
        data: (profile) {
          if (!_hasPrefilled) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                _prefillData(profile);
                setState(() {
                  _hasPrefilled = true;
                });
              }
            });
          }
          return _buildForm(backgroundTheme, accentColor);
        },
      );
    }

    return _buildForm(backgroundTheme, accentColor);
  }

  Widget _buildForm(LinearGradient backgroundTheme, Color accentColor) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTopSection(backgroundTheme, accentColor),
            const SizedBox(height: 8),

            _buildAddressSection(),
            const SizedBox(height: 24),

            _buildCompanySection(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  void _showChangePasswordDialog(Color accentColor) {
    final passwordCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final dialogFormKey = GlobalKey<FormState>();
    bool obscurePass = true;
    bool obscureConfirm = true;

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Change Password',
            style: GoogleFonts.montserrat(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: const Color(0xFF1E293B),
            ),
          ),
          content: Form(
            key: dialogFormKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: passwordCtrl,
                  obscureText: obscurePass,
                  decoration: InputDecoration(
                    labelText: 'New Password *',
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscurePass ? Icons.visibility_off : Icons.visibility,
                        size: 20,
                      ),
                      onPressed: () =>
                          setDialogState(() => obscurePass = !obscurePass),
                    ),
                  ),
                  validator: (val) {
                    if (val == null || val.isEmpty) return 'Password required';
                    if (val.length < 6) return 'Minimum 6 characters';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: confirmCtrl,
                  obscureText: obscureConfirm,
                  decoration: InputDecoration(
                    labelText: 'Confirm Password *',
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscureConfirm ? Icons.visibility_off : Icons.visibility,
                        size: 20,
                      ),
                      onPressed: () => setDialogState(
                          () => obscureConfirm = !obscureConfirm),
                    ),
                  ),
                  validator: (val) {
                    if (val == null || val.isEmpty) {
                      return 'Confirm password required';
                    }
                    if (val != passwordCtrl.text) {
                      return 'Passwords do not match';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF22284F),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () async {
                if (!dialogFormKey.currentState!.validate()) return;
                Navigator.pop(dialogCtx);
                _passwordController.text = passwordCtrl.text;
                _confirmPasswordController.text = confirmCtrl.text;
                await _submitForm(accentColor);
              },
              child: const Text('Update'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopSection(LinearGradient backgroundTheme, Color accentColor) {
    final bool isEditOrAdd = widget.userId == null || _isEditMode;

    if (isEditOrAdd) {
      // EDIT MODE or ADD USER MODE (Matches Screenshot 1 exactly)
      return Column(
        children: [
          const SizedBox(height: 15),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildProfilePhoto(backgroundTheme, accentColor),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    children: [
                      CustomAddUserField(
                        isViewMode: false,
                        label: 'User Name *',
                        hint: 'User Name',
                        controller: _firstNameController,
                        errorText: _fieldErrors['firstname'] ??
                            _fieldErrors['lastname'],
                        validator: (val) => val == null || val.isEmpty
                            ? 'User name required'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      CustomAddUserField(
                        isViewMode: false,
                        label: 'Role *',
                        hint: 'Role',
                        controller: _roleController,
                        readOnly: true,
                        errorText: _fieldErrors['user_role'],
                        validator: (val) =>
                            val == null || val.isEmpty ? 'Role required' : null,
                      ),
                      const SizedBox(height: 12),
                      CustomAddUserField(
                        isViewMode: false,
                        label: 'Email *',
                        hint: 'Email Address',
                        controller: _emailController,
                        errorText: _fieldErrors['email'],
                        validator: (val) {
                          if (val == null || val.isEmpty) {
                            return 'Email required';
                          }
                          if (!val.contains('@')) {
                            return 'Invalid email format';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: CustomAddUserField(
                    isViewMode: false,
                    label: 'Password *',
                    hint: 'Password',
                    controller: _passwordController,
                    obscureText: true,
                    errorText: _fieldErrors['password'],
                    validator: (val) {
                      if (val == null || val.isEmpty) {
                        return 'Password required';
                      }
                      if (val.length < 6) return 'Minimum 6 characters';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: CustomAddUserField(
                    isViewMode: false,
                    label: 'Confirm Password *',
                    hint: 'Confirm Password',
                    controller: _confirmPasswordController,
                    obscureText: true,
                    validator: (val) {
                      if (val == null || val.isEmpty) {
                        return 'Confirm password';
                      }
                      if (val != _passwordController.text) {
                        return 'Passwords do not match';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    } else {
      // VIEW MODE (Matches VIEW USER Figma Screenshot)
      return Column(
        children: [
          const SizedBox(height: 15),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildProfilePhoto(backgroundTheme, accentColor),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    children: [
                      CustomAddUserField(
                        isViewMode: true,
                        label: 'User Name *',
                        hint: 'User Name',
                        controller: _firstNameController,
                        readOnly: true,
                        errorText: _fieldErrors['firstname'] ??
                            _fieldErrors['lastname'],
                      ),
                      const SizedBox(height: 12),
                      CustomAddUserField(
                        isViewMode: true,
                        label: 'Role *',
                        hint: 'Role',
                        controller: _roleController,
                        readOnly: true,
                        errorText: _fieldErrors['user_role'],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: CustomAddUserField(
                        isViewMode: true,
                        label: 'Email *',
                        hint: 'Email Address',
                        controller: _emailController,
                        readOnly: true,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: CustomAddUserField(
                        isViewMode: true,
                        label: 'Password',
                        hint: '********',
                        controller: TextEditingController(text: '********'),
                        readOnly: true,
                        obscureText: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    InkWell(
                      onTap: () => _showChangePasswordDialog(accentColor),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppTheme.changePasswordBtn,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [AppTheme.changePasswordBtnShadow],
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 8,
                        ),
                        child: Text(
                          'Change Password',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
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
        ],
      );
    }
  }

  Widget _buildProfilePhoto(LinearGradient backgroundTheme, Color accentColor) {
    return Column(
      children: [
        GestureDetector(
          onTap: _isEditMode ? _showImagePickerOptions : null,
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.grey[200],
                  image: _profileImage != null
                      ? DecorationImage(
                          image: FileImage(_profileImage!),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: _profileImage == null
                    ? const Center(
                        child: Icon(Icons.person, size: 40, color: Colors.grey),
                      )
                    : null,
              ),
            ),
          ),
        ),
        if (_isEditMode)
          Transform.translate(
            offset: const Offset(0, 8),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF28324E),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 6,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: _isEditMode ? _showImagePickerOptions : null,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 8,
                    ),
                    child: Text(
                      _profileImage == null ? 'Add Photo' : 'Change Photo',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildAddressSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeaderWithLine(title: 'Personal Details'),
          CustomAddUserField(
            isViewMode: widget.userId != null && !_isEditMode,
            label: 'Address Line 1 *',
            hint: 'Address Line 1',
            controller: _addressLine1Controller,
            errorText: _fieldErrors['address_line_1'],
            validator: (val) =>
                val == null || val.isEmpty ? 'Address is required' : null,
          ),
          const SizedBox(height: 12),
          CustomAddUserField(
            isViewMode: widget.userId != null && !_isEditMode,
            label: 'Address Line 2',
            hint: 'Address Line 2',
            controller: _addressLine2Controller,
            errorText: _fieldErrors['address_line_2'],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: (widget.userId != null && !_isEditMode)
                    ? CustomAddUserField(
                        isViewMode: true,
                        label: 'City',
                        hint: 'City',
                        controller: _cityController,
                        errorText: _fieldErrors['city'],
                      )
                    : TypeAheadField<City>(
                        controller: _cityController,
                        builder: (context, controller, focusNode) {
                          return CustomAddUserField(
                            isViewMode: false,
                            label: 'City',
                            hint: 'City',
                            controller: controller,
                            focusNode: focusNode,
                            errorText: _fieldErrors['city'],
                            suffixIcon: _isCityLoading
                                ? const Padding(
                                    padding: EdgeInsets.all(8.0),
                                    child: SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  )
                                : null,
                          );
                        },
                        suggestionsCallback: (query) async {
                          if (query.trim().length < 2) return [];
                          try {
                            final response = await _authRepository.searchCities(
                              query.trim(),
                            );
                            return response.data;
                          } catch (e) {
                            debugPrint('Error searching cities: $e');
                            return [];
                          }
                        },
                        itemBuilder: (context, City city) {
                          return ListTile(
                            dense: true,
                            title: Text(
                              city.name,
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          );
                        },
                        onSelected: (City city) async {
                          _cityController.text = city.name;
                          setState(() => _isCityLoading = true);
                          try {
                            final details = await _authRepository
                                .getCityDetails(city.id);
                            if (mounted) {
                              setState(() {
                                _stateController.text = details.data.stateName;
                                _countryController.text =
                                    details.data.countryName;
                              });
                            }
                          } catch (e) {
                            debugPrint('Error fetching city details: $e');
                          } finally {
                            if (mounted) {
                              setState(() => _isCityLoading = false);
                            }
                          }
                        },
                      ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: CustomAddUserField(
                  isViewMode: widget.userId != null && !_isEditMode,
                  label: 'State',
                  hint: 'State',
                  controller: _stateController,
                  errorText: _fieldErrors['state'],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: CustomAddUserField(
                  isViewMode: widget.userId != null && !_isEditMode,
                  label: 'Pin Code',
                  hint: 'Postal Code',
                  controller: _postalCodeController,
                  errorText: _fieldErrors['zip_code'],
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: CustomAddUserField(
                  isViewMode: widget.userId != null && !_isEditMode,
                  label: 'Country',
                  hint: 'Country',
                  controller: _countryController,
                  errorText: _fieldErrors['country'],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCompanySection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeaderWithLine(title: 'Company Details'),
          CustomAddUserField(
            isViewMode: widget.userId != null && !_isEditMode,
            label: 'Company Name *',
            hint: 'Company Name',
            controller: _companyNameController,
            errorText: _fieldErrors['company_name'],
            validator: (val) =>
                val == null || val.isEmpty ? 'Company name required' : null,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: CustomAddUserField(
                  isViewMode: widget.userId != null && !_isEditMode,
                  label: 'Designation',
                  hint: 'Designation',
                  controller: _designationController,
                  errorText: _fieldErrors['designation'],
                  suffixIcon: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: Colors.grey,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: CustomAddUserField(
                  isViewMode: widget.userId != null && !_isEditMode,
                  label: 'Department',
                  hint: 'Department',
                  controller: _departmentController,
                  errorText: _fieldErrors['department'],
                  suffixIcon: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: Colors.grey,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: CustomAddUserField(
                  isViewMode: widget.userId != null && !_isEditMode,
                  label: 'Telephone',
                  hint: 'Telephone',
                  controller: _telephoneController,
                  errorText: _fieldErrors['office_phone'],
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(12),
                  ],
                  validator: (val) => Validators.phone(val, countryCode: _selectedTelephoneCountry),
                  prefixWidget: PhoneCodeDropdown(
                    value: _selectedTelephoneCountry,
                    enabled: widget.userId == null || _isEditMode,
                    isPrefix: true,
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _selectedTelephoneCountry = val);
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: CustomAddUserField(
                  isViewMode: widget.userId != null && !_isEditMode,
                  label: 'Fax',
                  hint: 'Fax',
                  controller: _faxController,
                  errorText: _fieldErrors['fax_number'],
                  keyboardType: TextInputType.phone,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: CustomAddUserField(
                  isViewMode: widget.userId != null && !_isEditMode,
                  label: 'Mobile *',
                  hint: 'Mobile Number',
                  controller: _mobileController,
                  errorText: _fieldErrors['mobile_phone'],
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(12),
                  ],
                  validator: (val) => Validators.requiredPhone(val, field: 'Mobile number', countryCode: _selectedMobileCountry),
                  prefixWidget: PhoneCodeDropdown(
                    value: _selectedMobileCountry,
                    enabled: widget.userId == null || _isEditMode,
                    isPrefix: true,
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _selectedMobileCountry = val);
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: CustomAddUserField(
                  isViewMode: widget.userId != null && !_isEditMode,
                  label: 'Website',
                  hint: 'Website URL',
                  controller: _websiteController,
                  errorText: _fieldErrors['company_website'],
                  validator: (val) {
                    if (val != null && val.trim().isNotEmpty) {
                      final url = val.trim();
                      final urlRegex = RegExp(
                        r'^(https?:\/\/)?([\w\d-]+\.)+[\w\d]{2,}(\/.*)?$',
                        caseSensitive: false,
                      );
                      if (!urlRegex.hasMatch(url)) {
                        return 'The company website field must be a valid URL.';
                      }
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLabelRow(
    String label,
    Widget child, {
    CrossAxisAlignment crossAxisAlignment = CrossAxisAlignment.center,
  }) {
    // Basic rich text to highlight the asterisk
    final isRequired = label.contains('*');
    final labelText = label.replaceAll('*', '');

    return Row(
      crossAxisAlignment: crossAxisAlignment,
      children: [
        Expanded(
          flex: 4,
          child: Padding(
            padding: EdgeInsets.only(
              top: crossAxisAlignment == CrossAxisAlignment.start ? 12.0 : 0.0,
              right: 8.0,
            ),
            child: RichText(
              text: TextSpan(
                text: labelText,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
                children: isRequired
                    ? [
                        TextSpan(
                          text: '*',
                          style: GoogleFonts.poppins(
                            color: Colors.red,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ]
                    : [],
              ),
            ),
          ),
        ),
        Expanded(flex: 9, child: child),
      ],
    );
  }

  Widget _buildTextField(
    String hint,
    TextEditingController controller, {
    bool obscureText = false,
    bool readOnly = false,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      readOnly: readOnly || !_isEditMode,
      validator: validator,
      style: GoogleFonts.poppins(fontSize: 14, color: Colors.black87),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[500]),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey[400]!),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.red),
        ),
        filled: true,
        fillColor: Colors.grey[50],
      ),
    );
  }

  Widget _buildDropdownField(
    String hint,
    String value,
    List<String> items,
    Function(String?) onChanged,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: Colors.black54,
          ),
          style: GoogleFonts.poppins(fontSize: 14, color: Colors.black87),
          onChanged: _isEditMode ? onChanged : null,
          items: items.map<DropdownMenuItem<String>>((String item) {
            return DropdownMenuItem<String>(
              value: item,
              child: Text(item, overflow: TextOverflow.ellipsis),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildPhoneField(
    String countryCode,
    TextEditingController controller,
    Function(String?) onCountryCodeChanged, {
    bool isRequired = false,
  }) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.start,
      children: [
        SizedBox(
          width: 140,
          child: _buildDropdownField('INDIA (+91)', countryCode, [
            'INDIA (+91)',
            'USA (+1)',
            'UK (+44)',
          ], onCountryCodeChanged),
        ),
        SizedBox(
          width: 200,
          child: _buildTextField(
            'Phone Number',
            controller,
            validator: isRequired
                ? (val) => val == null || val.isEmpty
                      ? 'Mobile number required'
                      : null
                : null,
          ),
        ),
      ],
    );
  }
}
