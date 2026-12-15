import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/core/utils/app_version.dart';
import 'package:smart_sports/shared/widgets/role_sidebar.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/shared/navigation/role_navigation_manager.dart';
import 'package:smart_sports/core/utils/auth_utils.dart';
import 'package:smart_sports/shared/screens/about_us_screen.dart';
import 'package:smart_sports/shared/screens/legal_content_screen.dart';
import 'package:smart_sports/shared/screens/terms_of_service_screen.dart';

class MemberSettingsPage extends ConsumerStatefulWidget {
  const MemberSettingsPage({super.key});

  @override
  ConsumerState<MemberSettingsPage> createState() => _MemberSettingsPageState();
}

class _MemberSettingsPageState extends ConsumerState<MemberSettingsPage> {
  bool _notificationsEnabled = true;
  bool _emailNotifications = true;
  bool _pushNotifications = true;
  bool _smsNotifications = false;
  String _selectedLanguage = 'English';
  String _selectedTheme = 'Light';
  String? _appVersion;

  @override
  void initState() {
    super.initState();
    AppVersion.displayString.then((v) {
      if (mounted) setState(() => _appVersion = v);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F6FA),
      drawer: Drawer(
        elevation: 0,
        child: SafeArea(
          child: RoleSidebar(
            role: UserRole.member,
            selectedIndex: 9,
            edgeToEdge: true,
            onSelectIndex: (i) => RoleNavigationManager.navigateToScreen(
              context,
              UserRole.member,
              i,
            ),
            onProfileTap: () => RoleNavigationManager.navigateToProfile(
              context,
              UserRole.member,
            ),
            onSignOut: () {
              AuthUtils.handleLogoutFromContext(context);
            },
          ),
        ),
      ),
      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1F2937),
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        leading: Builder(
          builder: (BuildContext context) {
            return IconButton(
              icon: const Icon(Icons.menu, color: Color(0xFF1F2937)),
              onPressed: () {
                Scaffold.of(context).openDrawer();
              },
            );
          },
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Notifications Section
          _buildSection('Notifications', [
            _buildSwitchTile(
              'Enable Notifications',
              _notificationsEnabled,
              (value) => setState(() => _notificationsEnabled = value),
            ),
            if (_notificationsEnabled) ...[
              _buildSwitchTile(
                'Email Notifications',
                _emailNotifications,
                (value) => setState(() => _emailNotifications = value),
              ),
              _buildSwitchTile(
                'Push Notifications',
                _pushNotifications,
                (value) => setState(() => _pushNotifications = value),
              ),
              _buildSwitchTile(
                'SMS Notifications',
                _smsNotifications,
                (value) => setState(() => _smsNotifications = value),
              ),
            ],
          ]),

          const SizedBox(height: 24),

          // Preferences Section
          _buildSection('Preferences', [
            _buildDropdownTile(
              'Language',
              _selectedLanguage,
              ['English', 'Spanish', 'French', 'German'],
              (value) => setState(() => _selectedLanguage = value!),
            ),
            _buildDropdownTile(
              'Theme',
              _selectedTheme,
              ['Light', 'Dark', 'System'],
              (value) => setState(() => _selectedTheme = value!),
            ),
          ]),

          const SizedBox(height: 24),

          // Account Section
          _buildSection('Account', [
            _buildListTile(
              'Privacy Policy',
              Icons.privacy_tip_outlined,
              () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const LegalContentScreen(
                      type: LegalContentType.privacyPolicy,
                    ),
                  ),
                );
              },
            ),
            _buildListTile(
              'Terms of Service',
              Icons.description_outlined,
              () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const TermsOfServiceScreen(),
                  ),
                );
              },
            ),
            _buildListTile(
              'About',
              Icons.info_outlined,
              () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => AboutUsScreen(
                      appVersion: _appVersion,
                    ),
                  ),
                );
              },
              subtitle: _appVersion != null ? 'Version $_appVersion' : null,
            ),
          ]),

          const SizedBox(height: 24),

          // Danger Zone
          _buildSection('Danger Zone', [
            _buildListTile('Delete Account', Icons.delete_outline, () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Delete Account'),
                  content: const Text(
                    'Are you sure you want to delete your account? This action cannot be undone.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Account deletion requested'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );
            }, isDanger: true),
          ]),
        ],
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F2937),
              ),
            ),
          ),
          const Divider(height: 1),
          ...children,
        ],
      ),
    );
  }

  Widget _buildSwitchTile(
    String title,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return ListTile(
      title: Text(title),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeThumbColor: const Color(0xFF009A69),
      ),
    );
  }

  Widget _buildDropdownTile(
    String title,
    String value,
    List<String> options,
    ValueChanged<String?> onChanged,
  ) {
    return ListTile(
      title: Text(title),
      trailing: DropdownButton<String>(
        value: value,
        items: options.map((option) {
          return DropdownMenuItem(value: option, child: Text(option));
        }).toList(),
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildListTile(
    String title,
    IconData icon,
    VoidCallback onTap, {
    bool isDanger = false,
    String? subtitle,
  }) {
    return ListTile(
      leading: Icon(
        icon,
        color: isDanger ? Colors.red : const Color(0xFF6B7280),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: isDanger ? Colors.red : const Color(0xFF1F2937),
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle,
              style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
            )
          : null,
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
