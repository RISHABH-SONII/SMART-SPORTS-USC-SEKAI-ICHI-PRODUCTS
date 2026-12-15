
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/role_specific/for_all/users/models/common_user_model.dart';
import 'package:smart_sports/role_specific/for_all/users/utils/tab_factory.dart';
import 'package:smart_sports/role_specific/for_all/users/widgets/tabs/shared_profile_tab.dart';
import 'package:smart_sports/shared/widgets/circular_back_button.dart';
import 'package:smart_sports/shared/widgets/membership_type_selector.dart';
import 'package:smart_sports/shared/widgets/tab_selector.dart';

class SharedViewUserScreen extends StatefulWidget {
  final UserRole role;
  final CommonUserModel? user;
  final String? defaultSelectedTab;

  const SharedViewUserScreen({
    super.key,
    required this.role,
    this.user,
    this.defaultSelectedTab,
  });

  @override
  State<SharedViewUserScreen> createState() => _SharedViewUserScreenState();
}

class _SharedViewUserScreenState extends State<SharedViewUserScreen>
    with SingleTickerProviderStateMixin {
  String _selectedTab = '';
  late List<TabConfig> _tabsConfig;

  bool get _isViewMode => widget.user != null;
  bool _isEditMode = false;
  bool _isSubmitting = false;

  bool get _isReadOnlyTab =>
      _selectedTab != 'Profile' &&
      _selectedTab != 'Admin' &&
      _selectedTab != 'Employee' &&
      _selectedTab != 'Internal User' &&
      _selectedTab != 'Privilege User' &&
      _selectedTab != 'No Privilege User';

  final GlobalKey<SharedProfileTabState> _profileTabKey =
      GlobalKey<SharedProfileTabState>();

  TabController? _pillTabController;
  List<String> _roleTabs = [];
  String _selectedRoleTab = '';
  String _subscriptionMembershipType = 'Privilege';

  Future<void> _handleSave() async {
    if (_isSubmitting) return;
    final state = _profileTabKey.currentState;
    if (state == null) {
      debugPrint('Save clicked: _profileTabKey.currentState is null');
      return;
    }
    setState(() => _isSubmitting = true);
    try {
      final success = await state.submitForm();
      if (mounted && success && _isViewMode) {
        setState(() {
          _isEditMode = false;
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  void initState() {
    super.initState();
    final effectiveRole = widget.user?.userRole?.toUserRole() ?? widget.role;
    final initialTab = widget.defaultSelectedTab ??
        (!_isViewMode
            ? (effectiveRole == UserRole.corporate ? 'Admin' : 'Privilege User')
            : null);
    _tabsConfig = TabFactory.getTabs(
      effectiveRole,
      widget.user?.id,
      context,
      selectedRoleName: widget.defaultSelectedTab,
      selectedTabName: initialTab,
      subscriptionMembershipType: _subscriptionMembershipType,
      isEditMode: _isEditMode,
      profileTabKey: _profileTabKey,
    );
    if (_tabsConfig.isNotEmpty) {
      if (initialTab != null && _tabsConfig.any((t) => t.title == initialTab)) {
        _selectedTab = initialTab;
      } else if (!_isViewMode && _tabsConfig.any((t) => t.title == 'Privilege User')) {
        _selectedTab = 'Privilege User';
      } else {
        _selectedTab = _tabsConfig.first.title;
      }
    }
    if (!_isViewMode) {
      _selectedRoleTab = _selectedTab;
    }

    if (_isViewMode) {
      _pillTabController = TabController(length: _tabsConfig.length, vsync: this);
      _pillTabController!.addListener(() {
        if (!_pillTabController!.indexIsChanging) {
          setState(() {
            _selectedTab = _tabsConfig[_pillTabController!.index].title;
            if (_isReadOnlyTab) {
              _isEditMode = false;
            }
          });
        }
      });

      if (effectiveRole == UserRole.corporate) {
        _roleTabs = ['Admin', 'Employee'];
      } else if (effectiveRole != UserRole.member) {
        _roleTabs = ['Internal User', 'Privilege User', 'No Privilege User'];
      }

      if (_roleTabs.isNotEmpty) {
        if (widget.defaultSelectedTab != null &&
            _roleTabs.contains(widget.defaultSelectedTab) &&
            widget.defaultSelectedTab != 'Internal User') {
          _selectedRoleTab = widget.defaultSelectedTab!;
        } else {
          final designation = widget.user?.designation?.toLowerCase() ?? '';
          final roleStr = widget.user?.userRole?.toLowerCase() ?? '';
          if (designation.contains('no privilege') || roleStr.contains('no privilege') || designation.contains('non privilege') || roleStr.contains('non privilege')) {
            _selectedRoleTab = 'No Privilege User';
          } else if (designation.contains('privilege') || roleStr.contains('privilege')) {
            _selectedRoleTab = 'Privilege User';
          } else if (designation.contains('employee') || roleStr.contains('employee')) {
            _selectedRoleTab = 'Employee';
          } else if (designation.contains('admin') || roleStr.contains('admin')) {
            _selectedRoleTab = 'Admin';
          } else if (_roleTabs.contains('Privilege User')) {
            _selectedRoleTab = 'Privilege User';
          } else if (_roleTabs.contains('Internal User')) {
            _selectedRoleTab = 'Internal User';
          } else {
            _selectedRoleTab = _roleTabs.first;
          }
        }

        if (_selectedRoleTab == 'Internal User' && _roleTabs.contains('Privilege User')) {
          _selectedRoleTab = 'Privilege User';
        }
      }
    }
  }

  @override
  void dispose() {
    _pillTabController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveRole = widget.user?.userRole?.toUserRole() ?? widget.role;
    _tabsConfig = TabFactory.getTabs(
      effectiveRole,
      widget.user?.id,
      context,
      selectedRoleName: _selectedRoleTab,
      selectedTabName: _selectedTab,
      subscriptionMembershipType: _subscriptionMembershipType,
      isEditMode: _isEditMode,
      profileTabKey: _profileTabKey,
    );

    final activeTabContent = _tabsConfig
        .firstWhere(
          (config) => config.title == _selectedTab,
          orElse: () => _tabsConfig.first,
        )
        .content;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFE8F2FA), Color(0xFFD1E3F1)], // Light cyan/blue background
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                child: Row(
                  children: [
                    CircularBackButton(onTap: () => Navigator.of(context).pop()),
                    const SizedBox(width: 16),
                    Text(
                      widget.user == null ? 'ADD USER' : 'VIEW USER',
                      style: GoogleFonts.montserrat(
                        color: Colors.black87,
                        fontWeight: FontWeight.w800,
                        fontSize: 20,
                      ),
                    ),
                    const Spacer(),
                    if (_isSubmitting)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF22284F),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white, width: 1.5),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.15),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        ),
                      )
                    else if (!_isViewMode)
                      GestureDetector(
                        onTap: _handleSave,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF22284F),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white, width: 1.5),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.15),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Text(
                            'Save',
                            style: GoogleFonts.montserrat(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      )
                    else if (_isReadOnlyTab)
                      const SizedBox.shrink()
                    else if (!_isEditMode)
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _isEditMode = true;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF22284F),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white, width: 1.5),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.15),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Text(
                            'Edit',
                            style: GoogleFonts.montserrat(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      )
                    else
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GestureDetector(
                            onTap: () {
                              _profileTabKey.currentState?.cancelEdit();
                              setState(() {
                                _isEditMode = false;
                              });
                            },
                            child: Padding(
                              padding: const EdgeInsets.only(right: 10.0),
                              child: Text(
                                'Cancel',
                                style: GoogleFonts.montserrat(
                                  color: Colors.black54,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: _handleSave,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF22284F),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.white, width: 1.5),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.15),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Text(
                                'Save',
                                style: GoogleFonts.montserrat(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),

              if (_isViewMode && _pillTabController != null) ...[
                Builder(
                  builder: (context) {
                    final isMobile = MediaQuery.of(context).size.width < 600;
                    return Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: isMobile ? 10.0 : 20.0,
                        vertical: 8.0,
                      ),
                      child: SizedBox(
                        height: isMobile ? 42 : 46,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: List.generate(_tabsConfig.length, (index) {
                              final isSelected =
                                  _selectedTab == _tabsConfig[index].title;
                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4.0,
                                ),
                                child: GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      _selectedTab = _tabsConfig[index].title;
                                      if (_isReadOnlyTab) {
                                        _isEditMode = false;
                                      }
                                    });
                                    _pillTabController?.animateTo(index);
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    curve: Curves.easeInOut,
                                    padding: isMobile
                                        ? const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 8,
                                          )
                                        : const EdgeInsets.symmetric(
                                            horizontal: 20,
                                            vertical: 10,
                                          ),
                                    decoration: BoxDecoration(
                                      gradient: isSelected
                                          ? AppTheme.activeTabGradient
                                          : AppTheme.inactiveTabGradient,
                                      border: isSelected
                                          ? null
                                          : Border.all(
                                              color: AppTheme.white,
                                              width: 1,
                                            ),
                                      borderRadius: BorderRadius.circular(24),
                                    ),
                                    child: Center(
                                      widthFactor: 1.0,
                                      child: Text(
                                        _tabsConfig[index].title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: isSelected
                                              ? Colors.white
                                              : const Color(0xFF0F172A),
                                          fontWeight: isSelected
                                              ? FontWeight.w600
                                              : FontWeight.w500,
                                          fontSize: isMobile ? 13 : 14,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],

              if (_selectedTab == 'Subscriptions') ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: MembershipTypeSelector(
                    selectedType: _subscriptionMembershipType,
                    onChanged: (val) {
                      setState(() {
                        _subscriptionMembershipType = val;
                      });
                    },
                  ),
                ),
                const SizedBox(height: 12),
              ],

              Expanded(
                child: Container(
                  margin: (_selectedTab == 'Subscriptions' ||
                          _selectedTab == 'Financials')
                      ? const EdgeInsets.only(left: 14.0, right: 14.0, top: 0.0, bottom: 4.0)
                      : const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
                  clipBehavior: (_selectedTab == 'Subscriptions' ||
                          _selectedTab == 'Financials')
                      ? Clip.none
                      : Clip.antiAlias,
                  decoration: (_selectedTab == 'Subscriptions' ||
                          _selectedTab == 'Financials')
                      ? null
                      : BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white, width: 1.5),
                          gradient: AppTheme.userCardGradient,
                          boxShadow: [AppTheme.userCardShadow],
                        ),
                  child: Column(
                    children: [
                      if (_selectedTab != 'Subscriptions' &&
                          _selectedTab != 'Financials' &&
                          _isViewMode &&
                          _roleTabs.isNotEmpty)
                        TabSelector(
                          items: _roleTabs,
                          selectedItem: _selectedRoleTab,
                          onChanged: (val) {
                            if (val == 'Internal User') {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Coming Soon'),
                                  duration: Duration(seconds: 1),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                              return;
                            }
                            setState(() {
                              _selectedRoleTab = val;
                            });
                          },
                          minTabs: _roleTabs.length,
                        )
                      else if (_selectedTab != 'Subscriptions' &&
                          _selectedTab != 'Financials' &&
                          !_isViewMode &&
                          _tabsConfig.length > 1)
                        TabSelector(
                          items: _tabsConfig.map((t) => t.title).toList(),
                          selectedItem: _selectedTab,
                          onChanged: (title) {
                            if (title == 'Internal User') {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Coming Soon'),
                                  duration: Duration(seconds: 1),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                              return;
                            }
                            final index = _tabsConfig.indexWhere(
                              (t) => t.title == title,
                            );
                            if (index != -1) {
                              _pillTabController?.animateTo(index);
                              setState(() {
                                _selectedTab = title;
                                if (_isReadOnlyTab) {
                                  _isEditMode = false;
                                }
                              });
                            }
                          },
                          minTabs: _tabsConfig.length,
                        ),
                      Expanded(child: activeTabContent),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
