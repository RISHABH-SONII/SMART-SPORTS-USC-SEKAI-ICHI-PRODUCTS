import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/auth/models/sign_in_response.dart';
import 'package:smart_sports/auth/providers/auth_provider.dart';

class FreeTrialMembershipsWidget extends ConsumerWidget {
  const FreeTrialMembershipsWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signInResponse = ref.watch(signInResponseProvider);
    if (signInResponse == null) {
      return const SizedBox.shrink();
    }

    final role = signInResponse.user.userRole?.trim().toLowerCase() ?? '';
    final roleServices = SignInResponse.freeTrialServicesByRole[role];
    final servicesText = roleServices != null && roleServices.isNotEmpty
        ? roleServices.join('\n')
        : 'None';

    return Container(
      margin: const EdgeInsets.all(16.0),
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF1E3C72).withOpacity(0.08),
            const Color(0xFF2A5298).withOpacity(0.08),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: const Color(0xFF1E3C72).withOpacity(0.15), width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.card_membership_rounded,
                color: Color(0xFF1E3C72),
                size: 24.0,
              ),
              const SizedBox(width: 12.0),
              Text(
                'Membership Privileges',
                style: GoogleFonts.poppins(
                  fontSize: 16.0,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1E3C72),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12.0),
          Text(
            'Allowed Free Trial Memberships for role "$role":',
            style: GoogleFonts.poppins(
              fontSize: 13.0,
              fontWeight: FontWeight.w500,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 6.0),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8.0),
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: Text(
              servicesText,
              style: GoogleFonts.poppins(
                fontSize: 14.0,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF2A5298),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
