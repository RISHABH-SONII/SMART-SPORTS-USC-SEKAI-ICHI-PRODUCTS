import 'package:flutter/material.dart';
import 'package:smart_sports/shared/widgets/role_sidebar.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/core/utils/auth_utils.dart';
import 'package:smart_sports/shared/navigation/role_navigation_manager.dart';

class FreelancerMembershipPlanPage extends StatefulWidget {
  const FreelancerMembershipPlanPage({super.key});

  @override
  State<FreelancerMembershipPlanPage> createState() =>
      _FreelancerMembershipPlanPageState();
}

class _FreelancerMembershipPlanPageState
    extends State<FreelancerMembershipPlanPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Membership Plan'),
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
      ),
      drawer: Drawer(
        elevation: 0,
        child: SafeArea(
          child: RoleSidebar(
            role: UserRole.freelancer,
            selectedIndex: 7,
            edgeToEdge: true,
            onSelectIndex: (i) => RoleNavigationManager.navigateToScreen(
              context,
              UserRole.freelancer,
              i,
            ),
            onProfileTap: () => RoleNavigationManager.navigateToProfile(
              context,
              UserRole.freelancer,
            ),
            onSignOut: () => AuthUtils.handleLogoutFromContext(context),
          ),
        ),
      ),
      body: const Center(
        child: Text('Freelancer Membership Plan Page'),
      ),
    );
  }
}

