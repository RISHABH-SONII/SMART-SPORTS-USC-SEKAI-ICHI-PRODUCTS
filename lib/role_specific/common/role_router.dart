import 'package:flutter/material.dart';
import 'package:smart_sports/role_specific/for_all/transactions/common_transactions_page.dart';

// Profile imports
import '../../profile/screens/club_profile_page.dart' as club_profile;
import '../../profile/screens/coach_profile_page.dart' as coach_profile;
import '../../profile/screens/corporate_profile_page.dart' as corporate_profile;
import '../../profile/screens/freelancer_profile_page.dart';
import '../../profile/screens/member_profile_page.dart';
import '../../profile/screens/merchandiser_profile_page.dart';
import '../for_all/customer_support/common_customer_support_page.dart';
import '../for_all/referrals/common_referrals_page.dart';

enum UserRole { club, coach, corporate, member, freelancer, merchandiser }

extension UserRoleX on UserRole {
  String get label => name[0].toUpperCase() + name.substring(1);
}

extension UserRoleStringX on String {
  /// Convert role string from API to UserRole enum
  UserRole? toUserRole() {
    switch (toLowerCase()) {
      case 'club':
        return UserRole.club;
      case 'coach':
        return UserRole.coach;
      case 'corporate':
        return UserRole.corporate;
      case 'member':
        return UserRole.member;
      case 'freelancer':
        return UserRole.freelancer;
      case 'merchandiser':
      case 'merchandise':
      case 'merchandizer': // API typo used in merchandise_registration
        return UserRole.merchandiser;
      default:
        print('⚠️ RoleRouter: Unknown role string: $this');
        return null;
    }
  }
}

class RoleRouter {
  static Widget profileFor(UserRole role) {
    switch (role) {
      case UserRole.club:
        return const club_profile.ClubProfilePage();
      case UserRole.coach:
        return const coach_profile.CoachProfilePage();
      case UserRole.corporate:
        return const corporate_profile.CorporateProfilePage();
      case UserRole.member:
        return const MemberProfilePage();
      case UserRole.freelancer:
        return const FreelancerProfilePage();
      case UserRole.merchandiser:
        return const MerchandiserProfilePage();
    }
  }

  static Widget referralsFor(UserRole role) {
    return CommonReferralsPage(role: role);
  }

  static Widget customerSupportFor(UserRole role) {
    return CommonCustomerSupportPage(role: role);
  }

  static Widget transactionsFor(UserRole role) {
    return CommonTransactionsPage(role: role);
  }
}
