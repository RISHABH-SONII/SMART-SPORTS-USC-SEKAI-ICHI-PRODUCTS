import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:smart_sports/core/providers/customer_support_provider.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/core/utils/auth_utils.dart';
import 'package:smart_sports/core/utils/app_date_utils.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/role_specific/for_all/customer_support/common_raise_ticket_dialog.dart';
import 'package:smart_sports/role_specific/for_all/customer_support/common_support_ticket_card.dart';
import 'package:smart_sports/role_specific/for_all/customer_support/common_support_ticket_card_shimmer.dart';
import 'package:smart_sports/shared/navigation/role_navigation_manager.dart';
import 'package:smart_sports/shared/widgets/custom_app_bar.dart';
import 'package:smart_sports/shared/widgets/list_fields_header.dart';
import 'package:smart_sports/shared/widgets/role_sidebar.dart';
import 'package:smart_sports/shared/widgets/search_menu_bar.dart';
import 'package:smart_sports/shared/widgets/tab_selector.dart';

class CommonCustomerSupportPage extends ConsumerStatefulWidget {
  final UserRole role;
  const CommonCustomerSupportPage({super.key, required this.role});

  @override
  ConsumerState<CommonCustomerSupportPage> createState() =>
      _CommonCustomerSupportPageState();
}

class _CommonCustomerSupportPageState
    extends ConsumerState<CommonCustomerSupportPage> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  String _selectedStatus = 'Select';
  String _selectedCategory = 'Select';
  DateTime? _createdDate;
  DateTime? _resolvedDate;
  final TextEditingController _complaintTitleController =
      TextEditingController();
  final TextEditingController _complaintFromController =
      TextEditingController();
  bool _showFilters = false;
  final int _perPage = 10;
  String _selectedTab = 'Open';
  bool _isLoadingMore = false;
  Timer? _debounceTimer;

  void _debounceApplyFilters({int delayMs = 400}) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(Duration(milliseconds: delayMs), () {
      if (mounted) {
        _applyFilters();
      }
    });
  }

  final List<String> _categories = [
    'Select',
    'Behavior',
    'Discipline',
    'Property',
    'Equipment',
    'Staff',
    'Facility',
    'Safety',
    'Other',
  ];

  final List<String> _statusOptions = [
    'Select',
    'Open',
    'Closed',
  ];

  Color _roleAccent() {
    switch (widget.role) {
      case UserRole.corporate:
        return AppTheme.roleCorporate;
      case UserRole.club:
        return AppTheme.roleClub;
      case UserRole.merchandiser:
        return AppTheme.roleMerchandiser;
      case UserRole.coach:
        return AppTheme.roleCoach;
      case UserRole.freelancer:
        return AppTheme.roleFreelancer;
      case UserRole.member:
        return AppTheme.roleMember;
    }
  }

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(customerSupportProvider.notifier)
          .fetchTickets(perPage: _perPage);
    });
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _scrollController.removeListener(_onScroll);
    _searchController.dispose();
    _complaintTitleController.dispose();
    _complaintFromController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;
    const threshold = 200.0;

    if (maxScroll - currentScroll <= threshold && !_isLoadingMore) {
      _loadMore();
    }
  }

  Future<void> _loadMore() async {
    final ticketsData = ref.read(customerSupportProvider).tickets.asData?.value;
    if (ticketsData != null && ticketsData.currentPage < ticketsData.lastPage) {
      setState(() {
        _isLoadingMore = true;
      });
      await ref.read(customerSupportProvider.notifier).fetchNextPage();
      if (mounted) {
        setState(() {
          _isLoadingMore = false;
        });
      }
    }
  }

  Map<String, dynamic> _getFilterMap() {
    final f = <String, dynamic>{};
    f['orderBy'] = 'id|DESC';
    if (_selectedStatus != 'Select') {
      f['status'] = _selectedStatus.toLowerCase();
    }
    if (_selectedCategory != 'Select') {
      f['category'] = _selectedCategory == 'Behavior'
          ? 'behavioral'
          : _selectedCategory.toLowerCase();
    }
    if (_createdDate != null) {
      f['complaint_date'] = DateFormat('yyyy-MM-dd').format(_createdDate!);
    }
    if (_resolvedDate != null) {
      f['date_resolved'] = DateFormat('yyyy-MM-dd').format(_resolvedDate!);
    }
    if (_complaintTitleController.text.isNotEmpty) {
      f['title'] = _complaintTitleController.text;
    }
    if (_searchController.text.isNotEmpty) {
      f['common_search'] = _searchController.text;
    }
    if (_complaintFromController.text.isNotEmpty) {
      f['complaint_from'] = _complaintFromController.text;
    }
    return f;
  }

  void _applyFilters() {
    _debounceTimer?.cancel();
    final f = _getFilterMap();
    ref
        .read(customerSupportProvider.notifier)
        .fetchTickets(filters: f, perPage: _perPage);
  }

  void _showRaiseComplaintDialog() => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (context) => CommonRaiseTicketScreen(role: widget.role),
    ),
  );

  Future<void> _selectDate(BuildContext ctx, bool isComplaint) async {
    final picked = await showDatePicker(
      context: ctx,
      initialDate:
          (isComplaint ? _createdDate : _resolvedDate) ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
      builder: (c, child) => Theme(
        data: Theme.of(
          c,
        ).copyWith(colorScheme: ColorScheme.light(primary: _roleAccent())),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(
        () => isComplaint ? _createdDate = picked : _resolvedDate = picked,
      );
      _applyFilters();
    }
  }

  int _getSidebarIndex() {
    switch (widget.role) {
      case UserRole.club:
        return 10;
      case UserRole.coach:
        return 9;
      case UserRole.corporate:
        return 10;
      case UserRole.merchandiser:
        return 10;
      case UserRole.member:
        return 9;
      case UserRole.freelancer:
        return 10;
    }
  }

  @override
  Widget build(BuildContext context) {
    final supportState = ref.watch(customerSupportProvider);
    final accent = _roleAccent();

    return Scaffold(
      backgroundColor: const Color(0xFFF1F6FA),
      appBar: CustomAppBar(
        title: 'MY COMPLAINTS',
        role: widget.role,
        actionText: 'Raise A Complaint',
        actionWidth: 125.w,
        actionHeight: 30.h,
        actionGradient: AppTheme.darkNavyGradient,
        onActionTap: _showRaiseComplaintDialog,
      ),
      drawer: _buildDrawer(),
      body: Column(
        children: [
          // Search bar row
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 8.0,
            ),
            child: SearchMenuBar(
              controller: _searchController,
              onChanged: (val) {
                setState(() {});
                _debounceApplyFilters();
              },
              onSearch: () {
                _debounceTimer?.cancel();
                _applyFilters();
              },
              showFilter: true,
              isFilterActive: _showFilters,
              onFilterTap: () => setState(() => _showFilters = !_showFilters),
            ),
          ),

          // Filters panel (collapsible)
          if (_showFilters) _buildFiltersPanel(accent),

          // Main Ticket List Container with White Border
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(
                horizontal: 10.0,
                vertical: 4.0,
              ),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.white, width: 1),
              ),
              child: Column(
                children: [
                  TabSelector(
                    items: const ['Open', 'Resolved'],
                    selectedItem: _selectedTab,
                    onChanged: (tab) => setState(() => _selectedTab = tab),
                    minTabs: 2,
                  ),
                  const SizedBox(height: 8),
                  const ListFieldsHeader(
                    leftTitle: 'Fields',
                    rightTitle: 'Details',
                    margin: EdgeInsets.symmetric(
                      horizontal: 6.0,
                      vertical: 6.0,
                    ),
                  ),
                  Expanded(
                    child: supportState.tickets.when(
                      data: (listData) {
                        final filteredList = listData.data.where((ticket) {
                          final status = ticket.status.toLowerCase();
                          bool statusMatches = false;
                          if (_selectedTab == 'Open') {
                            statusMatches = status == 'open' ||
                                status == 'in progress' ||
                                status == 'in-progress';
                          } else {
                            statusMatches =
                                status == 'resolved' || status == 'closed';
                          }
                          if (!statusMatches) return false;

                          if (_complaintTitleController.text
                              .trim()
                              .isNotEmpty) {
                            final q = _complaintTitleController.text
                                .trim()
                                .toLowerCase();
                            if (!ticket.title.toLowerCase().contains(q)) {
                              return false;
                            }
                          }

                          if (_searchController.text.trim().isNotEmpty) {
                            final q =
                                _searchController.text.trim().toLowerCase();
                            final inTitle =
                                ticket.title.toLowerCase().contains(q);
                            final inDesc =
                                ticket.description.toLowerCase().contains(q);
                            final inFrom = (ticket.ticketFrom ??
                                    ticket.complainantName ??
                                    '')
                                .toLowerCase()
                                .contains(q);
                            if (!inTitle && !inDesc && !inFrom) {
                              return false;
                            }
                          }

                          if (_complaintFromController.text.trim().isNotEmpty) {
                            final q = _complaintFromController.text
                                .trim()
                                .toLowerCase();
                            final inFrom = (ticket.ticketFrom ??
                                    ticket.complainantName ??
                                    '')
                                .toLowerCase()
                                .contains(q);
                            if (!inFrom) {
                              return false;
                            }
                          }

                          return true;
                        }).toList();

                        if (filteredList.isEmpty) {
                          return RefreshIndicator(
                            color: accent,
                            onRefresh: () => ref
                                .read(customerSupportProvider.notifier)
                                .fetchTickets(
                                  filters: _getFilterMap(),
                                  perPage: _perPage,
                                ),
                            child: _buildEmptyState(accent),
                          );
                        }

                        return RefreshIndicator(
                          color: accent,
                          onRefresh: () => ref
                              .read(customerSupportProvider.notifier)
                              .fetchTickets(
                                filters: _getFilterMap(),
                                perPage: _perPage,
                              ),
                          child: ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            itemCount:
                                filteredList.length + (_isLoadingMore ? 1 : 0),
                            itemBuilder: (_, i) {
                              if (i < filteredList.length) {
                                return CommonSupportTicketCard(
                                  ticket: filteredList[i],
                                  role: widget.role,
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            CommonRaiseTicketScreen(
                                              role: widget.role,
                                              ticket: filteredList[i],
                                            ),
                                      ),
                                    );
                                  },
                                );
                              } else {
                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16.0,
                                  ),
                                  child: Center(
                                    child: SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: accent,
                                      ),
                                    ),
                                  ),
                                );
                              }
                            },
                          ),
                        );
                      },
                      loading: () =>
                          const SupportTicketListShimmer(itemCount: 5),
                      error: (e, _) => Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.error_outline,
                              size: 48,
                              color: AppTheme.error,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Error: $e',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontFamily: 'Poppins'),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: () => ref
                                  .read(customerSupportProvider.notifier)
                                  .fetchTickets(perPage: _perPage),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: accent,
                                foregroundColor: AppTheme.white,
                              ),
                              child: const Text(
                                'Retry',
                                style: TextStyle(fontFamily: 'Montserrat'),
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
          ),
        ],
      ),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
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
    );
  }

  Widget _buildFiltersPanel(Color accent) {
    return Container(
      decoration: const BoxDecoration(gradient: AppTheme.darkNavyGradient),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _filterRow(
                  'Subject / Title',
                  _textField(_complaintTitleController, 'Enter title'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _filterRow(
                  'Category',
                  _dropdownField(_selectedCategory, _categories, (v) {
                    setState(() => _selectedCategory = v ?? 'Select');
                    _applyFilters();
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _filterRow(
                  'Date of Complaint',
                  _dateField(
                    'Date of Complaint',
                    _createdDate != null
                        ? AppDateUtils.formatGlobalDate(ref, _createdDate!)
                        : 'Select Date',
                    () => _selectDate(context, true),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _filterRow(
                  'Date Resolved',
                  _dateField(
                    'Date Resolved',
                    _resolvedDate != null
                        ? AppDateUtils.formatGlobalDate(ref, _resolvedDate!)
                        : 'Select Date',
                    () => _selectDate(context, false),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _filterRow(
                  'Status',
                  _dropdownField(_selectedStatus, _statusOptions, (v) {
                    setState(() => _selectedStatus = v ?? 'Select');
                    _applyFilters();
                  }),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _filterRow(
                  'Complaint From',
                  _textField(
                    _complaintFromController,
                    'Search',
                  ),
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () {
                _debounceTimer?.cancel();
                setState(() {
                  _selectedStatus = 'Select';
                  _selectedCategory = 'Select';
                  _createdDate = null;
                  _resolvedDate = null;
                  _complaintTitleController.clear();
                  _complaintFromController.clear();
                  _searchController.clear();
                });
                ref
                    .read(customerSupportProvider.notifier)
                    .fetchTickets(perPage: _perPage);
              },
              icon: const Icon(Icons.refresh, color: Colors.white70, size: 16),
              label: const Text(
                'Clear All',
                style: TextStyle(
                  color: Colors.white70,
                  fontFamily: 'Poppins',
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterRow(String label, Widget child) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontFamily: 'Montserrat',
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
      const SizedBox(height: 6),
      child,
    ],
  );

  Widget _textField(TextEditingController controller, String hint) => Row(
    children: [
      Expanded(
        child: TextField(
          controller: controller,
          onChanged: (v) {
            setState(() {});
            _debounceApplyFilters();
          },
          style: const TextStyle(
            fontSize: 12,
            color: Colors.black,
            fontFamily: 'Poppins',
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
              color: Colors.grey,
              fontSize: 12,
              fontFamily: 'Poppins',
            ),
            border: InputBorder.none,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              vertical: 10,
              horizontal: 5,
            ),
            suffixIconConstraints: const BoxConstraints(
              minWidth: 30,
              minHeight: 30,
            ),
            suffixIcon: controller.text.isNotEmpty
                ? GestureDetector(
                    onTap: () {
                      _debounceTimer?.cancel();
                      controller.clear();
                      _applyFilters();
                      setState(() {});
                    },
                    child: const Icon(
                      Icons.close,
                      size: 16,
                      color: Colors.grey,
                    ),
                  )
                : null,
          ),
          onSubmitted: (_) {
            _debounceTimer?.cancel();
            _applyFilters();
          },
        ),
      ),
      const SizedBox(width: 3),
      Image.asset('assets/images/filter_icon.png', height: 33),
    ],
  );

  Widget _dateField(String label, String value, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black,
                    fontFamily: 'Poppins',
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(width: 3),
            Image.asset('assets/images/filter_icon.png', height: 33),
          ],
        ),
      );

  Widget _dropdownField(
    String value,
    List<String> items,
    ValueChanged<String?> onChanged,
  ) => Row(
    children: [
      Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: items.contains(value) ? value : items.first,
              isExpanded: true,
              dropdownColor: Colors.white,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.black,
                fontFamily: 'Poppins',
              ),
              iconEnabledColor: Colors.grey,
              onChanged: onChanged,
              items: items
                  .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                  .toList(),
            ),
          ),
        ),
      ),
      const SizedBox(width: 3),
      Image.asset('assets/images/filter_icon.png', height: 33),
    ],
  );

  Widget _buildEmptyState(Color accent) => SingleChildScrollView(
    physics: const AlwaysScrollableScrollPhysics(),
    child: Padding(
      padding: const EdgeInsets.only(top: 100),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.support_agent_outlined,
              size: 72,
              color: accent.withValues(alpha: 0.35),
            ),
            const SizedBox(height: 16),
            const Text(
              'No complaints found',
              style: TextStyle(
                fontSize: 18,
                color: AppTheme.emptyStateTitle,
                fontWeight: FontWeight.w600,
                fontFamily: 'Montserrat',
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Try adjusting your search or filters',
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.emptyStateSubText,
                fontFamily: 'Poppins',
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
