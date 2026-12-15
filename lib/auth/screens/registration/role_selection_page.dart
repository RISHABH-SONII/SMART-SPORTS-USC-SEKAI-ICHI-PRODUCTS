import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/registration_constants.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/auth_utils.dart';
import '../../controllers/registration_controller.dart';
import 'forms/club/club_registration_page.dart';
import 'forms/coach_registration_page.dart';
import 'forms/corporate_registration_page.dart';
import 'forms/freelancer_registration_page.dart';
import 'forms/member_registration_page.dart';
import 'forms/merchandiser/merchandise_registration_page.dart';

class RoleSelectionPage extends StatefulWidget {
  final String? initialRole;
  const RoleSelectionPage({super.key, this.initialRole});

  @override
  State<RoleSelectionPage> createState() => _RoleSelectionPageState();
}

class _RoleSelectionPageState extends State<RoleSelectionPage> {
  String _selectedRole = 'member'; // Default to member
  final RegistrationController _controller = RegistrationController();

  String? _normalizeRole(String? role) {
    if (role == null) return null;
    final lower = role.trim().toLowerCase();
    if (lower == 'merchandiser' || lower == 'merchandizer') {
      return 'merchandise';
    }
    return lower;
  }

  final List<Map<String, String>> _rolesList = [
    {'label': 'MEMBER', 'value': 'member'},
    {'label': 'CLUB', 'value': 'club'},
    {'label': 'CORPORATE', 'value': 'corporate'},
    {'label': 'MERCHANDIZER', 'value': 'merchandise'},
    {'label': 'COACH', 'value': 'coach'},
    {'label': 'FREELANCER', 'value': 'freelancer'},
  ];

  @override
  void initState() {
    super.initState();
    final initial = _normalizeRole(widget.initialRole);
    if (initial != null && _rolesList.any((r) => r['value'] == initial)) {
      _selectedRole = initial;
    }
    StorageService()
        .getString(RegistrationConstants.KEY_LOCAL_REGISTRATION_STEP)
        .then((currentStep) {
          if (currentStep == null || currentStep == '0' || currentStep == '1') {
            AuthService().updateStoredRegistrationStep('1');
          }
        });
    _loadSelectedRole();
  }

  Future<void> _loadSelectedRole() async {
    final tempRole = await StorageService().getString(
      RegistrationConstants.KEY_TEMP_ROLE,
    );
    final userRole = await StorageService().getString('user_role');
    final stored = _normalizeRole(
      (tempRole != null && tempRole.isNotEmpty) ? tempRole : userRole,
    );
    if (stored != null && _rolesList.any((r) => r['value'] == stored)) {
      if (mounted) {
        setState(() {
          _selectedRole = stored;
        });
      }
    }
  }

  Future<void> _selectRole(String role) async {
    HapticFeedback.lightImpact();

    // Clear callbacks and state in controller
    _controller.onSubmit = null;
    _controller.isLoading.value = false;

    setState(() {
      _selectedRole = role;
    });

    // Save temporary role and step
    await StorageService().saveString(
      RegistrationConstants.KEY_REGISTRATION_STEP,
      RegistrationConstants.STEP_ROLE_SELECTED,
    );
    await StorageService().saveString(
      RegistrationConstants.KEY_TEMP_ROLE,
      role,
    );
    await StorageService().saveString(
      RegistrationConstants.KEY_LOCAL_REGISTRATION_STEP,
      '1',
    );
  }

  Widget _buildActiveForm() {
    switch (_selectedRole) {
      case 'member':
        return MemberRegistrationPage(
          key: const ValueKey('member'),
          isNested: true,
          controller: _controller,
        );
      case 'club':
        return ClubRegistrationPage(
          key: const ValueKey('club'),
          isNested: true,
          controller: _controller,
        );
      case 'corporate':
        return CorporateRegistrationPage(
          key: const ValueKey('corporate'),
          isNested: true,
          controller: _controller,
        );
      case 'merchandise':
        return MerchandiseRegistrationPage(
          key: const ValueKey('merchandise'),
          isNested: true,
          controller: _controller,
        );
      case 'coach':
        return CoachRegistrationPage(
          key: const ValueKey('coach'),
          isNested: true,
          controller: _controller,
        );
      case 'freelancer':
        return FreelancerRegistrationPage(
          key: const ValueKey('freelancer'),
          isNested: true,
          controller: _controller,
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildRoleChips() {
    return Column(
      children: [
        // Row 1: Member, Club, Corporate
        Row(
          children: [
            Expanded(child: _buildChipWidget(_rolesList[0])),
            const SizedBox(width: 8),
            Expanded(child: _buildChipWidget(_rolesList[1])),
            const SizedBox(width: 8),
            Expanded(child: _buildChipWidget(_rolesList[2])),
          ],
        ),
        const SizedBox(height: 8),
        // Row 2: Merchandiser, Coach, Freelancer
        Row(
          children: [
            Expanded(child: _buildChipWidget(_rolesList[3])),
            const SizedBox(width: 8),
            Expanded(child: _buildChipWidget(_rolesList[4])),
            const SizedBox(width: 8),
            Expanded(child: _buildChipWidget(_rolesList[5])),
          ],
        ),
      ],
    );
  }

  Widget _buildChipWidget(Map<String, String> roleData) {
    final value = roleData['value']!;
    final label = roleData['label']!;
    final isActive = _selectedRole == value;

    return GestureDetector(
      onTap: () => _selectRole(value),
      child: Container(
        height: 40,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isActive
                ? const [
                    AppTheme.roleChipActiveStart,
                    AppTheme.roleChipActiveEnd,
                  ]
                : const [
                    AppTheme.roleChipInactiveStart,
                    AppTheme.roleChipInactiveMiddle,
                    AppTheme.roleChipInactiveEnd,
                  ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: Colors.white, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.5),
              blurRadius: 5,
              offset: const Offset(5, 4),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: isActive ? Colors.white : AppTheme.roleChipInactiveText,
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      decoration: const BoxDecoration(color: Colors.transparent),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: ValueListenableBuilder<bool>(
        valueListenable: _controller.isLoading,
        builder: (context, isLoading, child) {
          return Row(
            children: [
              // Cancel button
              Expanded(
                child: Container(
                  height: 42,
                  decoration: BoxDecoration(
                    gradient: AppTheme.selectionGradient,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: Colors.white, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(30),
                      onTap: isLoading
                          ? null
                          : () {
                              AuthUtils.handleLogoutFromContext(context);
                            },
                      child: const Center(
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1B263B), // Dark navy text
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Next button
              Expanded(
                child: Container(
                  height: 42,
                  decoration: BoxDecoration(
                    gradient: AppTheme.branchOperationalHeaderGradient,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: Colors.white, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(30),
                      onTap: isLoading
                          ? null
                          : () async {
                              if (_controller.onSubmit != null) {
                                await _controller.onSubmit!();
                              }
                            },
                      child: Center(
                        child: isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              )
                            : const Text(
                                'Next',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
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
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.selectionGradient),
        child: SafeArea(
          child: Column(
            children: [
              // Form container area
              Expanded(
                child: ValueListenableBuilder<bool>(
                  valueListenable: _controller.isLoading,
                  builder: (context, isLoading, child) {
                    return IgnorePointer(
                      ignoring: isLoading,
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            // Top Select Your Role Section
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                              child: Column(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.only(bottom: 2),
                                    decoration: const BoxDecoration(
                                      border: Border(
                                        bottom: BorderSide(
                                          color: AppTheme.roleSelectionTitle,
                                          width: 1.0,
                                        ),
                                      ),
                                    ),
                                    child: const Text(
                                      'Select Your Role',
                                      style: TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.roleSelectionTitle,
                                        height: 1.0,
                                        letterSpacing: 0.0,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  // Two rows of role chips
                                  _buildRoleChips(),
                                ],
                              ),
                            ),

                            // Divider
                            const Divider(
                              height: 1,
                              color: AppTheme.roleDivider,
                            ),

                            _buildActiveForm(),
                            const SizedBox(height: 8),
                            _buildBottomBar(),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
