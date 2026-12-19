import 'package:flutter/material.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/profile/widgets/profile_tabs/financials_tab.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/role_specific/for_all/users/widgets/tabs/shared_profile_tab.dart';
import 'package:smart_sports/role_specific/club/screens/users/tabs/club_branches_tab.dart';
import 'package:smart_sports/role_specific/for_all/users/widgets/tabs/common_bank_financials_tab.dart';
import 'package:smart_sports/role_specific/merchandiser/screens/users/tabs/merchandiser_branches_tab.dart';
import 'package:smart_sports/role_specific/coach/screens/users/tabs/coach_associated_clubs_tab.dart';
import 'package:smart_sports/role_specific/freelancer/screens/users/tabs/freelancer_company_details_tab.dart';
import 'package:smart_sports/role_specific/corporate/screens/users/tabs/corporate_member_tab.dart';
import 'package:smart_sports/role_specific/member/screens/users/tabs/member_family_details_tab.dart';
import 'package:smart_sports/role_specific/for_all/users/widgets/tabs/common_user_subscriptions_tab.dart';

class TabConfig {
  final String title;
  final Widget content;

  TabConfig({required this.title, required this.content});
}

class TabFactory {
  static List<TabConfig> getTabs(
    UserRole role,
    int? userId,
    BuildContext context, {
    String? selectedRoleName,
    String? selectedTabName,
    String? subscriptionMembershipType,
    bool isEditMode = false,
    GlobalKey<SharedProfileTabState>? profileTabKey,
  }) {
    if (userId == null || userId == 0) {
      // Adding a new user mode
      final defaultTab =
          (role == UserRole.corporate) ? 'Admin' : 'Privilege User';
      final activeTab = selectedTabName ?? defaultTab;
      if (role == UserRole.corporate) {
        return [
          TabConfig(
            title: 'Admin',
            content: SharedProfileTab(
              key: activeTab == 'Admin'
                  ? (profileTabKey ?? const ValueKey('AdminTab'))
                  : const ValueKey('AdminTab'),
              role: role,
              userId: userId,
              defaultRoleName: 'Admin',
              isEditMode: true,
            ),
          ),
          TabConfig(
            title: 'Employee',
            content: SharedProfileTab(
              key: activeTab == 'Employee'
                  ? (profileTabKey ?? const ValueKey('EmployeeTab'))
                  : const ValueKey('EmployeeTab'),
              role: role,
              userId: userId,
              defaultRoleName: 'Employee',
              isEditMode: true,
            ),
          ),
        ];
      } else if (role != UserRole.member) {
        return [
          TabConfig(
            title: 'Internal User',
            content: SharedProfileTab(
              key: activeTab == 'Internal User'
                  ? (profileTabKey ?? const ValueKey('InternalUserTab'))
                  : const ValueKey('InternalUserTab'),
              role: role,
              userId: userId,
              defaultRoleName: 'Internal User',
              isEditMode: true,
            ),
          ),
          TabConfig(
            title: 'Privilege User',
            content: SharedProfileTab(
              key: activeTab == 'Privilege User'
                  ? (profileTabKey ?? const ValueKey('PrivilegeUserTab'))
                  : const ValueKey('PrivilegeUserTab'),
              role: role,
              userId: userId,
              defaultRoleName: 'Privilege User',
              isEditMode: true,
            ),
          ),
          TabConfig(
            title: 'No Privilege User',
            content: SharedProfileTab(
              key: activeTab == 'No Privilege User'
                  ? (profileTabKey ?? const ValueKey('NoPrivilegeUserTab'))
                  : const ValueKey('NoPrivilegeUserTab'),
              role: role,
              userId: userId,
              defaultRoleName: 'No Privilege User',
              isEditMode: true,
            ),
          ),
        ];
      }
    }

    List<TabConfig> tabs = [
      TabConfig(
        title: 'Profile',
        content: SharedProfileTab(
          key: profileTabKey ?? const ValueKey('ProfileTab'),
          role: role, 
          userId: userId, 
          defaultRoleName: selectedRoleName,
          isEditMode: isEditMode,
        ),
      ),
    ];

    if (userId != null && userId > 0) {
      // 2. Role Specific Tab
      switch (role) {
        case UserRole.corporate:
          tabs.add(
            TabConfig(
              title: 'Member',
              content: CorporateMemberTab(userId: userId, role: role),
            ),
          );
          break;
        case UserRole.club:
          tabs.add(
            TabConfig(
              title: 'Branches',
              content: ClubBranchesTab(role: role, userId: userId),
            ),
          );
          break;
        case UserRole.member:
          tabs.add(
            TabConfig(
              title: 'Family Details',
              content: MemberFamilyDetailsTab(userId: userId, role: role),
            ),
          );
          break;
        case UserRole.coach:
          tabs.add(
            TabConfig(
              title: 'Associated Clubs',
              content: CoachAssociatedClubsTab(userId: userId, role: role),
            ),
          );
          break;
        case UserRole.merchandiser:
          tabs.add(
            TabConfig(
              title: 'Branches',
              content: MerchandiserBranchesTab(userId: userId, role: role),
            ),
          );
          break;
        case UserRole.freelancer:
          tabs.add(
            TabConfig(
              title: 'Company Details',
              content: FreelancerCompanyDetailsTab(userId: userId, role: role),
            ),
          );
          break;
      }

      // 3, 4 & 5. Common Tabs matching Profile (Bank Details, Financials, Subscriptions)
      tabs.add(
        TabConfig(
          title: 'Bank Details',
          content: CommonBankFinancialsTab(userId: userId, role: role),
        ),
      );
      tabs.add(
        TabConfig(
          title: 'Financials',
          content: FinancialsTab(
            roleColor: AppTheme.onboardingActiveNavy,
            isMobile: true,
            userId: userId,
          ),
        ),
      );
      tabs.add(
        TabConfig(
          title: 'Subscriptions',
          content: CommonUserSubscriptionsTab(
            userId: userId,
            role: role,
            membershipType: subscriptionMembershipType,
            isEditMode: false,
          ),
        ),
      );
    }

    return tabs;
  }
}
