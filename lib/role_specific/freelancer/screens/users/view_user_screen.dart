import 'package:flutter/material.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/role_specific/for_all/users/models/common_user_model.dart';
import 'package:smart_sports/role_specific/for_all/users/widgets/shared_view_user_screen.dart';

class FreelancerViewUserScreen extends StatelessWidget {
  final Map<String, dynamic>? userData;
  final CommonUserModel? user;

  const FreelancerViewUserScreen({super.key, this.userData, this.user});

  @override
  Widget build(BuildContext context) {
    final actualUser = user ?? CommonUserModel.fromJson(userData ?? {});
    return SharedViewUserScreen(role: UserRole.freelancer, user: actualUser);
  }
}
