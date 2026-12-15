import 'package:flutter/material.dart';
import 'package:smart_sports/clubs/screens/clubs_list_screen.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';

// export 'package:smart_sports/role_specific/club/screens/clubs/clubs_page.dart'
//     show SharedClubsPage, MobileClubCard, SectionTitle, EmptyClubState;

class MemberClubsPage extends StatelessWidget {
  const MemberClubsPage({super.key});

  @override
  Widget build(BuildContext context) => const ClubsListScreen(
    role: UserRole.member,
    navSelectedIndex: 2,
    canAddClub: false,
  );
}
