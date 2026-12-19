import 'package:flutter/material.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/role_specific/for_all/users/common_users_page.dart';

class MerchandiserUsersPage extends StatelessWidget {
  const MerchandiserUsersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const CommonUsersPage(role: UserRole.merchandiser);
  }
}
