// ─── Club-admin wrapper (backward-compat with nav manager) ───────────────────
import 'package:flutter/material.dart';
import 'package:smart_sports/clubs/screens/clubs_list_screen.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';

class ClubsPage extends StatelessWidget {
  const ClubsPage({super.key});

  @override
  Widget build(BuildContext context) =>
      const ClubsListScreen(role: UserRole.club, navSelectedIndex: 3, canAddClub: true);
}
