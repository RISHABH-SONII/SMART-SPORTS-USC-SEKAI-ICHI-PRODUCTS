import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/shared/widgets/custom_app_bar.dart';
import 'package:smart_sports/shared/widgets/search_menu_bar.dart';
import 'package:smart_sports/shared/widgets/tab_selector.dart';
import 'package:smart_sports/shared/widgets/list_fields_header.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/role_specific/for_all/users/models/common_user_query_params.dart';
import 'package:smart_sports/role_specific/for_all/users/models/common_user_pagination_model.dart';
import 'package:smart_sports/role_specific/for_all/users/providers/common_users_provider.dart';
import 'package:smart_sports/role_specific/for_all/users/widgets/common_user_card.dart';
import 'package:smart_sports/role_specific/for_all/users/widgets/common_user_card_shimmer.dart';
import 'package:smart_sports/shared/navigation/role_navigation_manager.dart';
import 'package:smart_sports/shared/widgets/role_sidebar.dart';
import 'package:smart_sports/shared/widgets/role_sidebar_theme.dart';
import 'package:smart_sports/core/utils/auth_utils.dart';
import 'package:smart_sports/role_specific/club/screens/users/add_user_screen.dart'
    as club;
import 'package:smart_sports/role_specific/coach/screens/users/add_user_screen.dart'
    as coach;
import 'package:smart_sports/role_specific/corporate/screens/users/add_employee_screen.dart'
    as corporate;
import 'package:smart_sports/role_specific/freelancer/screens/users/add_user_screen.dart'
    as freelancer;
import 'package:smart_sports/role_specific/merchandiser/screens/users/add_user_screen.dart'
    as merchandiser;
import 'package:smart_sports/role_specific/for_all/users/widgets/shared_view_user_screen.dart';
import 'package:smart_sports/shared/widgets/coming_soon_dialog.dart';
import 'package:smart_sports/role_specific/for_all/users/widgets/users_advanced_filter_bar.dart';
import 'package:smart_sports/core/widgets/loading_widget.dart';

class CommonUsersPage extends ConsumerStatefulWidget {
  final UserRole role;

  const CommonUsersPage({super.key, required this.role});

  @override
  ConsumerState<CommonUsersPage> createState() => _CommonUsersPageState();
}

class _CommonUsersPageState extends ConsumerState<CommonUsersPage>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late TabController _tabController;

  // Filter controllers
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _companyController = TextEditingController();
  final TextEditingController _departmentController = TextEditingController();
  final TextEditingController _designationController = TextEditingController();
  final TextEditingController _roleController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  CommonUserQueryParams _queryParams = CommonUserQueryParams();

  @override
  void initState() {
    super.initState();
    // _tabController = TabController(length: 2, vsync: this);
    final bool isCorporate = widget.role == UserRole.corporate;
    // Privilege User (index 1) opens by default for non-corporate roles
    final int initialIndex = isCorporate ? 0 : 1;
    _tabController = TabController(
      length: isCorporate ? 2 : 3,
      vsync: this,
      initialIndex: initialIndex,
    );

    // Set initial user list type and default rolename filter
    if (isCorporate) {
      _roleController.text = '';
      _queryParams = _queryParams.copyWith(
        userListType: 'admin_user_list',
        rolename: '',
      );
    } else {
      final initialRoleName = widget.role.name == 'merchandiser'
          ? 'merchandizer'
          : widget.role.name;
      _roleController.text = initialRoleName;
      _queryParams = _queryParams.copyWith(
        // userListType: 'internal_user',
        userListType: 'privileged_user',
        rolename: initialRoleName,
      );
    }

    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) return;
      /*
      if (!isCorporate && _tabController.index == 0) {
        // Internal User tab is currently disabled; keep on Privilege User
        _tabController.index = 1;
        return;
      }
      */
      final String listType;
      if (isCorporate) {
        listType = _tabController.index == 0
            ? 'admin_user_list'
            : 'employee_user_list';
      } else {
        listType = _tabController.index == 0
            ? 'internal_user'
            : _tabController.index == 1
                ? 'privileged_user'
                : 'non_privileged_user';
      }
      _clearFiltersOnTabSwitch();
      setState(() {
        _queryParams = _queryParams.copyWith(
          userListType: listType,
          page: 1, // Reset to first page on tab change
          username: '',
          companyName: '',
          department: '',
          designation: '',
          mobileNo: '',
          email: '',
        );
      });
      _fetchUsers();
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchUsers();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    _usernameController.dispose();
    _companyController.dispose();
    _departmentController.dispose();
    _designationController.dispose();
    _roleController.dispose();
    _mobileController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _fetchUsers() {
    ref
        .read(commonUsersProvider(widget.role).notifier)
        .fetchUsers(_queryParams);
  }

  void _onSearch(String query) {
    setState(() {
      _queryParams = _queryParams.copyWith(commonSearch: query, page: 1);
    });
    _fetchUsers();
  }

  void _applyFilters() {
    final String effectiveRoleName;
    if (widget.role == UserRole.corporate) {
      effectiveRoleName = _roleController.text.trim();
    } else {
      final isAdmin = widget.role.name.toLowerCase() == 'admin';
      effectiveRoleName = _roleController.text.trim().isNotEmpty
          ? _roleController.text.trim()
          : (isAdmin
              ? ''
              : (widget.role.name == 'merchandiser'
                  ? 'merchandizer'
                  : widget.role.name));
    }

    setState(() {
      _queryParams = _queryParams.copyWith(
        username: _usernameController.text.trim(),
        companyName: _companyController.text.trim(),
        department: _departmentController.text.trim(),
        designation: _designationController.text.trim(),
        rolename: effectiveRoleName,
        mobileNo: _mobileController.text.trim(),
        email: _emailController.text.trim(),
        page: 1,
      );
    });
    _fetchUsers();
  }

  /// Clears all filter controllers when switching tabs so each tab starts fresh
  void _clearFiltersOnTabSwitch() {
    _usernameController.clear();
    _companyController.clear();
    _departmentController.clear();
    _designationController.clear();
    _mobileController.clear();
    _emailController.clear();
    // Keep roleController — it gets re-set by _applyFilters based on role/tab
  }

  void _goToPage(int page) {
    setState(() {
      _queryParams = _queryParams.copyWith(page: page);
    });
    _fetchUsers();
  }

  int _getSidebarIndex() {
    switch (widget.role) {
      case UserRole.club:
        return 8;
      case UserRole.coach:
        return 7;
      case UserRole.corporate:
        return 8;
      case UserRole.merchandiser:
        return 8;
      case UserRole.member:
        return 8;
      case UserRole.freelancer:
        return 9;
    }
  }

  void _navigateToAddUser() {
    final theme = RoleSidebarThemes.of(widget.role);
    final accentColor = theme.background.colors.last;
    ComingSoonDialog.show(
      context,
      title: 'Add User - Coming Soon!',
      description:
          'We are actively working on this feature. Stay tuned for upcoming updates!',
      icon: Icons.person_add_outlined,
      gradient: theme.background,
      accentColor: accentColor,
    );
    return;

    final tabLabels = widget.role == UserRole.corporate
        ? ['Admin', 'Employee']
        : ['Internal User', 'Privilege User', 'No Privilege User'];
    final selectedTab = tabLabels[_tabController.index];

    Widget screen;
    switch (widget.role) {
      case UserRole.club:
        screen = club.AddUserScreen(defaultSelectedTab: selectedTab);
        break;
      case UserRole.coach:
        screen = coach.AddUserScreen(defaultSelectedTab: selectedTab);
        break;
      case UserRole.corporate:
        screen = corporate.AddEmployeeScreen(defaultSelectedTab: selectedTab);
        break;
      case UserRole.freelancer:
        screen = freelancer.AddUserScreen(defaultSelectedTab: selectedTab);
        break;
      case UserRole.merchandiser:
        screen = merchandiser.AddUserScreen(defaultSelectedTab: selectedTab);
        break;
      case UserRole.member:
        screen = SharedViewUserScreen(
          role: widget.role,
          defaultSelectedTab: selectedTab,
        );
        break;
    }
    Navigator.push(context, MaterialPageRoute(builder: (context) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final theme = RoleSidebarThemes.of(widget.role);
    final usersState = ref.watch(commonUsersProvider(widget.role));
    final accentColor = theme.background.colors.last;

    final tabLabels = widget.role == UserRole.corporate
        ? ['Admin', 'Employee']
        : ['Internal User', 'Privilege User', 'No Privilege User'];
    final selectedTab = tabLabels[_tabController.index];

    return Scaffold(
      backgroundColor: const Color(0xFFF1F6FA),
      appBar: CustomAppBar(
        title: 'USERS',
        role: widget.role,
        actionText: '+ Add User',
        backgroundColor: const Color(0xFFF1F6FA),
        onActionTap: _navigateToAddUser,
      ),
      drawer: Drawer(
        elevation: 0,
        child: SafeArea(
          child: RoleSidebar(
            role: widget.role,
            selectedIndex: _getSidebarIndex(),
            edgeToEdge: true,
            onSelectIndex: (i) =>
                RoleNavigationManager.navigateToScreen(context, widget.role, i),
            onProfileTap: () =>
                RoleNavigationManager.navigateToProfile(context, widget.role),
            onSignOut: () => AuthUtils.handleLogoutFromContext(context),
          ),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Search Section
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 8.0,
            ),
            child: SearchMenuBar(
              controller: _searchController,
              onSearch: () => _onSearch(_searchController.text),
              onChanged: (v) => setState(() {}),
              showFilter: false,
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10.0),
            child: UsersAdvancedFilterBar(
              usernameController: _usernameController,
              companyController: _companyController,
              departmentController: _departmentController,
              designationController: _designationController,
              roleController: _roleController,
              mobileController: _mobileController,
              emailController: _emailController,
              currentOrderBy: _queryParams.orderBy,
              onFilterChanged: _applyFilters,
              onSortChanged: (newOrderBy) {
                setState(() {
                  _queryParams = _queryParams.copyWith(
                    orderBy: newOrderBy,
                    page: 1,
                  );
                });
                _fetchUsers();
              },
            ),
          ),
          const SizedBox(height: 4),

          // Container with white border covering Tabs, Header & List
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(
                horizontal: 10.0,
                vertical: 4.0,
              ),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: Column(
                children: [
                  TabSelector(
                    items: tabLabels,
                    selectedItem: selectedTab,
                    onChanged: (val) {
                      if (val == 'Internal User') {
                        ComingSoonDialog.show(
                          context,
                          title: 'Internal User - Coming Soon!',
                          description:
                              'We are actively working on this feature. Stay tuned for upcoming updates!',
                          icon: Icons.people_outline,
                          gradient: theme.background,
                          accentColor: accentColor,
                        );
                        return;
                      }
                      final newIndex = tabLabels.indexOf(val);
                      if (newIndex != -1 && newIndex != _tabController.index) {
                        _clearFiltersOnTabSwitch();
                        setState(() {
                          _tabController.index = newIndex;
                          final String listType;
                          if (widget.role == UserRole.corporate) {
                            listType = newIndex == 0
                                ? 'admin_user_list'
                                : 'employee_user_list';
                          } else {
                            listType = newIndex == 0
                                ? 'internal_user'
                                : newIndex == 1
                                    ? 'privileged_user'
                                    : 'non_privileged_user';
                          }
                          _queryParams = _queryParams.copyWith(
                            userListType: listType,
                            page: 1,
                            username: '',
                            companyName: '',
                            department: '',
                            designation: '',
                            mobileNo: '',
                            email: '',
                          );
                        });
                        _fetchUsers();
                      }
                    },
                    minTabs: tabLabels.length,
                  ),

                  // Header Bar (Fields | Details)
                  const ListFieldsHeader(
                    margin: EdgeInsets.symmetric(
                      horizontal: 6.0,
                      vertical: 6.0,
                    ),
                  ),

                  // List View
                  Expanded(
                    child: usersState.paginationModel.when(
                      data: (paginationData) {
                        if (paginationData.data.isEmpty) {
                          return RefreshIndicator(
                            color: accentColor,
                            onRefresh: () async => _fetchUsers(),
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.people_outline,
                                    size: 64,
                                    color: Colors.grey.shade400,
                                  ),
                                  const SizedBox(height: 16),
                                  const Text(
                                    'No users found.',
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }
                        return Column(
                          children: [
                            Expanded(
                              child: RefreshIndicator(
                                color: accentColor,
                                onRefresh: () async => _fetchUsers(),
                                child: ListView.builder(
                                  padding: const EdgeInsets.only(top: 8),
                                  itemCount: paginationData.data.length,
                                  itemBuilder: (context, index) {
                                    final user = paginationData.data[index];
                                    return CommonUserCard(
                                      user: user,
                                      gradient: theme.background,
                                      accentColor: accentColor,
                                      showVerifiedBadge: selectedTab == 'Privilege User',
                                      onView: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => SharedViewUserScreen(
                                              role: widget.role,
                                              user: user,
                                              defaultSelectedTab:
                                                  selectedTab, // Pass the currently active tab
                                            ),
                                          ),
                                        );
                                      },
                                      onDelete: () async {
                                        final confirm = await showDialog<bool>(
                                          context: context,
                                          builder: (context) {
                                            return AlertDialog(
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(16),
                                              ),
                                              title: Text(
                                                'Delete User',
                                                style: TextStyle(
                                                  color: accentColor,
                                                  fontWeight: FontWeight.bold,
                                                  fontFamily: 'Montserrat',
                                                ),
                                              ),
                                              content: Text(
                                                'Are you sure you want to delete ${user.username}?',
                                                style: const TextStyle(
                                                  fontFamily: 'Poppins',
                                                ),
                                              ),
                                              actions: [
                                                TextButton(
                                                  onPressed: () =>
                                                      Navigator.pop(
                                                        context,
                                                        false,
                                                      ),
                                                  child: const Text(
                                                    'Cancel',
                                                    style: TextStyle(
                                                      color: Colors.grey,
                                                    ),
                                                  ),
                                                ),
                                                Container(
                                                  decoration: BoxDecoration(
                                                    gradient: theme.background,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          8,
                                                        ),
                                                  ),
                                                  child: TextButton(
                                                    onPressed: () =>
                                                        Navigator.pop(
                                                          context,
                                                          true,
                                                        ),
                                                    child: const Text(
                                                      'Delete',
                                                      style: TextStyle(
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            );
                                          },
                                        );

                                        if (confirm == true && mounted) {
                                          AppLoader.show(context);
                                          try {
                                            final success = await ref
                                                .read(
                                                  commonUsersProvider(
                                                    widget.role,
                                                  ).notifier,
                                                )
                                                .deleteUser(user.id);

                                            if (context.mounted) {
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    success
                                                        ? 'User deleted successfully'
                                                        : 'Failed to delete user',
                                                  ),
                                                  backgroundColor: success
                                                      ? Colors.green
                                                      : Colors.red,
                                                ),
                                              );
                                            }
                                          } finally {
                                            if (context.mounted) {
                                              AppLoader.hide(context);
                                            }
                                          }
                                        }
                                      },
                                    );
                                  },
                                ),
                              ),
                            ),
                            _buildPagination(paginationData, accentColor),
                          ],
                        );
                      },
                      loading: () => const UserListShimmer(),
                      error: (err, _) => Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.error_outline,
                              size: 48,
                              color: Colors.red,
                            ),
                            const SizedBox(height: 16),
                            Text('Error: $err'),
                            ElevatedButton(
                              onPressed: _fetchUsers,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: accentColor,
                                foregroundColor: Colors.white,
                              ),
                              child: const Text('Retry'),
                            ),
                          ],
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

  Widget _buildSearchBar(Gradient gradient, Color accent) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      child: Row(
        children: [
          Row(
            children: [
              const Text(
                'Show ',
                style: TextStyle(
                  fontSize: 13,
                  color: Color(0xFF6B7280),
                  fontFamily: 'Poppins',
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 4,
                    ),
                  ],
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: _queryParams.perPage,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF1F2937),
                      fontFamily: 'Poppins',
                    ),
                    items: [10, 25, 50, 100]
                        .map(
                          (v) => DropdownMenuItem(
                            value: v,
                            child: Text(v.toString()),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setState(() {
                          _queryParams = _queryParams.copyWith(
                            perPage: v,
                            page: 1,
                          );
                        });
                        _fetchUsers();
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              decoration: BoxDecoration(
                gradient: gradient,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.25),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onSubmitted: _onSearch,
                      onChanged: (v) => setState(() {}),
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.black,
                        fontFamily: 'Poppins',
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search users...',
                        hintStyle: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          fontFamily: 'Poppins',
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 8,
                          horizontal: 10,
                        ),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? GestureDetector(
                                onTap: () {
                                  _searchController.clear();
                                  _onSearch('');
                                },
                                child: const Icon(
                                  Icons.close,
                                  size: 18,
                                  color: Colors.white70,
                                ),
                              )
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  GestureDetector(
                    onTap: () => _onSearch(_searchController.text),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.search,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 3),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar(Color accent, List<String> tabLabels) {
    return SizedBox(
      height: 48,
      child: TabBar(
        controller: _tabController,
        labelColor: accent,
        unselectedLabelColor: const Color(0xFF6B7280),
        labelStyle: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 14,
          fontFamily: 'Montserrat',
        ),
        unselectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w500,
          fontSize: 13,
          fontFamily: 'Montserrat',
        ),
        indicatorColor: accent,
        indicatorSize: TabBarIndicatorSize.tab,
        tabs: tabLabels.map((name) => Tab(text: name)).toList(),
      ),
    );
  }

  void _showFiltersBottomSheet(BuildContext context, Color accentColor) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setSheetState) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 10,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Filter Users',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Montserrat',
                            color: Color(0xFF1F2937),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setSheetState(() {
                              _usernameController.clear();
                              _companyController.clear();
                              _departmentController.clear();
                              final resetRoleName =
                                  widget.role == UserRole.corporate
                                  ? ''
                                  : (widget.role.name == 'merchandiser'
                                        ? 'merchandizer'
                                        : widget.role.name);
                              _roleController.text = resetRoleName;
                              _mobileController.clear();
                              _emailController.clear();
                            });
                            _applyFilters();
                            Navigator.pop(context);
                          },
                          child: const Text(
                            'Reset All',
                            style: TextStyle(
                              color: Color(0xFFEF4444),
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Poppins',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _filterRow(
                            'User Name',
                            _textField(
                              _usernameController,
                              'Enter username',
                              setSheetState,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _filterRow(
                            'Company Name',
                            _textField(
                              _companyController,
                              'Enter company',
                              setSheetState,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _filterRow(
                            'Department',
                            _textField(
                              _departmentController,
                              'Enter department',
                              setSheetState,
                            ),
                          ),
                        ),
                        if (widget.role.name.toLowerCase() == 'admin') ...[
                          const SizedBox(width: 12),
                          Expanded(
                            child: _filterRow(
                              'Role Name',
                              _textField(
                                _roleController,
                                'Enter role',
                                setSheetState,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _filterRow(
                            'Mobile Number',
                            _textField(
                              _mobileController,
                              'Enter mobile',
                              setSheetState,
                              isPhone: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _filterRow(
                            'Email Address',
                            _textField(
                              _emailController,
                              'Enter email',
                              setSheetState,
                              isEmail: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              side: const BorderSide(color: Color(0xFFD1D5DB)),
                            ),
                            child: const Text(
                              'Cancel',
                              style: TextStyle(
                                color: Color(0xFF374151),
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Montserrat',
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.pop(context);
                              _applyFilters();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: accentColor,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              elevation: 0,
                            ),
                            child: const Text(
                              'Apply Filters',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Montserrat',
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _filterRow(String label, Widget child) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(
          color: Color(0xFF374151),
          fontSize: 12,
          fontFamily: 'Montserrat',
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 8),
      child,
    ],
  );

  Widget _textField(
    TextEditingController controller,
    String hint,
    StateSetter setSheetState, {
    bool isEmail = false,
    bool isPhone = false,
  }) => TextField(
    controller: controller,
    keyboardType: isEmail
        ? TextInputType.emailAddress
        : (isPhone ? TextInputType.phone : TextInputType.text),
    onChanged: (v) => setSheetState(() {}),
    style: const TextStyle(
      fontSize: 13,
      color: Colors.black,
      fontFamily: 'Poppins',
    ),
    decoration: InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: Color(0xFF9CA3AF),
        fontSize: 13,
        fontFamily: 'Poppins',
      ),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFF10B981)),
      ),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
      suffixIconConstraints: const BoxConstraints(minWidth: 30, minHeight: 30),
      suffixIcon: controller.text.isNotEmpty
          ? GestureDetector(
              onTap: () {
                setSheetState(() {
                  controller.clear();
                });
              },
              child: const Icon(Icons.close, size: 16, color: Colors.grey),
            )
          : null,
    ),
    onSubmitted: (_) {
      Navigator.pop(context);
      _applyFilters();
    },
  );

  Widget _buildPagination(CommonUserPaginationModel listData, Color accent) {
    if (listData.lastPage <= 1) return const SizedBox.shrink();

    final from = listData.total == 0
        ? 0
        : ((listData.currentPage - 1) * listData.perPage) + 1;
    final to = (listData.currentPage * listData.perPage).clamp(
      0,
      listData.total,
    );

    return SafeArea(
      //top: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFE5E7EB))),
        ),
        child: Column(
          children: [
            Text(
              'Showing $from to $to of ${listData.total} entries',
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF6B7280),
                fontFamily: 'Poppins',
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _pageBtn(
                  icon: Icons.chevron_left,
                  enabled: listData.currentPage > 1,
                  onTap: () => _goToPage(listData.currentPage - 1),
                  accent: accent,
                ),
                const SizedBox(width: 6),
                ..._pageNumbers(listData, accent),
                const SizedBox(width: 6),
                _pageBtn(
                  icon: Icons.chevron_right,
                  enabled: listData.currentPage < listData.lastPage,
                  onTap: () => _goToPage(listData.currentPage + 1),
                  accent: accent,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _pageBtn({
    IconData? icon,
    String? label,
    required bool enabled,
    required VoidCallback onTap,
    required Color accent,
    bool active = false,
  }) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
        decoration: BoxDecoration(
          color: active ? accent : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: active ? accent : const Color(0xFFE5E7EB)),
        ),
        child: icon != null
            ? Icon(
                icon,
                size: 19,
                color: enabled
                    ? (active ? Colors.white : const Color(0xFF374151))
                    : const Color(0xFFD1D5DB),
              )
            : Text(
                label!,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Montserrat',
                  color: active
                      ? Colors.white
                      : (enabled
                            ? const Color(0xFF374151)
                            : const Color(0xFFD1D5DB)),
                ),
              ),
      ),
    );
  }

  List<Widget> _pageNumbers(CommonUserPaginationModel listData, Color accent) {
    final pages = <Widget>[];
    final cur = listData.currentPage;
    final last = listData.lastPage;

    if (last <= 5) {
      for (int i = 1; i <= last; i++) {
        pages.add(
          _pageBtn(
            label: '$i',
            enabled: true,
            active: i == cur,
            onTap: () => _goToPage(i),
            accent: accent,
          ),
        );
        if (i < last) pages.add(const SizedBox(width: 4));
      }
    } else {
      pages.add(
        _pageBtn(
          label: '1',
          enabled: true,
          active: cur == 1,
          onTap: () => _goToPage(1),
          accent: accent,
        ),
      );
      pages.add(const SizedBox(width: 4));
      if (cur > 3) {
        pages.add(const Text('…', style: TextStyle(color: Color(0xFF6B7280))));
        pages.add(const SizedBox(width: 4));
      }
      int start = (cur - 1).clamp(2, last - 1);
      int end = (cur + 1).clamp(2, last - 1);
      if (cur <= 3) end = 4;
      if (cur >= last - 2) start = last - 3;
      for (int i = start; i <= end; i++) {
        pages.add(
          _pageBtn(
            label: '$i',
            enabled: true,
            active: i == cur,
            onTap: () => _goToPage(i),
            accent: accent,
          ),
        );
        pages.add(const SizedBox(width: 4));
      }
      if (cur < last - 2) {
        pages.add(const Text('…', style: TextStyle(color: Color(0xFF6B7280))));
        pages.add(const SizedBox(width: 4));
      }
      pages.add(
        _pageBtn(
          label: '$last',
          enabled: true,
          active: cur == last,
          onTap: () => _goToPage(last),
          accent: accent,
        ),
      );
    }
    return pages;
  }
}
