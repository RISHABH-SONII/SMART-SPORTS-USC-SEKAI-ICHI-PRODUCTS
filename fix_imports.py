import os
import glob

files_to_fix = [
    'lib/role_specific/club/screens/users/add_user_screen.dart',
    'lib/role_specific/coach/screens/users/add_user_screen.dart',
    'lib/role_specific/corporate/screens/users/add_employee_screen.dart',
    'lib/role_specific/freelancer/screens/users/add_user_screen.dart',
    'lib/role_specific/merchandiser/screens/users/add_user_screen.dart'
]

for file_path in files_to_fix:
    if os.path.exists(file_path):
        with open(file_path, 'r') as f:
            content = f.read()
        
        # Replace import
        content = content.replace("import 'package:smart_sports/role_specific/for_all/users/widgets/shared_add_user_screen.dart';",
                                  "import 'package:smart_sports/role_specific/for_all/users/widgets/shared_view_user_screen.dart';")
        
        # Replace class usage
        content = content.replace("SharedAddUserScreen(", "SharedViewUserScreen(")
        
        with open(file_path, 'w') as f:
            f.write(content)

