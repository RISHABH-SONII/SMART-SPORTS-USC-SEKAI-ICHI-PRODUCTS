import 'package:flutter/material.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';

class SidebarThemeData {
  final Gradient background;
  final Color tileBackground;
  final Color iconColor;
  final Color textColor;
  final Color dividerColor;

  const SidebarThemeData({
    required this.background,
    required this.tileBackground,
    required this.iconColor,
    required this.textColor,
    required this.dividerColor,
  });
}

class RoleSidebarThemes {
  static SidebarThemeData of(UserRole role) {
    switch (role) {
      case UserRole.club:
        return const SidebarThemeData(
          background: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF020617), // near black navy
              Color(0xFF0F172A), // slate navy
              Color(0xFF1E3A8A), // premium royal blue
              Color(0xFF0369A1), // deep cyan blue
            ],
            stops: [0.0, 0.38, 0.72, 1.0],
          ),
          tileBackground: Color(0x14FFFFFF),
          iconColor: Colors.white,
          textColor: Colors.white,
          dividerColor: Color(0x26FFFFFF),
        );
      case UserRole.coach:
        return const SidebarThemeData(
          background: LinearGradient(
            colors: [Color(0xFF232534), Color(0xFF2C3BC5)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          tileBackground: Color(0xFF1A1B2E),
          iconColor: Colors.white,
          textColor: Colors.white,
          dividerColor: Color(0x33FFFFFF),
        );
      case UserRole.corporate:
        return const SidebarThemeData(
          background: LinearGradient(
            colors: [Color(0xFF232534), Color(0xFF414384)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          tileBackground: Color(0xFF1E1F3A),
          iconColor: Colors.white,
          textColor: Colors.white,
          dividerColor: Color(0x33FFFFFF),
        );
      case UserRole.member:
        return const SidebarThemeData(
          background: LinearGradient(
            colors: [
              Color(0xFF232534), // Figma Navy
              Color(0xFF009A69), // Figma Green
            ],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          tileBackground: Color(0xFF1E293B),
          iconColor: Colors.white,
          textColor: Colors.white,
          dividerColor: Color(0x33FFFFFF),
        );
      case UserRole.freelancer:
        return const SidebarThemeData(
          background: LinearGradient(
            colors: [Color(0xFF232534), Color(0xFF1F6484)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          tileBackground: Color(0xFF1B2030),
          iconColor: Colors.white,
          textColor: Colors.white,
          dividerColor: Color(0x33FFFFFF),
        );
      case UserRole.merchandiser:
        return const SidebarThemeData(
          background: LinearGradient(
            colors: [Color(0xFF232534), Color(0xFF2C8052)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          tileBackground: Color(0xFF1E293B),
          iconColor: Colors.white,
          textColor: Colors.white,
          dividerColor: Color(0x33FFFFFF),
        );
    }
  }
}
