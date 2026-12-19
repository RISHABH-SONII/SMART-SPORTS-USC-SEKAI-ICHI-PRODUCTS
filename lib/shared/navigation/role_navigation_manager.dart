import 'package:flutter/material.dart';
import 'package:smart_sports/core/utils/auth_utils.dart';
import 'package:smart_sports/courts/screens/courts_list_page.dart' as club_courts;
import 'package:smart_sports/onboarding/screens/onboarding_screen.dart';
import 'package:smart_sports/profile/screens/club_profile_page.dart' as club_profile;
import 'package:smart_sports/profile/screens/coach_profile_page.dart' as coach_profile;
import 'package:smart_sports/profile/screens/corporate_profile_page.dart'
    as corporate_profile;
import 'package:smart_sports/profile/screens/freelancer_profile_page.dart'
    as freelancer_profile;
import 'package:smart_sports/profile/screens/member_profile_page.dart';
import 'package:smart_sports/profile/screens/merchandiser_profile_page.dart';
import 'package:smart_sports/role_specific/club/screens/bookings/club_bookings_page.dart'
    as club_bookings;
import 'package:smart_sports/role_specific/club/screens/clubs/clubs_page.dart'
    as club_clubs;
// Club imports
import 'package:smart_sports/role_specific/club/screens/events/club_events_page.dart'
    as club_events;
import 'package:smart_sports/role_specific/club/screens/settings/club_settings_page.dart'
    as club_settings;
import 'package:smart_sports/role_specific/club/screens/sponsorships/club_sponsorships_page.dart'
    as club_sponsorships;
import 'package:smart_sports/role_specific/club/screens/users/club_users_page.dart';
import 'package:smart_sports/role_specific/coach/screens/bookings/coach_bookings_page.dart'
    as coach_bookings;
import 'package:smart_sports/role_specific/coach/screens/clubs/coach_page.dart'
    as coach_clubs;
// Coach imports
import 'package:smart_sports/role_specific/coach/screens/events/coach_events_page.dart'
    as coach_events;
import 'package:smart_sports/role_specific/coach/screens/settings/coach_settings_page.dart'
    as coach_settings;
import 'package:smart_sports/role_specific/coach/screens/sponsorships/coach_sponsorships_page.dart'
    as coach_sponsorships;
import 'package:smart_sports/role_specific/coach/screens/users/coach_users_page.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/role_specific/corporate/screens/bookings/corporate_bookings_page.dart'
    as corporate_bookings;
import 'package:smart_sports/role_specific/corporate/screens/clubs/corporate_page.dart'
    as corporate_clubs;
// Corporate imports
import 'package:smart_sports/role_specific/corporate/screens/events/corporate_events_page.dart'
    as corporate_events;
import 'package:smart_sports/role_specific/corporate/screens/sponsorships/corporate_sponsorships_page.dart'
    as corporate_sponsorships;
import 'package:smart_sports/role_specific/corporate/screens/users/corporate_users_page.dart';
import 'package:smart_sports/role_specific/freelancer/screens/bookings/freelancer_bookings_page.dart';
import 'package:smart_sports/role_specific/freelancer/screens/clubs/freelancer_clubs_page.dart';
// Freelancer imports
import 'package:smart_sports/role_specific/freelancer/screens/event_tournament/freelancer_events_page.dart';
import 'package:smart_sports/role_specific/freelancer/screens/membership_plan/freelancer_membership_plan_page.dart';
import 'package:smart_sports/role_specific/freelancer/screens/service/freelancer_service_page.dart';
import 'package:smart_sports/role_specific/freelancer/screens/sponsorships/freelancer_sponsorships_page.dart';
import 'package:smart_sports/role_specific/freelancer/screens/users/freelancer_users_page.dart';
import 'package:smart_sports/role_specific/member/screens/bookings/member_bookings_page.dart';
import 'package:smart_sports/role_specific/member/screens/clubs/member_clubs_page.dart';
// Member imports
import 'package:smart_sports/role_specific/member/screens/events/member_events_page.dart';
import 'package:smart_sports/role_specific/member/screens/settings/member_settings_page.dart';
import 'package:smart_sports/role_specific/member/screens/sponsorships/member_sponsorships_page.dart';
import 'package:smart_sports/role_specific/member/screens/users/member_users_page.dart';
import 'package:smart_sports/role_specific/merchandiser/screens/bookings/merchandiser_bookings_page.dart';
import 'package:smart_sports/role_specific/merchandiser/screens/clubs/merchandiser_page.dart';
// Merchandiser imports
import 'package:smart_sports/role_specific/merchandiser/screens/events/merchandiser_events_page.dart';
import 'package:smart_sports/role_specific/merchandiser/screens/inventory/merchandiser_inventory_page.dart';
import 'package:smart_sports/role_specific/merchandiser/screens/settings/merchandiser_settings_page.dart';
import 'package:smart_sports/role_specific/merchandiser/screens/sponsorships/merchandiser_sponsorships_page.dart';
import 'package:smart_sports/role_specific/merchandiser/screens/users/merchandiser_users_page.dart';
import 'package:smart_sports/shared/widgets/role_sidebar.dart';
import 'package:smart_sports/shared/widgets/coming_soon_dialog.dart';
import 'package:smart_sports/shared/screens/legal_content_screen.dart';
import 'package:smart_sports/shared/screens/terms_of_service_screen.dart';

/// Centralized navigation manager for role-specific screens
/// Handles consistent navigation behavior across all role screens
class RoleNavigationManager {
  static void navigateToScreen(
    BuildContext context,
    UserRole role,
    int index, {
    bool closeDrawer = true,
  }) {
    if (closeDrawer) {
      Navigator.of(context).pop(); // Close drawer first
    }

    // Small delay to ensure drawer closes before navigation
    Future.delayed(const Duration(milliseconds: 100), () {
      if (!context.mounted) return;
      _performNavigation(context, role, index);
    });
  }

  static int getBookingsIndex(UserRole role) {
    switch (role) {
      case UserRole.club:
      case UserRole.merchandiser:
      case UserRole.freelancer:
        return 5;
      case UserRole.coach:
      case UserRole.corporate:
      case UserRole.member:
        return 4;
    }
  }

  static Widget getBookingsScreen(UserRole role) {
    switch (role) {
      case UserRole.club:
        return const club_bookings.ClubBookingsPage();
      case UserRole.coach:
        return const coach_bookings.CoachBookingsPage();
      case UserRole.corporate:
        return const corporate_bookings.CorporateBookingsPage();
      case UserRole.merchandiser:
        return const MerchandiserBookingsPage();
      case UserRole.member:
        return const MemberBookingsPage();
      case UserRole.freelancer:
        return const FreelancerBookingsPage();
    }
  }

  static void navigateToBookings(
    BuildContext context,
    UserRole role, {
    bool closeDrawer = true,
  }) {
    navigateToScreen(
      context,
      role,
      getBookingsIndex(role),
      closeDrawer: closeDrawer,
    );
  }

  static bool _isEventsIndex(UserRole role, int index) {
    switch (role) {
      case UserRole.club:
      case UserRole.merchandiser:
      case UserRole.freelancer:
        return index == 6;
      case UserRole.coach:
      case UserRole.corporate:
      case UserRole.member:
        return index == 5;
    }
  }

  static bool _isSponsorshipsIndex(UserRole role, int index) {
    switch (role) {
      case UserRole.club:
      case UserRole.merchandiser:
      case UserRole.freelancer:
        return index == 7;
      case UserRole.coach:
      case UserRole.corporate:
      case UserRole.member:
        return index == 6;
    }
  }

  static void _performNavigation(BuildContext context, UserRole role, int index) {
    if (index == 99) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => const TermsOfServiceScreen(),
        ),
      );
      return;
    }

    if (_isSponsorshipsIndex(role, index)) {
      ComingSoonDialog.showSponsorships(context);
      return;
    }
    if (_isEventsIndex(role, index)) {
      ComingSoonDialog.showEvents(context);
      return;
    }

    switch (role) {
      case UserRole.club:
        _navigateClubScreen(context, index);
        break;
      case UserRole.coach:
        _navigateCoachScreen(context, index);
        break;
      case UserRole.corporate:
        _navigateCorporateScreen(context, index);
        break;
      case UserRole.merchandiser:
        _navigateMerchandiserScreen(context, index);
        break;
      case UserRole.member:
        _navigateMemberScreen(context, index);
        break;
      case UserRole.freelancer:
        _navigateFreelancerScreen(context, index);
        break;
    }
  }

  static void _navigateClubScreen(BuildContext context, int index) {
    switch (index) {
      case 0:
        // Home (Onboarding)
        Navigator.of(
          context,
        ).pushReplacement(MaterialPageRoute(builder: (_) => const OnboardingScreen(initialCategoryIndex: 0)));
        break;
      case 1:
        // Dashboard - Navigate to Onboarding Dashboard tab
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => const OnboardingScreen(initialCategoryIndex: 1),
          ),
        );
        break;
      case 2:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => RoleRouter.transactionsFor(UserRole.club)),
        );
        break;
      case 3:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const club_courts.CourtsListPage()),
        );
        break;
      case 4:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const club_clubs.ClubsPage()),
        );
        break;
      case 5:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const club_bookings.ClubBookingsPage()),
        );
        break;
      case 6:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const club_events.ClubEventsPage()),
        );
        break;
      case 7:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => const club_sponsorships.ClubSponsorshipsPage(),
          ),
        );
        break;
      case 8:
        Navigator.of(
          context,
        ).pushReplacement(MaterialPageRoute(builder: (_) => const ClubUsersPage()));
        break;
      case 9:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => RoleRouter.referralsFor(UserRole.club)),
        );
        break;
      case 10:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => RoleRouter.customerSupportFor(UserRole.club)),
        );
        break;
      case 11:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const club_settings.ClubSettingsPage()),
        );
        break;
    }
  }

  static void _navigateCoachScreen(BuildContext context, int index) {
    switch (index) {
      case 0:
        Navigator.of(
          context,
        ).pushReplacement(MaterialPageRoute(builder: (_) => const OnboardingScreen(initialCategoryIndex: 0)));
        break;
      case 1:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => const OnboardingScreen(initialCategoryIndex: 1),
          ),
        );
        break;
      case 2:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => RoleRouter.transactionsFor(UserRole.coach)),
        );
        break;
      case 3:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const coach_clubs.ClubsPage()),
        );
        break;
      case 4:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const coach_bookings.CoachBookingsPage()),
        );
        break;
      case 5:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const coach_events.CoachEventsPage()),
        );
        break;
      case 6:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => const coach_sponsorships.CoachSponsorshipsPage(),
          ),
        );
        break;
      case 7:
        Navigator.of(
          context,
        ).pushReplacement(MaterialPageRoute(builder: (_) => const CoachUsersPage()));
        break;
      case 8:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => RoleRouter.referralsFor(UserRole.coach)),
        );
        break;
      case 9:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => RoleRouter.customerSupportFor(UserRole.coach),
          ),
        );
        break;
      case 10:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const coach_settings.CoachSettingsPage()),
        );
        break;
    }
  }

  static void _navigateCorporateScreen(BuildContext context, int index) {
    switch (index) {
      case 0:
        Navigator.of(
          context,
        ).pushReplacement(MaterialPageRoute(builder: (_) => const OnboardingScreen(initialCategoryIndex: 0)));
        break;
      case 1:
        // Dashboard
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => const OnboardingScreen(initialCategoryIndex: 1),
          ),
        );
        break;
      case 2:
        // Transactions
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => RoleRouter.transactionsFor(UserRole.corporate),
          ),
        );
        break;
      case 3:
        // Clubs
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const corporate_clubs.ClubsPage()),
        );
        break;
      case 4:
        // Bookings
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => const corporate_bookings.CorporateBookingsPage(),
          ),
        );
        break;
      case 5:
        // Events / Tournaments
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const corporate_events.CorporateEventsPage()),
        );
        break;
      case 6:
        // Sponsorships
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => const corporate_sponsorships.CorporateSponsorshipsPage(),
          ),
        );
        break;
      case 7:
        // Membership Plan (placeholder - no screen exists yet)
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) =>
                const _CorporatePlaceholder(title: 'Membership Plan', currentIndex: 6),
          ),
        );
        break;
      case 8:
        // Users
        Navigator.of(
          context,
        ).pushReplacement(MaterialPageRoute(builder: (_) => const CorporateUsersPage()));
        break;
      case 9:
        // Referrals
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => RoleRouter.referralsFor(UserRole.corporate)),
        );
        break;
      case 10:
        // Customer Support
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => RoleRouter.customerSupportFor(UserRole.corporate),
          ),
        );
        break;
    }
  }

  static void _navigateMerchandiserScreen(BuildContext context, int index) {
    switch (index) {
      case 0:
        Navigator.of(
          context,
        ).pushReplacement(MaterialPageRoute(builder: (_) => const OnboardingScreen(initialCategoryIndex: 0)));
        break;
      case 1:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => const OnboardingScreen(initialCategoryIndex: 1),
          ),
        );
        break;
      case 2:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => RoleRouter.transactionsFor(UserRole.merchandiser),
          ),
        );
        break;
      case 3:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const MerchandiserInventoryPage()),
        );
        break;
      case 4:
        Navigator.of(
          context,
        ).pushReplacement(MaterialPageRoute(builder: (_) => const ClubsPage()));
        break;
      case 5:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const MerchandiserBookingsPage()),
        );
        break;
      case 6:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const MerchandiserEventsPage()),
        );
        break;
      case 7:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const MerchandiserSponsorshipsPage()),
        );
        break;
      case 8:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const MerchandiserUsersPage()),
        );
        break;
      case 9:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => RoleRouter.referralsFor(UserRole.merchandiser),
          ),
        );
        break;
      case 10:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => RoleRouter.customerSupportFor(UserRole.merchandiser),
          ),
        );
        break;
      case 11:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const MerchandiserSettingsPage()),
        );
        break;
    }
  }

  static void _navigateMemberScreen(BuildContext context, int index) {
    switch (index) {
      case 0:
        Navigator.of(
          context,
        ).pushReplacement(MaterialPageRoute(builder: (_) => const OnboardingScreen(initialCategoryIndex: 0)));
        break;
      case 1:
        // Dashboard
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => const OnboardingScreen(initialCategoryIndex: 1),
          ),
        );
        break;
      case 2:
        // Transactions
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => RoleRouter.transactionsFor(UserRole.member)),
        );
        break;
      case 3:
        // My Clubs
        Navigator.of(
          context,
        ).pushReplacement(MaterialPageRoute(builder: (_) => const MemberClubsPage()));
        break;
      case 4:
        // Bookings
        Navigator.of(
          context,
        ).pushReplacement(MaterialPageRoute(builder: (_) => const MemberBookingsPage()));
        break;
      case 5:
        // Events / Tournaments
        Navigator.of(
          context,
        ).pushReplacement(MaterialPageRoute(builder: (_) => const MemberEventsPage()));
        break;
      case 6:
        // Sponsorships
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const MemberSponsorshipsPage()),
        );
        break;
      case 7:
        // Referrals
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => RoleRouter.referralsFor(UserRole.member)),
        );
        break;
      case 8:
        // Users
        Navigator.of(
          context,
        ).pushReplacement(MaterialPageRoute(builder: (_) => const MemberUsersPage()));
        break;
      case 9:
        // Customer Support
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => RoleRouter.customerSupportFor(UserRole.member),
          ),
        );
        break;
      case 10:
        // Settings
        Navigator.of(
          context,
        ).pushReplacement(MaterialPageRoute(builder: (_) => const MemberSettingsPage()));
        break;
    }
  }

  static void _navigateFreelancerScreen(BuildContext context, int index) {
    switch (index) {
      case 0:
        Navigator.of(
          context,
        ).pushReplacement(MaterialPageRoute(builder: (_) => const OnboardingScreen(initialCategoryIndex: 0)));
        break;
      case 1:
        // Dashboard
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => const OnboardingScreen(initialCategoryIndex: 1),
          ),
        );
        break;
      case 2:
        // Transactions
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => RoleRouter.transactionsFor(UserRole.freelancer),
          ),
        );
        break;
      case 3:
        // Service
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const FreelancerServicePage()),
        );
        break;
      case 4:
        // Clubs
        Navigator.of(
          context,
        ).pushReplacement(MaterialPageRoute(builder: (_) => const FreelancerClubsPage()));
        break;
      case 5:
        // Bookings
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const FreelancerBookingsPage()),
        );
        break;
      case 6:
        // Events / Tournaments
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const FreelancerEventsPage()),
        );
        break;
      case 7:
        // Sponsorships
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const FreelancerSponsorshipsPage()),
        );
        break;
      case 8:
        // Membership Plan
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const FreelancerMembershipPlanPage()),
        );
        break;
      case 9:
        // Users
        Navigator.of(
          context,
        ).pushReplacement(MaterialPageRoute(builder: (_) => const FreelancerUsersPage()));
        break;
      case 10:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => RoleRouter.referralsFor(UserRole.freelancer)),
        );
        break;
      case 11:
        // Customer Support
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => RoleRouter.customerSupportFor(UserRole.freelancer),
          ),
        );
        break;
    }
  }

  /// Navigate to profile page
  static void navigateToProfile(
    BuildContext context,
    UserRole role, {
    bool closeDrawer = true,
    int? initialTabIndex,
  }) {
    if (closeDrawer) {
      Navigator.of(context).pop(); // Close drawer first
      Future.delayed(const Duration(milliseconds: 100), () {
        if (!context.mounted) return;
        _pushProfileScreen(context, role, initialTabIndex: initialTabIndex);
      });
    } else {
      _pushProfileScreen(context, role, initialTabIndex: initialTabIndex);
    }
  }

  static void _pushProfileScreen(
    BuildContext context,
    UserRole role, {
    int? initialTabIndex,
  }) {
    switch (role) {
      case UserRole.club:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) =>
                club_profile.ClubProfilePage(initialTabIndex: initialTabIndex),
          ),
        );
        break;
      case UserRole.coach:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) =>
                coach_profile.CoachProfilePage(initialTabIndex: initialTabIndex),
          ),
        );
        break;
      case UserRole.corporate:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) =>
                corporate_profile.CorporateProfilePage(initialTabIndex: initialTabIndex),
          ),
        );
        break;
      case UserRole.merchandiser:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => MerchandiserProfilePage(initialTabIndex: initialTabIndex),
          ),
        );
        break;
      case UserRole.member:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => MemberProfilePage(initialTabIndex: initialTabIndex),
          ),
        );
        break;
      case UserRole.freelancer:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => freelancer_profile.FreelancerProfilePage(
              initialTabIndex: initialTabIndex,
            ),
          ),
        );
        break;
    }
  }
}

// Placeholder widgets for other roles

class _CorporatePlaceholder extends StatelessWidget {
  final String title;
  final int currentIndex;

  const _CorporatePlaceholder({required this.title, required this.currentIndex});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFf093fb), Color(0xFFf5576c)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        foregroundColor: Colors.white,
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu, color: Colors.white),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
      ),
      drawer: Drawer(
        elevation: 0,
        child: SafeArea(
          child: RoleSidebar(
            role: UserRole.corporate,
            selectedIndex: currentIndex,
            edgeToEdge: true,
            onSelectIndex: (i) =>
                RoleNavigationManager.navigateToScreen(context, UserRole.corporate, i),
            onProfileTap: () =>
                RoleNavigationManager.navigateToProfile(context, UserRole.corporate),
            onSignOut: () => AuthUtils.handleLogoutFromContext(context),
          ),
        ),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.construction, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              '$title Screen',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Coming Soon',
              style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }
}
