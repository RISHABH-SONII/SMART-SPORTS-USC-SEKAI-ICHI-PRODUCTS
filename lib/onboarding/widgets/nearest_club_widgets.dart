import 'package:flutter/material.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/onboarding/models/landing_data_model.dart';

class NearestClubWidgets extends StatelessWidget {
  final List<Clubs>? clubs;
  final List<MapData>? mapData;
  final Set<String> likedItems;
  final Function(String) onLikeToggle;
  final bool isAuthenticated;
  final Function(Clubs)? onBookNowTap;

  const NearestClubWidgets({
    super.key,
    required this.clubs,
    required this.mapData,
    required this.likedItems,
    required this.onLikeToggle,
    required this.isAuthenticated,
    this.onBookNowTap,
  });

  @override
  Widget build(BuildContext context) {
    if (clubs == null || clubs!.isEmpty) {
      return const SizedBox.shrink();
    }

    return ListView.builder(
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: clubs!.length,
      itemBuilder: (context, index) {
        final club = clubs![index];
        double distanceMiles = 0.0;
        if (mapData != null) {
          for (final m in mapData!) {
            if (m.branchId == club.branchId) {
              distanceMiles = m.distanceMiles ?? 0.0;
              break;
            }
          }
        }

        final double distanceKm = distanceMiles * 1.60934;
        final int timeMin = (distanceKm * 6).round(); // Estimate 6 mins per km
        final String addressStr = [
          club.address?.addressLine1,
          club.address?.city,
        ].where((s) => s != null && s.toString().trim().isNotEmpty).join(' ');

        final String locationText = distanceMiles > 0
            ? "${distanceKm.toStringAsFixed(1)} Km $timeMin Min $addressStr"
            : addressStr;

        final String id = 'club_${club.branchId}';
        final isLiked = likedItems.contains(id);

        return Padding(
          padding: const EdgeInsets.only(bottom: 12.0),
          child: Container(
            decoration: BoxDecoration(
              gradient: AppTheme.onboardingCardGradient,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                children: [
                  // Left Side: Image with Heart Overlay
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child:
                            club.clubBranchImageUrl != null &&
                                club.clubBranchImageUrl!.isNotEmpty
                            ? Image.network(
                                club.clubBranchImageUrl!,
                                width: 110,
                                height: 105,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => Image.asset(
                                  'assets/images/club_dummy.jpg',
                                  width: 110,
                                  height: 105,
                                  fit: BoxFit.cover,
                                ),
                              )
                            : Image.asset(
                                'assets/images/club_dummy.jpg',
                                width: 110,
                                height: 105,
                                fit: BoxFit.cover,
                              ),
                      ),
                      if (isAuthenticated)
                        Positioned(
                          top: 6,
                          right: 6,
                          child: GestureDetector(
                            onTap: () => onLikeToggle(id),
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: Colors.transparent,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                isLiked
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                color: isLiked ? Colors.red : Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 10),
                  // Right Side: Details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          club.clubName ?? 'Club',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Colors.black,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          locationText,
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[600],
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Available Sports',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.black54,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          club.sportsNames?.join(', ') ?? 'Sports',
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.blue,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  club.perHour != null
                                      ? '\$${club.perHour!.toStringAsFixed(2)}/HOURS'
                                      : '\$20.00/HOURS',
                                  style: const TextStyle(
                                    fontFamily: 'Roboto', // Ensures the dollar sign has a prominent middle line
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.black,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              decoration: BoxDecoration(
                                color: AppTheme.onboardingActiveNavy,
                                borderRadius: BorderRadius.circular(24),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.1),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: onBookNowTap != null
                                      ? () => onBookNowTap!(club)
                                      : null,
                                  borderRadius: BorderRadius.circular(24),
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    child: Text(
                                      'Book Now',
                                      style: TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
