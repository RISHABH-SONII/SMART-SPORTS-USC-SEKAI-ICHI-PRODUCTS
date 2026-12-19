import os
import glob

# Files to process
files = [
    "lib/role_specific/corporate/screens/customer_support/corporate_customer_support_page.dart",
    "lib/role_specific/corporate/screens/referrals/corporate_referrals_page.dart",
    "lib/role_specific/merchandiser/screens/referrals/merchandiser_referrals_page.dart",
    "lib/role_specific/merchandiser/screens/customer_support/merchandiser_customer_support_page.dart",
    "lib/role_specific/club/screens/customer_support/club_customer_support_page.dart",
    "lib/role_specific/club/screens/referrals/club_referrals_page.dart",
    "lib/role_specific/coach/screens/referrals/coach_referrals_page.dart",
    "lib/role_specific/coach/screens/customer_support/coach_customer_support_page.dart",
    "lib/shared/navigation/role_navigation_manager.dart"
]

for file_path in files:
    if not os.path.exists(file_path):
        continue
        
    with open(file_path, 'r') as f:
        content = f.read()
        
    # Remove imports
    lines = content.split('\n')
    new_lines = []
    
    i = 0
    while i < len(lines):
        line = lines[i]
        
        # Remove dashboard page imports
        if 'dashboard_page.dart' in line:
            # check if it spans two lines (like in role_navigation_manager with `as xyz;`)
            if i + 1 < len(lines) and 'as ' in lines[i+1] and 'dashboard;' in lines[i+1]:
                i += 1 # skip next line too
            pass
        elif 'AnalyticsDashboardPage' in line and 'MaterialPageRoute' in line:
            # Replace the route with a SizedBox so it compiles, or OnboardingScreen if it was already imported,
            # but SizedBox is easiest to not break compilation.
            line = line.replace('const CorporateAnalyticsDashboardPage()', 'const SizedBox()')
            line = line.replace('const CoachAnalyticsDashboardPage()', 'const SizedBox()')
            line = line.replace('const MerchandiserAnalyticsDashboardPage()', 'const SizedBox()')
            line = line.replace('const ClubAnalyticsDashboardPage()', 'const SizedBox()')
            new_lines.append(line)
        else:
            new_lines.append(line)
        i += 1
        
    with open(file_path, 'w') as f:
        f.write('\n'.join(new_lines))
        
print("Done patching.")
