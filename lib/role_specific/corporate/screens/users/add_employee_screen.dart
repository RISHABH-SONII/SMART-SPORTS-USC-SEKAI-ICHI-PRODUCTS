import 'package:flutter/material.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/role_specific/for_all/users/widgets/shared_view_user_screen.dart';

class AddEmployeeScreen extends StatelessWidget {
  final String? defaultSelectedTab;
  const AddEmployeeScreen({super.key, this.defaultSelectedTab});

  @override
  Widget build(BuildContext context) {
    return SharedViewUserScreen(
      role: UserRole.corporate,
      defaultSelectedTab: defaultSelectedTab,
    );
  }
}
