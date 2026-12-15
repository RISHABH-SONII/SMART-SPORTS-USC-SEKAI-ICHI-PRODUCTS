import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:smart_sports/core/providers/referral_provider.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/core/utils/auth_utils.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/role_specific/for_all/referrals/common_invite_referral_dialog.dart';
import 'package:smart_sports/role_specific/for_all/referrals/common_referral_card.dart';
import 'package:smart_sports/role_specific/for_all/referrals/common_referral_card_shimmer.dart';
import 'package:smart_sports/shared/navigation/role_navigation_manager.dart';
import 'package:smart_sports/shared/widgets/custom_app_bar.dart';
import 'package:smart_sports/shared/widgets/list_fields_header.dart';
import 'package:smart_sports/shared/widgets/role_sidebar.dart';
import 'package:smart_sports/shared/widgets/search_menu_bar.dart';

class CommonReferralsPage extends ConsumerStatefulWidget {
  final UserRole role;
  const CommonReferralsPage({super.key, required this.role});

  @override
  ConsumerState<CommonReferralsPage> createState() =>
      _CommonReferralsPageState();
}

class _CommonReferralsPageState extends ConsumerState<CommonReferralsPage> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final int _perPage = 1000;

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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(referralProvider.notifier).fetchReferrals(perPage: _perPage);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Map<String, dynamic> _getFilterMap() {
    final f = <String, dynamic>{};
    if (_searchController.text.isNotEmpty) {
      f['common_search'] = _searchController.text;
    }
    return f;
  }

  void _applySearch() {
    final f = _getFilterMap();
    ref
        .read(referralProvider.notifier)
        .fetchReferrals(filters: f, perPage: _perPage);
  }

  void _showInviteDialog() => showDialog(
    context: context,
    builder: (_) => CommonInviteReferralDialog(role: widget.role),
  );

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
        return 6;
      case UserRole.freelancer:
        return 9;
    }
  }

  @override
  Widget build(BuildContext context) {
    final referralState = ref.watch(referralProvider);
    final accent = _roleAccent();

    return Scaffold(
      backgroundColor: const Color(0xFFF1F6FA),
      appBar: CustomAppBar(
        title: 'REFERRALS',
        role: widget.role,
        actionText: 'Invite Referrals',
        actionWidth: 100.w,
        actionHeight: 33.h,
        actionGradient: AppTheme.darkNavyGradient,
        onActionTap: _showInviteDialog,
      ),
      drawer: _buildDrawer(),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 8.0,
            ),
            child: SearchMenuBar(
              controller: _searchController,
              onChanged: (val) {
                if (val.isEmpty) {
                  _applySearch();
                }
                setState(() {});
              },
              onSearch: () => _applySearch(),
              showFilter: false,
            ),
          ),

          // List Container with white border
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
                  SizedBox(height: 16),
                  const ListFieldsHeader(
                    leftTitle: 'Fields',
                    rightTitle: 'Details',
                    margin: EdgeInsets.symmetric(horizontal: 6.0),
                  ),
                  Expanded(
                    child: referralState.referrals.when(
                      data: (listData) {
                        if (listData.data.isEmpty)
                          return _buildEmptyState(accent);
                        return RefreshIndicator(
                          color: accent,
                          onRefresh: () => ref
                              .read(referralProvider.notifier)
                              .fetchReferrals(
                                filters: _getFilterMap(),
                                perPage: _perPage,
                              ),
                          child: ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            itemCount: listData.data.length,
                            itemBuilder: (_, i) => CommonReferralCard(
                              referral: listData.data[i],
                              role: widget.role,
                              onTap: () {},
                            ),
                          ),
                        );
                      },
                      loading: () => const ReferralListShimmer(),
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
                                  .read(referralProvider.notifier)
                                  .fetchReferrals(perPage: _perPage),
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

  Widget _buildEmptyState(Color accent) => SingleChildScrollView(
    physics: const AlwaysScrollableScrollPhysics(),
    child: Padding(
      padding: const EdgeInsets.only(top: 100),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.people_outline,
              size: 72,
              color: accent.withValues(alpha: 0.35),
            ),
            const SizedBox(height: 16),
            const Text(
              'No referrals found',
              style: TextStyle(
                fontSize: 18,
                color: AppTheme.emptyStateTitle,
                fontWeight: FontWeight.w600,
                fontFamily: 'Montserrat',
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Try adjusting your search query',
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
