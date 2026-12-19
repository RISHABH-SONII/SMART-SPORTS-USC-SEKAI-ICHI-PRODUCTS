import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/auth/providers/auth_provider.dart';
import 'package:smart_sports/auth/models/sign_in_response.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/shared/navigation/role_navigation_manager.dart';
import 'package:smart_sports/core/providers/subscription_provider.dart';

class CoachesSection extends ConsumerWidget {
  final List<Map<String, dynamic>> coaches;
  final bool isPremiumUser;

  final Future<bool> Function(Map<String, dynamic>) onCheckCoachBookings;
  final Future<String?> Function(BuildContext, Map<String, dynamic>)
  onShowCoachBlockingDialog;

  final Function(Map<String, dynamic>) onToggleBlock;

  const CoachesSection({
    super.key,
    required this.coaches,
    required this.isPremiumUser,
    required this.onCheckCoachBookings,
    required this.onShowCoachBlockingDialog,
    required this.onToggleBlock,
  });

  ({bool canShow, bool showUpgrade}) _getCoachRatingsGating(WidgetRef ref) {
    final hasAccess = ref.watch(coachRatingsAccessProvider);
    return (canShow: hasAccess, showUpgrade: !hasAccess);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final safeCoaches = List<Map<String, dynamic>>.from(coaches);
    final gating = _getCoachRatingsGating(ref);

    return Container(
      decoration: _boxDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ================= HEADER =================
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Color(0xFF1E40AF),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                Text(
                  'Coaches',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const Spacer(),
                if (gating.showUpgrade)
                  ElevatedButton(
                    onPressed: () {
                      final userRole =
                          ref.read(currentUserProvider)?.role?.toUserRole() ??
                          UserRole.club;
                      final int index = userRole == UserRole.corporate ? 3 : 4;
                      RoleNavigationManager.navigateToProfile(
                        context,
                        userRole,
                        initialTabIndex: index,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text(
                      'Upgrade To Unlock Coach Ratings',
                      style: TextStyle(fontSize: 10),
                    ),
                  ),
              ],
            ),
          ),

          // ================= COACH LIST =================
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: safeCoaches
                  .map(
                    (coach) => _buildCoachCard(context, coach, gating.canShow),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ================= COACH CARD =================

  Widget _buildCoachCard(
    BuildContext context,
    Map<String, dynamic> coach,
    bool canShowRatings,
  ) {
    final String name = coach['name']?.toString() ?? 'N/A';
    final String avatarLetter = name.isNotEmpty ? name[0].toUpperCase() : '?';

    final int rating = (coach['rating'] is int) ? coach['rating'] : 0;

    final bool isBlocked = (coach['isBlocked'] is bool)
        ? coach['isBlocked']
        : false;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: const Color(0xFF1E40AF),
                child: Text(
                  avatarLetter,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    // Premium Rating Section
                    if (canShowRatings)
                      Row(
                        children: List.generate(5, (index) {
                          if (rating >= index + 1) {
                            return const Icon(
                              Icons.star,
                              color: Colors.amber,
                              size: 16,
                            );
                          } else if (rating > index) {
                            return const Icon(
                              Icons.star_half,
                              color: Colors.amber,
                              size: 16,
                            );
                          } else {
                            return const Icon(
                              Icons.star_border,
                              color: Colors.amber,
                              size: 16,
                            );
                          }
                        }),
                      )
                    else
                      Text(
                        'Upgrade to Premium to view ratings',
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          color: Colors.orange,
                        ),
                      ),
                  ],
                ),
              ),

              ElevatedButton(
                onPressed: () async {
                  if (!isBlocked) {
                    final hasBookings = await onCheckCoachBookings(coach);

                    if (hasBookings) {
                      final result = await onShowCoachBlockingDialog(
                        context,
                        coach,
                      );

                      if (result == null) return;
                    }
                  }

                  onToggleBlock(coach);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: isBlocked ? Colors.green : Colors.red,
                ),
                child: Text(isBlocked ? 'Unblock' : 'Block'),
              ),
            ],
          ),

          const SizedBox(height: 16),

          _detailRow('Gender', coach['gender']),
          _detailRow('Specialisation', coach['specialization']),
          _detailRow('Experience', coach['experience']),
          _detailRow('Certification', coach['certification']),
          _detailRow('Language', coach['language']),
          _detailRow('Availability', coach['availability']),
          _detailRow('Distance', coach['distance']),
          _detailRow('Hourly Rate', coach['hourlyRate']),
        ],
      ),
    );
  }

  Widget _detailRow(String label, dynamic value) {
    final displayValue = value != null && value.toString().isNotEmpty
        ? value.toString()
        : 'N/A';

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              "$label:",
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            child: Text(displayValue, style: GoogleFonts.poppins(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  BoxDecoration _boxDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      boxShadow: [
        BoxShadow(
          color: Colors.grey.withOpacity(0.1),
          blurRadius: 4,
          offset: const Offset(0, 2),
        ),
      ],
    );
  }
}
