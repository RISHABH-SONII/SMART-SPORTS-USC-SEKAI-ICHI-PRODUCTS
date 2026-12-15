import re

with open('lib/role_specific/for_all/users/widgets/tabs/shared_profile_tab.dart', 'r') as f:
    content = f.read()

# Replace class names
content = content.replace('SharedAddUserScreen', 'SharedProfileTab')
content = content.replace('_SharedAddUserScreenState', '_SharedProfileTabState')

# Replace constructor and properties
content = re.sub(
    r'class SharedProfileTab extends ConsumerStatefulWidget \{\n  final UserRole role;\n  final CommonUserModel\? editUser;\n\n  const SharedProfileTab\(\{super\.key, required this\.role, this\.editUser\}\);',
    '''import 'package:smart_sports/role_specific/for_all/users/models/common_user_profile_model.dart';

class SharedProfileTab extends ConsumerStatefulWidget {
  final UserRole role;
  final int? userId;

  const SharedProfileTab({super.key, required this.role, this.userId});''',
    content
)

# Replace initState logic
content = re.sub(
    r'  @override\n  void initState\(\) \{\n    super\.initState\(\);\n    _isEditMode = widget\.editUser != null;\n    _roleController\.text = _getDefaultRoleText\(widget\.role\);\n\n    if \(_isEditMode\) \{\n      _prefillData\(widget\.editUser!\);\n    \}\n  \}',
    '''  @override
  void initState() {
    super.initState();
    _isEditMode = widget.userId == null; // If no user ID, it's a new user so start in edit mode
    _roleController.text = _getDefaultRoleText(widget.role);
  }''',
    content
)

# Update _prefillData to take CommonUserProfileModel instead of CommonUserModel
content = content.replace('void _prefillData(CommonUserModel user)', 'void _prefillData(CommonUserProfileModel user)')
content = content.replace('user.username', '(user.firstname != null ? "${user.firstname} ${user.lastname ?? ""}" : null)')
content = content.replace('user.email', 'user.loginEmail')
content = content.replace('user.mobileNumber', 'user.mobilePhone')

# Write back
with open('lib/role_specific/for_all/users/widgets/tabs/shared_profile_tab.dart', 'w') as f:
    f.write(content)

