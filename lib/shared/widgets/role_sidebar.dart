import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/auth/providers/auth_provider.dart';
import 'package:smart_sports/core/utils/app_version.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/shared/widgets/role_sidebar_theme.dart';

class RoleSidebar extends ConsumerStatefulWidget {
  final UserRole role;
  final ValueChanged<int>? onSelectIndex;
  final int selectedIndex;
  final bool edgeToEdge;
  final VoidCallback? onClose;
  final VoidCallback? onProfileTap;
  final VoidCallback? onSignOut;

  const RoleSidebar({
    super.key,
    required this.role,
    this.onSelectIndex,
    this.selectedIndex = 0,
    this.edgeToEdge = false,
    this.onClose,
    this.onProfileTap,
    this.onSignOut,
  });

  @override
  ConsumerState<RoleSidebar> createState() => _RoleSidebarState();
}

class _RoleSidebarState extends ConsumerState<RoleSidebar> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = RoleSidebarThemes.of(widget.role);
    final user = ref.watch(authStateProvider).user;

    // Derive display values from the user profile
    final userName = (user?.firstname != null && user!.firstname!.isNotEmpty)
        ? '${user.firstname ?? ''} ${user.lastname ?? ''}'.trim()
        : (user?.name ?? 'User');
    final designation = user?.designation ?? '';
    final roleLabel = widget.role.name[0].toUpperCase() + widget.role.name.substring(1);
    final avatarUrl = user?.avatar;

    final allItems = _buildAllMenuItems(t);
    final visibleItems = _searchQuery.isEmpty
        ? allItems
        : allItems
              .where(
                (item) => item.label.toLowerCase().contains(_searchQuery.toLowerCase()),
              )
              .toList();

    return SizedBox(
      width: widget.edgeToEdge ? double.infinity : 300,
      height: double.infinity,
      child: Container(
        decoration: BoxDecoration(
          gradient: t.background,
          borderRadius: widget.edgeToEdge ? BorderRadius.zero : BorderRadius.circular(24),
        ),
        padding: widget.edgeToEdge
            ? const EdgeInsets.symmetric(horizontal: 16, vertical: 16)
            : const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: widget.edgeToEdge
              ? CrossAxisAlignment.stretch
              : CrossAxisAlignment.start,
          children: [
            // Header Profile — now shows real user data
            _ProfileHeader(
              textColor: t.textColor,
              onClose: widget.onClose,
              onProfileTap: widget.onProfileTap,
              userName: userName,
              designation: designation,
              roleLabel: roleLabel,
              avatarUrl: avatarUrl,
            ),
            const SizedBox(height: 12),

            // Search field (Bug 5)
            _buildSearchField(t),
            const SizedBox(height: 12),

            // Menu
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: t.tileBackground,
                  borderRadius: BorderRadius.circular(16),
                ),
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: ListView(
                  children: visibleItems.map((item) => _tile(item: item, t: t)).toList(),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Sign out
            InkWell(
              onTap: widget.onSignOut,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Row(
                  children: [
                    Icon(Icons.logout, color: t.iconColor),
                    const SizedBox(width: 12),
                    Text(
                      'Sign Out',
                      style: TextStyle(color: t.textColor, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // App version at end of sidebar
            _SidebarVersionLabel(textColor: t.textColor),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchField(SidebarThemeData t) {
    return TextField(
      controller: _searchController,
      style: TextStyle(color: t.textColor, fontSize: 14),
      decoration: InputDecoration(
        hintText: 'Search',
        hintStyle: TextStyle(color: t.textColor.withValues(alpha: 0.5), fontSize: 14),
        suffixIcon: _searchQuery.isNotEmpty
            ? IconButton(
                icon: Icon(Icons.clear, color: t.iconColor, size: 18),
                onPressed: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
              )
            : Icon(Icons.search, color: t.iconColor, size: 20),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.4)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.7)),
        ),
        filled: true,
        fillColor: Colors.transparent,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
      onChanged: (value) => setState(() => _searchQuery = value),
    );
  }

  List<_MenuItem> _buildAllMenuItems(SidebarThemeData t) {
    switch (widget.role) {
      case UserRole.corporate:
        return [
          _MenuItem(0, Icons.home_outlined, 'Home'),
          _MenuItem(1, Icons.dashboard_outlined, 'Dashboard'),
          _MenuItem(2, Icons.swap_horiz, 'Transactions'),
          _MenuItem(3, Icons.apartment_outlined, 'Clubs'),
          _MenuItem(4, Icons.calendar_month_outlined, 'Bookings'),
          _MenuItem(5, Icons.emoji_events_outlined, 'Events / Tournaments'),
          _MenuItem(6, Icons.handshake_outlined, 'Sponsorships'),
          _MenuItem(7, Icons.local_offer_outlined, 'Membership Plan'),
          _MenuItem(8, Icons.group_outlined, 'Users'),
          _MenuItem(9, Icons.share_outlined, 'Referrals'),
          _MenuItem(10, Icons.support_agent_outlined, 'Customer Support'),
          _MenuItem(99, Icons.description_outlined, 'Terms of Service'),
          // _MenuItem(11, Icons.settings_outlined, 'Settings'),
        ];
      case UserRole.merchandiser:
        return [
          _MenuItem(0, Icons.home_outlined, 'Home'),
          _MenuItem(1, Icons.dashboard_outlined, 'Dashboard'),
          _MenuItem(2, Icons.swap_horiz, 'Transactions'),
          _MenuItem(3, Icons.inventory_outlined, 'Inventory'),
          _MenuItem(4, Icons.apartment_outlined, 'Clubs'),
          _MenuItem(5, Icons.calendar_month_outlined, 'Bookings'),
          _MenuItem(6, Icons.emoji_events_outlined, 'Events / Tournaments'),
          _MenuItem(7, Icons.handshake_outlined, 'Sponsorships'),
          _MenuItem(8, Icons.group_outlined, 'Users'),
          _MenuItem(9, Icons.share_outlined, 'Referrals'),
          _MenuItem(10, Icons.support_agent_outlined, 'Customer Support'),
          _MenuItem(99, Icons.description_outlined, 'Terms of Service'),
          // _MenuItem(11, Icons.settings_outlined, 'Settings'),
        ];
      case UserRole.coach:
        return [
          _MenuItem(0, Icons.home_outlined, 'Home'),
          _MenuItem(1, Icons.dashboard_outlined, 'Dashboard'),
          _MenuItem(2, Icons.swap_horiz, 'Transactions'),
          _MenuItem(3, Icons.apartment_outlined, 'Clubs'),
          _MenuItem(4, Icons.calendar_month_outlined, 'Bookings'),
          _MenuItem(5, Icons.emoji_events_outlined, 'Events / Tournaments'),
          _MenuItem(6, Icons.handshake_outlined, 'Sponsorships'),
          _MenuItem(7, Icons.group_outlined, 'Users'),
          _MenuItem(8, Icons.share_outlined, 'Referrals'),
          _MenuItem(9, Icons.support_agent_outlined, 'Customer Support'),
          _MenuItem(99, Icons.description_outlined, 'Terms of Service'),
          // _MenuItem(10, Icons.settings_outlined, 'Settings'),
        ];
      case UserRole.freelancer:
        return [
          _MenuItem(0, Icons.home_outlined, 'Home'),
          _MenuItem(1, Icons.dashboard_outlined, 'Dashboard'),
          _MenuItem(2, Icons.swap_horiz, 'Transactions'),
          _MenuItem(3, Icons.build_outlined, 'Service'),
          _MenuItem(4, Icons.apartment_outlined, 'Clubs'),
          _MenuItem(5, Icons.calendar_month_outlined, 'Bookings'),
          _MenuItem(6, Icons.emoji_events_outlined, 'Events / Tournaments'),
          _MenuItem(7, Icons.handshake_outlined, 'Sponsorships'),
          _MenuItem(8, Icons.local_offer_outlined, 'Membership Plan'),
          _MenuItem(9, Icons.group_outlined, 'Users'),
          _MenuItem(10, Icons.share_outlined, 'Referrals'),
          _MenuItem(11, Icons.support_agent_outlined, 'Customer Support'),
          _MenuItem(99, Icons.description_outlined, 'Terms of Service'),
          // _MenuItem(12, Icons.settings_outlined, 'Settings'),
        ];
      case UserRole.member:
        return [
          _MenuItem(0, Icons.home_outlined, 'Home'),
          _MenuItem(1, Icons.dashboard_outlined, 'Dashboard'),
          _MenuItem(2, Icons.swap_horiz, 'Transactions'),
          _MenuItem(3, Icons.apartment_outlined, 'My Clubs'),
          _MenuItem(4, Icons.calendar_month_outlined, 'Bookings'),
          _MenuItem(5, Icons.emoji_events_outlined, 'Events / Tournaments'),
          _MenuItem(6, Icons.handshake_outlined, 'Sponsorships'),
          _MenuItem(7, Icons.share_outlined, 'Referrals'),
          _MenuItem(8, Icons.group_outlined, 'Users'),
          _MenuItem(9, Icons.support_agent_outlined, 'Customer Support'),
          _MenuItem(10, Icons.settings_outlined, 'Settings'),
          _MenuItem(99, Icons.description_outlined, 'Terms of Service'),
        ];
      case UserRole.club:
        return [
          _MenuItem(0, Icons.home_outlined, 'Home'),
          _MenuItem(1, Icons.dashboard_outlined, 'Dashboard'),
          _MenuItem(2, Icons.swap_horiz, 'Transactions'),
          _MenuItem(3, Icons.sports_tennis_outlined, 'My Courts'),
          _MenuItem(4, Icons.apartment_outlined, 'Clubs'),
          _MenuItem(5, Icons.calendar_month_outlined, 'Bookings'),
          _MenuItem(6, Icons.emoji_events_outlined, 'Events / Tournaments'),
          _MenuItem(7, Icons.handshake_outlined, 'Sponsorships'),
          _MenuItem(8, Icons.group_outlined, 'Users'),
          _MenuItem(9, Icons.share_outlined, 'Referrals'),
          _MenuItem(10, Icons.support_agent_outlined, 'Customer Support'),
          _MenuItem(11, Icons.settings_outlined, 'Settings'),
          _MenuItem(99, Icons.description_outlined, 'Terms of Service'),
        ];
    }
  }

  Widget _tile({required _MenuItem item, required SidebarThemeData t}) {
    final int effectiveSelectedIndex = widget.selectedIndex == -1
        ? 0
        : widget.selectedIndex == -2
        ? -1
        : widget.selectedIndex + 1;
    final bool isSelected = item.index == effectiveSelectedIndex;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          if (widget.onSelectIndex != null) widget.onSelectIndex!(item.index);
          if (widget.onClose != null) widget.onClose!();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white.withValues(alpha: 0.18) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(item.icon, color: t.iconColor),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  item.label.toUpperCase(),
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: t.textColor,
                    fontSize: 13.5,
                    letterSpacing: 0.2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Simple data class for a menu item
class _MenuItem {
  final int index;
  final IconData icon;
  final String label;
  const _MenuItem(this.index, this.icon, this.label);
}

class _ProfileHeader extends StatelessWidget {
  final Color textColor;
  final VoidCallback? onClose;
  final VoidCallback? onProfileTap;
  final String userName;
  final String designation;
  final String roleLabel;
  final String? avatarUrl;

  const _ProfileHeader({
    required this.textColor,
    required this.userName,
    required this.designation,
    required this.roleLabel,
    this.avatarUrl,
    this.onClose,
    this.onProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        splashColor: Colors.white24,
        highlightColor: Colors.white12,
        onTap: () {
          if (onProfileTap != null) onProfileTap!();
          if (onClose != null) onClose!();
        },
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: Colors.white.withValues(alpha: 0.15),
                backgroundImage: (avatarUrl != null && avatarUrl!.isNotEmpty)
                    ? NetworkImage(avatarUrl!)
                    : null,
                child: (avatarUrl == null || avatarUrl!.isEmpty)
                    ? Icon(Icons.person, color: textColor)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      userName,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    if (designation.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        designation,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: textColor.withValues(alpha: 0.8),
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const SizedBox(height: 2),
                    Text(
                      roleLabel,
                      style: TextStyle(
                        color: textColor.withValues(alpha: 0.8),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                padding: const EdgeInsets.all(8),
                child: Icon(Icons.chevron_right, color: textColor),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small version label at bottom of sidebar (e.g. "v1.0.0+17")
class _SidebarVersionLabel extends StatelessWidget {
  final Color textColor;

  const _SidebarVersionLabel({required this.textColor});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: AppVersion.displayString,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Center(
            child: Text(
              'v${snapshot.data}',
              style: TextStyle(
                fontSize: 11,
                color: textColor.withValues(alpha: 0.6),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        );
      },
    );
  }
}
