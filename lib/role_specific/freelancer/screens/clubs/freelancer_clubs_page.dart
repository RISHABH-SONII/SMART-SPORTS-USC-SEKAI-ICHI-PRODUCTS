import 'package:flutter/material.dart';
import 'package:smart_sports/clubs/screens/clubs_list_screen.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';

// export 'package:smart_sports/role_specific/club/screens/clubs/clubs_page.dart'
//     show ClubsListScreen, MobileClubCard, SectionTitle, EmptyClubState;

class FreelancerClubsPage extends StatelessWidget {
  const FreelancerClubsPage({super.key});

  @override
  Widget build(BuildContext context) => const ClubsListScreen(
    role: UserRole.freelancer,
    navSelectedIndex: 3,
    canAddClub: false,
  );
}
