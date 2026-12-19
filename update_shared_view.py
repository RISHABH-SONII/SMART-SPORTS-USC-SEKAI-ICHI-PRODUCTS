import re

with open('lib/role_specific/for_all/users/widgets/shared_view_user_screen.dart', 'r') as f:
    content = f.read()

# Add import
content = content.replace("import 'package:smart_sports/bookings/widgets/booking_step_bar.dart';",
                          "import 'package:smart_sports/bookings/widgets/booking_step_bar.dart';\nimport 'package:smart_sports/role_specific/for_all/users/utils/tab_factory.dart';")

# Replace build method up to _buildComingSoonTab
new_build = '''  @override
  Widget build(BuildContext context) {
    final theme = RoleSidebarThemes.of(role);
    final accentColor = theme.background.colors.last;
    
    final tabsConfig = TabFactory.getTabs(role, user.id, context);

    return DefaultTabController(
      length: tabsConfig.length,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          elevation: 0,
          flexibleSpace: Container(
            decoration: BoxDecoration(gradient: theme.background),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text(
            'View User',
            style: GoogleFonts.montserrat(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
          bottom: TabBar(
            isScrollable: true,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            indicatorWeight: 3,
            labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600),
            unselectedLabelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w500),
            tabs: tabsConfig.map((config) => Tab(text: config.title)).toList(),
          ),
        ),
        body: TabBarView(
          children: tabsConfig.map((config) => config.content).toList(),
        ),
      ),
    );
  }'''

# Replace build
match = re.search(r'  @override\n  Widget build\(BuildContext context\) \{.*?\n  \}\n\n  Widget _buildComingSoonTab', content, re.DOTALL)
if match:
    content = content.replace(match.group(0), new_build + '\n\n  Widget _buildComingSoonTab')

# Remove _buildProfileTab, _buildSectionTitle, _buildDisabledTextField entirely
# Find from "Widget _buildProfileTab" to the end of the file.
profile_tab_match = re.search(r'  Widget _buildProfileTab\(BuildContext context, Color accentColor, SidebarThemeData theme\) \{.*', content, re.DOTALL)
if profile_tab_match:
    content = content.replace(profile_tab_match.group(0), '}')

with open('lib/role_specific/for_all/users/widgets/shared_view_user_screen.dart', 'w') as f:
    f.write(content)
