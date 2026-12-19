import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppTheme {
  static const Color primary = Colors.black;
  static const Color pillGradientStart = Colors.black;
  static const Color pillGradientEnd = Color(0xFFBFD2E6);
  static const Color success = Color(0xFF27AE60);
  static const Color error = Color(0xFFE74C3C);
  static const Color white = Colors.white;
  static const Color black = Colors.black;

  // --- ACTION & STATUS PILL COLORS ---
  static const Color actionBlue = Color(0xFF007BFF);
  static const Color actionBlueDark = Color(0xFF0F62FE);
  static const Color connectGreen = Color(0xFF28A745);
  static const Color availableStatus = Color(0xFF69BE78);
  static const Color bookedStatus = Color(0xFFBE774A);

  // --- BRAND & THEME NAVY COLORS ---
  static const Color primaryNavy = Color(0xFF1B263B);
  static const Color slotSectionTitle = Color(0xFF666666);

  // --- NEW ONBOARDING THEME COLORS ---
  static const Color onboardingBackground = Color(0xFFE8F2FA);
  static const Color onboardingActiveNavy = primaryNavy;
  static const Color onboardingInactiveBlue = Color(0xFFD1E3F1);
  static const Color onboardingTextPrimary = primaryNavy;
  static const Color onboardingTextSecondary = Color(0xFF5E6D82);
  static const LinearGradient onboardingCardGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFD8E6F2), Color(0xFF97BAD6)],
  );

  static const LinearGradient onboardingCardGradientSoft = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFE5EDF4), Color(0xFFABC4D8)],
  );

  static const LinearGradient collapseArrowGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFFFFF), Color(0xFFBED4E3), Color(0xFF97BAD6)],
  );

  static const LinearGradient selectionGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFFFFF), Color(0xFFBED4E3), Color(0xFF97BAD6)],
  );

  static const LinearGradient inactiveTabGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFFFFF), Color(0xFFBED4E3), Color(0xFF97BAD6)],
  );

  static const LinearGradient activeTabGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFF22284F), Color(0xFF2C3F52)],
  );

  static const BoxShadow activeTabShadow = BoxShadow(
    color: Color(0x40000000),
    blurRadius: 4,
    offset: Offset(0, 4),
    spreadRadius: 0,
  );

  static const LinearGradient userCardGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFDFEAF1), Color(0xFFBED4E3), Color(0xFF97BAD6)],
  );

  static final BoxShadow userCardShadow = BoxShadow(
    color: Colors.transparent,
    blurRadius: 0,
    offset: Offset.zero,
  );

  static const Color addUserFieldText = Color(0xFF1F2937);
  static Color avatarBackground = Colors.grey.shade200;
  static Color playerCardDivider = Colors.grey.shade500;
  static const Color addUserFieldHint = Color(0xFFBDBDBD); // grey.shade400
  static const Color viewUserFieldHint = Color(0xFF616161); // grey.shade700
  static final BoxShadow addUserFieldShadow = BoxShadow(
    color: Colors.black.withValues(alpha: 0.05),
    blurRadius: 4,
    offset: const Offset(0, 2),
  );

  static const Color changePasswordBtn = Color(0xFF28324E);
  static final BoxShadow changePasswordBtnShadow = BoxShadow(
    color: Colors.black.withValues(alpha: 0.15),
    blurRadius: 6,
    offset: const Offset(0, 3),
  );

  static const Color reviewsTextDark = Color(0xFF192537);
  static const Color reviewsBorderDark = Color(0xFF1E2E43);
  static const Color reviewsActivePillBg = Color(0xFFCBE0F8);
  static const Color reviewsAuthorBlue = Color(0xFF007DFE);
  static const Color reviewsCardDivider = Color(0xFFBDC3C7);
  static const Color reviewsRatingText = Color(0xFF1E283B);

  // --- COURT MANAGEMENT SCREEN COLORS ---
  static const Color courtLightBlueBg = Color(0xFFEAF1F8);
  static const Color courtDarkGreyText = Color(0xFF374151);
  static const Color courtCharcoal = Color(0xFF121619);
  static const Color courtActiveTrack = Color(0xFF32A6F9);
  static const Color courtInactiveTrack = Color(0xFFE0F2FE);
  static const Color courtSlateLight = Color(0xFF94A3B8);
  static const Color courtSlateMedium = Color(0xFF64748B);
  static const Color courtSelectionDark = Color(0xFF1E293B);
  static const Color courtSelectionLight = Color(0xFF475569);
  static const Color courtLinkBlue = Color(0xFF3B82F6);
  static const Color courtBorderLight = Color(0xFFE2E8F0);
  static const Color courtHeadingNavy = Color(0xFF34495E);
  static const Color courtAccentBorder = Color(0xFFBFDBFE);
  static const Color courtAccentText = Color(0xFF1E40AF);
  static const Color courtGradientStart = Color(0xFFDDEBF5);
  static const Color courtGradientEnd = Color(0xFFC8DAE8);

  static const LinearGradient dashboardWidgetGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0x8083A4D4), Color(0x80B6FBFF)], // 50% opacity
  );

  // --- ROLE SELECTION COLORS ---
  static const Color roleSelectionTitle = Color(0xFFFF0004);
  static const Color roleChipActiveStart = Color(0xFF22284F);
  static const Color roleChipActiveEnd = Color(0xFF2C3F52);
  static const Color roleChipInactiveStart = Color(0xFFFFFFFF);
  static const Color roleChipInactiveMiddle = Color(0xFFBED4E3);
  static const Color roleChipInactiveEnd = Color(0xFF97BAD6);
  static const Color roleChipInactiveText = Color(0xFF475569);
  static const Color roleDivider = Color(0xFFE2E8F0);

  // --- CLUB BRANCHES & SECTION HEADER THEME COLORS ---
  static const Color sectionDividerLine = Color(0xFF03045E);
  static const Color sectionHeaderPillText = Color(0xFF0D1B2A);
  static const Color profileCardHintText = Color(0xFF64748B);
  static const Color profileCardText = Color(0xFF1E293B);
  static const Color profilePillDividerLine = Color(0xB22C3E50);
  static const LinearGradient sectionHeaderPillGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFF83A4D4), Color(0xFFB6FBFF)],
  );
  static const LinearGradient sectionHeaderPillInnerShadowGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x47000000), Color(0x0D000000), Color(0x00000000), Color(0x26FFFFFF)],
    stops: [0.0, 0.25, 0.6, 1.0],
  );
  static const BoxShadow sectionHeaderPillShadow = BoxShadow(
    color: Color(0x40000000),
    blurRadius: 4,
    offset: Offset(0, 4),
    spreadRadius: 0,
  );
  static const Color profileCardBackground = Color(0x1AFFFFFF);
  static const BoxShadow profileAvatarBadgeShadow = BoxShadow(
    color: Color(0x33000000),
    blurRadius: 4,
  );
  static const LinearGradient sectionDividerLineGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFF22284F), Color(0xFF2C3F52)],
  );
  static const LinearGradient branchOperationalHeaderGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFF22284F), Color(0xFF2C3F52)],
  );
  static const LinearGradient branchCardBackgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFD6EFF9), Color(0xFFB8D6E9)],
  );

  // --- REFERRAL & ROLE MODULE THEME COLORS ---
  static const Color appBarBackground = Color(0xFFEDF3F7);
  static const Color pageBackground = Color(0xFF83A4D4);
  static const LinearGradient profileBackgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFEDF3F7), Color(0xFFD1E3F1)],
  );
  static const Color cardLabelText = Color(0xFF2B364B);
  static const Color cardLinkText = Color(0xFF2D68EC);
  static const Color emptyStateTitle = Color(0xFF374151);
  static const Color emptyStateSubText = Color(0xFF9CA3AF);

  // --- COMMON GRADIENTS ---
  static const LinearGradient darkNavyGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFF22284F), Color(0xFF2C3F52)],
  );

  // Role Specific Colors
  static const Color roleCorporate = Color(0xFF414384);
  static const Color roleClub = Color(0xFF414345);
  static const Color roleMerchandiser = Color(0xFF2C8052);
  static const Color roleCoach = Color(0xFF2C3BC5);
  static const Color roleFreelancer = Color(0xFF1F6484);
  static const Color roleMember = Color(0xFF009A69);
  // -----------------------------------

  static ThemeData theme = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: primary),
    scaffoldBackgroundColor: const Color(0xFFF7F8FA),
    appBarTheme: const AppBarTheme(
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFDFE3E8)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFDFE3E8)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: primary, width: 1.5),
      ),
      hintStyle: const TextStyle(color: Color(0xFF98A2B3)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
    ),
  );
}
