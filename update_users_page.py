import re

with open('lib/role_specific/for_all/users/common_users_page.dart', 'r') as f:
    content = f.read()

# Replace SharedAddUserScreen in imports if necessary
content = content.replace("import 'package:smart_sports/role_specific/for_all/users/widgets/shared_add_user_screen.dart';", "")

# Fix the Add routing
content = content.replace(
    'screen = SharedAddUserScreen(role: widget.role);',
    'screen = SharedViewUserScreen(role: widget.role);'
)

# Fix the Edit routing
old_edit = '''                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => SharedAddUserScreen(
                                          role: widget.role,
                                          editUser: user,
                                        ),
                                      ),
                                    );'''
new_edit = '''                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => SharedViewUserScreen(
                                          role: widget.role,
                                          user: user,
                                        ),
                                      ),
                                    );'''
content = content.replace(old_edit, new_edit)

with open('lib/role_specific/for_all/users/common_users_page.dart', 'w') as f:
    f.write(content)

