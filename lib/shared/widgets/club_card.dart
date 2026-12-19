import 'package:flutter/material.dart';
import 'package:smart_sports/clubs/screens/coaches_screen.dart';
import 'package:smart_sports/clubs/screens/players_screen.dart';
import 'package:smart_sports/clubs/screens/reviews_screen.dart';
import 'package:smart_sports/common/models/club_item.dart';
import 'package:smart_sports/core/images/images.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/shared/widgets/share_link_dialog.dart';

import '../../core/config/app_config.dart';
import '../../courts/models/main_club.dart';

class ClubCard extends StatefulWidget {
  final MainClub? club;
  final ClubItem? clubItem;
  final VoidCallback? onTap;
  final VoidCallback? onFavoriteToggle;
  final bool? isFavorite;
  final bool isDetailScreen;
  final bool isCourtScreen;
  final int? branches;
  final int? courts;
  final String? statusText;
  final bool isSelected;
  final bool showStatus;
  final VoidCallback? onCoachTap;
  final String? discountText;
  final bool showDiscount;

  const ClubCard({
    super.key,
    this.club,
    this.clubItem,
    this.onTap,
    this.onFavoriteToggle,
    this.isFavorite,
    this.isDetailScreen = false,
    this.isCourtScreen = false,
    this.branches,
    this.courts,
    this.statusText,
    this.isSelected = false,
    this.showStatus = true,
    this.onCoachTap,
    this.discountText,
    this.showDiscount = true,
  });

  @override
  State<ClubCard> createState() => _ClubCardState();
}

class _ClubCardState extends State<ClubCard> {
  Color _getStatusBadgeColor(String status) {
    final s = status.trim().toLowerCase();
    if (s == 'available' || s == 'active') {
      return const Color(0xFF22C55E);
    } else if (s == 'rushing' || s == 'partial') {
      return const Color(0xFFF59E0B);
    } else if (s == 'busy' ||
        s == 'full' ||
        s == 'inactive' ||
        s == 'booked' ||
        s == 'unavailable') {
      return const Color(0xFFEF4444);
    }
    return const Color(0xFF22C55E);
  }

  void _showArenaSheet(String title, IconData icon, {String? body, Widget? child}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _ArenaInfoSheet(title: title, icon: icon, body: body, child: child),
    );
  }

  Widget _buildOverlappingAvatars({double size = 24}) {
    final List<Map<String, String>> coaches = [];

    if (widget.clubItem != null && widget.clubItem!.coachImages.isNotEmpty) {
      for (final coach in widget.clubItem!.coachDetails) {
        coaches.add({"name": coach.name, "image": coach.imageUrl});
      }
    } else if (widget.club != null) {
      for (final coach in widget.club!.coachesBySport) {
        if (coach is Map) {
          final name = (coach['name'] ?? coach['coach_name'] ?? '').toString().trim();

          final firstName = (coach['firstName'] ?? '').toString();

          final lastName = (coach['lastName'] ?? '').toString();

          final imageUrl =
              [
                    coach['company_logo_url'],
                    coach['company_logo'],
                    coach['company_image_url'],
                    coach['img_url'],
                    coach['image_url'],
                    coach['imageUrl'],
                    coach['image'],
                  ]
                  .map((value) => (value ?? '').toString().trim())
                  .firstWhere(
                    (value) => value.isNotEmpty && value.toLowerCase() != 'null',
                    orElse: () => '',
                  );

          coaches.add({
            'name': name.isNotEmpty ? name : '$firstName $lastName'.trim(),
            'image': imageUrl,
          });
        }
      }
    }

    // Preserve existing image-only data support
    if (coaches.isEmpty && widget.clubItem != null) {
      for (final imageUrl in widget.clubItem!.coachImages) {
        if (imageUrl.trim().isNotEmpty) {
          coaches.add({'name': '', 'image': imageUrl});
        }
      }
    }

    // No Coaches
    if (coaches.isEmpty) {
      return const Text(
        'No Coaches',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: Color(0xFF64748B),
        ),
      );
    }

    const int maxItems = 4;

    final bool hasMore = coaches.length > maxItems;

    final int visibleCount = hasMore ? maxItems - 1 : coaches.length;

    final int remainingCount = coaches.length - visibleCount;

    final int totalItems = visibleCount + (hasMore ? 1 : 0);

    final double step = size * 0.75;

    final double totalWidth = size + (totalItems - 1) * step;

    return SizedBox(
      height: size,
      width: totalWidth,
      child: Stack(
        children: [
          ...List.generate(visibleCount, (index) {
            final coach = coaches[index];

            return Positioned(
              left: index * step,
              child: Tooltip(
                message: coach['name']!.isNotEmpty ? coach['name']! : 'Coach',
                child: _buildCoachAvatar(
                  name: coach['name'] ?? '',
                  imageUrl: coach['image'] ?? '',
                  size: size,
                ),
              ),
            );
          }),
          // Additional Coaches Count
          if (hasMore)
            Positioned(
              left: visibleCount * step,
              child: _buildCoachAvatarContainer(
                size: size,
                child: Center(
                  child: Text(
                    '+$remainingCount',
                    style: TextStyle(
                      fontSize: size * 0.35,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCoachAvatar({
    required String name,
    required String imageUrl,
    required double size,
  }) {
    final String rawUrl = imageUrl.trim();

    final String url = rawUrl.isEmpty || rawUrl.toLowerCase() == 'null'
        ? ''
        : formatImageUrl(rawUrl);

    final bool isValidUrl = url.startsWith('http://') || url.startsWith('https://');

    // Backend default placeholder image
    final bool isPlaceholderImage = url.toLowerCase().contains('/images/sign_in_bg.webp');

    return _buildCoachAvatarContainer(
      size: size,
      child: ClipOval(
        child: isValidUrl && !isPlaceholderImage
            ? Image.network(
                url,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return _buildCoachInitials(name, size);
                },
              )
            : _buildCoachInitials(name, size),
      ),
    );
  }

  Widget _buildCoachInitials(String name, double size) {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();

    final String initials = words.isEmpty
        ? ''
        : words.length == 1
        ? words.first[0].toUpperCase()
        : '${words.first[0]}${words.last[0]}'.toUpperCase();

    return Center(
      child: initials.isEmpty
          ? Icon(Icons.person, size: size * 0.55, color: const Color(0xFF1E293B))
          : Text(
              initials,
              style: TextStyle(
                fontSize: size * 0.35,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1E293B),
              ),
            ),
    );
  }

  Widget _buildCoachAvatarContainer({required double size, required Widget child}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFCBE4FB), Color(0xFFA1CDF5)],
        ),
        border: Border.all(color: Colors.white, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 2,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final mainClub = widget.club;
    final clubItem = widget.clubItem;

    if (mainClub == null && clubItem == null) {
      return const SizedBox.shrink();
    }

    final String clubName = mainClub?.clubName ?? clubItem?.clubName ?? '';

    final String location;
    if (mainClub != null) {
      location = [
        mainClub.clubAddress?.city,
        mainClub.clubAddress?.state,
        mainClub.clubAddress?.country,
      ].where((e) => e != null && e.isNotEmpty).join(', ');
    } else {
      location = clubItem?.location ?? '';
    }

    final double rating = mainClub?.displayRating ?? clubItem?.rating ?? 0.0;
    final List<String> sports = mainClub?.clubSports ?? clubItem?.sportsNames ?? [];

    final String imageUrl = mainClub?.displayLogoUrl ?? clubItem?.imageUrl ?? '';
    final bool hasImage = (mainClub != null
        ? mainClub.hasLogo
        : (clubItem != null && clubItem.imageUrl.isNotEmpty));

    final int clubId = mainClub?.clubId ?? clubItem?.id ?? 0;

    final isFavorite =
        widget.isFavorite ??
        mainClub?.displayRating != null; // fallback or external state

    final int branchesCount =
        widget.branches ??
        (mainClub?.totalBranches != null && mainClub!.totalBranches > 0
            ? mainClub.totalBranches
            : (clubItem != null && clubItem.branches > 0 ? clubItem.branches : 3));

    final int courtsCount =
        widget.courts ??
        (mainClub?.totalCourts != null && mainClub!.totalCourts > 0
            ? mainClub.totalCourts
            : (clubItem != null && clubItem.courts > 0 ? clubItem.courts : 30));

    final String statusLabel =
        widget.statusText ??
        (clubItem?.displayStatus != null && clubItem!.displayStatus != 'Active'
            ? clubItem.displayStatus
            : 'Available');

    final String discountLabel = widget.discountText != null
        ? widget.discountText!.trim()
        : (clubItem?.discountValue != null ? clubItem!.discountValue!.trim() : '10% off');

    final cardContent = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 110),
      child: Container(
        decoration: BoxDecoration(
          gradient: AppTheme.onboardingCardGradient,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: widget.isSelected ? const Color(0xFF3B82F6) : Colors.white,
            width: widget.isSelected ? 2.0 : 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: widget.isSelected
                  ? const Color(0xFF3B82F6).withValues(alpha: 0.25)
                  : Colors.black.withValues(alpha: 0.05),
              blurRadius: widget.isSelected ? 12 : 10,
              spreadRadius: widget.isSelected ? 1 : 0,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(23),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Left: Padded + rounded image
                  SizedBox(
                    width: 105,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          hasImage
                              ? Image.network(
                                  imageUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => _clubImagePlaceholder(),
                                )
                              : _clubImagePlaceholder(),
                          if (widget.isSelected)
                            Positioned(
                              top: 8,
                              left: 8,
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: const BoxDecoration(
                                  color: Color(0xFF3B82F6),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 12,
                                ),
                              ),
                            ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: GestureDetector(
                              onTap: widget.onFavoriteToggle,
                              child: Icon(
                                isFavorite ? Icons.favorite : Icons.favorite_border,
                                color: isFavorite ? Colors.red : Colors.white,
                                size: 18,
                                shadows: [
                                  Shadow(
                                    color: Colors.black.withOpacity(0.3),
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (widget.showDiscount && discountLabel.isNotEmpty)
                            Positioned(
                              bottom: 7,
                              left: 7,
                              right: 7,
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.92),
                                    borderRadius: BorderRadius.circular(20),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.12),
                                        blurRadius: 4,
                                        offset: const Offset(0, 1),
                                      ),
                                    ],
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      discountLabel,
                                      maxLines: 1,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF1E293B),
                                        height: 1.2,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Middle: Club details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              clubName,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1E293B),
                                height: 1.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              location.isNotEmpty ? location : 'N/A',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF475569),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Available Sports',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF64748B),
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              sports.isNotEmpty ? sports.join('  ') : 'N/A',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF3B82F6),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 3),
                            RichText(
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              text: TextSpan(
                                children: [
                                  const TextSpan(
                                    text: 'Branches ',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF475569),
                                    ),
                                  ),
                                  TextSpan(
                                    text: '$branchesCount  ',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF3B82F6),
                                    ),
                                  ),
                                  const TextSpan(
                                    text: 'Court ',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF475569),
                                    ),
                                  ),
                                  TextSpan(
                                    text: '$courtsCount',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF3B82F6),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        FittedBox(
                          alignment: Alignment.centerLeft,
                          fit: BoxFit.scaleDown,
                          child: Row(
                            children: [
                              _buildCircleActionButton(Images.shareIcon, () {
                                final String shareLink;
                                final String shareType;
                                if (widget.isCourtScreen) {
                                  // Courts screen se open hone par flavor ke according /courts URL banega
                                  final urlFromApi = widget.club?.shareUrl;
                                  if (urlFromApi != null &&
                                      urlFromApi.trim().isNotEmpty) {
                                    shareLink = urlFromApi.trim();
                                  } else {
                                    shareLink = AppConfig.courtsShareUrl;
                                  }
                                  shareType = 'Court';
                                } else {
                                  // Club list screen ya API se aayi hui shareUrl use hogi
                                  final urlFromApi = clubItem?.shareUrl;
                                  if (urlFromApi != null &&
                                      urlFromApi.trim().isNotEmpty) {
                                    shareLink = urlFromApi.trim();
                                  } else {
                                    // Fallback: Active flavor ke according URL banega
                                    shareLink = AppConfig.getClubShareUrl(clubId);
                                  }
                                  shareType = 'Club';
                                }

                                ShareLinkDialog.show(
                                  context,
                                  shareUrl: shareLink,
                                  title: 'Share Link',
                                  typeLabel: shareType,
                                );
                              }),
                              const SizedBox(width: 4),
                              _buildCircleActionButton(Images.pinIcon, () {
                                if (widget.onCoachTap != null) {
                                  widget.onCoachTap!();
                                } else {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => CoachesScreen(
                                        clubId:
                                            widget.clubItem?.id ?? widget.club?.clubId,
                                        clubName:
                                            widget.clubItem?.clubName ??
                                            widget.club?.clubName,
                                        clubItem:
                                            widget.clubItem ?? widget.club?.toClubItem(),
                                      ),
                                    ),
                                  );
                                }
                              }),
                              const SizedBox(width: 4),
                              _buildCircleActionButton(Images.courtIcon, () {
                                final targetClubId =
                                    widget.club?.clubId ?? widget.clubItem?.id;
                                if (targetClubId == null || targetClubId <= 0) return;
                                final isBranch =
                                    widget.clubItem?.clubParentId != null &&
                                    widget.clubItem!.clubParentId! > 0;
                                final targetType = isBranch
                                    ? 'branch'
                                    : (widget.club != null ? 'club' : 'branch');
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => PlayersScreen(
                                      clubId: targetClubId,
                                      clubName:
                                          widget.club?.clubName ??
                                          widget.clubItem?.clubName,
                                      type: targetType,
                                    ),
                                  ),
                                );
                              }),
                              const SizedBox(width: 4),
                              _buildCircleActionButton(Images.handShakeIcon, () {
                                _showArenaSheet(
                                  'Sponsorship',
                                  Icons.handshake,
                                  body: 'Interested in sponsoring $clubName? Contact us.',
                                );
                              }),
                              const SizedBox(width: 4),
                              _buildCircleActionButton(Images.starIcon, () {
                                final targetClubId =
                                    widget.club?.clubId ?? widget.clubItem?.id;
                                if (targetClubId == null || targetClubId <= 0) return;
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => ReviewsScreen(
                                      clubId: targetClubId,
                                      clubName:
                                          widget.club?.clubName ??
                                          widget.clubItem?.clubName,
                                      reviews: widget.club?.reviews,
                                    ),
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Right: Status + Coach + Rating
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (widget.showStatus && statusLabel.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: _getStatusBadgeColor(statusLabel),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            statusLabel,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        )
                      else
                        const SizedBox.shrink(),
                      // Coach info
                      GestureDetector(
                        onTap: () {
                          if (widget.onCoachTap != null) {
                            widget.onCoachTap!();
                          } else {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => CoachesScreen(
                                  clubId: widget.clubItem?.id ?? widget.club?.clubId,
                                  clubName:
                                      widget.clubItem?.clubName ?? widget.club?.clubName,
                                  clubItem: widget.clubItem ?? widget.club?.toClubItem(),
                                ),
                              ),
                            );
                          }
                        },
                        behavior: HitTestBehavior.opaque,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'COACH',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                            const SizedBox(height: 4),
                            _buildOverlappingAvatars(),
                          ],
                        ),
                      ),
                      // Rating box
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2E8F0).withOpacity(0.5),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Club Rating',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Text(
                                  rating == rating.truncateToDouble()
                                      ? rating.toInt().toString()
                                      : rating.toStringAsFixed(1),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1E293B),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Row(
                                  children: List.generate(5, (index) {
                                    if (rating >= index + 1) {
                                      return const Icon(
                                        Icons.star,
                                        color: Colors.amber,
                                        size: 10,
                                      );
                                    } else if (rating > index) {
                                      return const Icon(
                                        Icons.star_half,
                                        color: Colors.amber,
                                        size: 10,
                                      );
                                    } else {
                                      return const Icon(
                                        Icons.star_border,
                                        color: Color(0xFF94A3B8),
                                        size: 10,
                                      );
                                    }
                                  }),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.onTap != null) {
      return GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: cardContent,
      );
    }
    return cardContent;
  }

  Widget _clubImagePlaceholder() {
    return Image.asset('assets/images/club_dummy.jpg', fit: BoxFit.cover);
  }

  Widget _buildCoachesSheetChild() {
    List<Map<String, String>> coachesList = [];

    if (widget.clubItem != null && widget.clubItem!.coachDetails.isNotEmpty) {
      for (final coach in widget.clubItem!.coachDetails) {
        coachesList.add({
          'name': coach.name.isNotEmpty ? coach.name : 'Coach',
          'sport': coach.sportType,
          'image': coach.imageUrl,
        });
      }
    } else if (widget.club != null && widget.club!.coachesBySport.isNotEmpty) {
      for (final coach in widget.club!.coachesBySport) {
        if (coach is Map) {
          final name = coach['name'] ?? coach['coach_name'] ?? 'Coach';
          final sport = coach['sport_type'] ?? coach['sportType'] ?? coach['sport'] ?? '';
          final img =
              coach['company_image_url'] ??
              coach['image_url'] ??
              coach['imageUrl'] ??
              coach['image'] ??
              '';
          coachesList.add({
            'name': name.toString(),
            'sport': sport.toString(),
            'image': img.toString(),
          });
        }
      }
    }

    if (coachesList.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'No coach details available for this club.',
          style: TextStyle(fontSize: 14, color: Color(0xFF475569)),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: coachesList.map((coach) {
        final String name = coach['name'] ?? 'Coach';
        final String sport = coach['sport'] ?? '';
        final String rawImg = coach['image'] ?? '';
        final String formattedUrl = formatImageUrl(rawImg);
        final bool hasImage =
            formattedUrl.startsWith('http://') || formattedUrl.startsWith('https://');

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundImage: hasImage ? NetworkImage(formattedUrl) : null,
                backgroundColor: const Color(0xFFDBEAFE),
                child: !hasImage
                    ? const Icon(Icons.person, color: Color(0xFF1E40AF), size: 20)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    if (sport.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          sport,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF3B82F6),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildPlayersSheetChild() {
    final int count = widget.clubItem?.noOfUsers ?? 0;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: Color(0xFFEFF6FF),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.groups, color: Color(0xFF3B82F6), size: 20),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Registered Players',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  Text(
                    '$count Players',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Join this club to connect with active players and participate in upcoming tournaments and matches.',
            style: TextStyle(fontSize: 13, height: 1.4, color: Color(0xFF475569)),
          ),
        ],
      ),
    );
  }

  Widget _buildRatingSheetChild(double rating, int totalReviews) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Column(
            children: [
              Text(
                rating == rating.truncateToDouble()
                    ? rating.toInt().toString()
                    : rating.toStringAsFixed(1),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B),
                ),
              ),
              Row(
                children: List.generate(5, (index) {
                  return Icon(
                    rating >= index + 1
                        ? Icons.star
                        : (rating > index ? Icons.star_half : Icons.star_border),
                    color: Colors.amber,
                    size: 14,
                  );
                }),
              ),
            ],
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Club Rating',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  totalReviews > 0
                      ? 'Based on $totalReviews member reviews'
                      : 'No reviews submitted yet.',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCircleActionButton(dynamic icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 26,
        height: 26,
        decoration: const BoxDecoration(color: Color(0xFF34495E), shape: BoxShape.circle),
        child: Center(
          child: icon is String
              ? Image.asset(icon, width: 13, height: 13, color: Colors.white)
              : icon is IconData
              ? Icon(icon, color: Colors.white, size: 13)
              : const SizedBox.shrink(),
        ),
      ),
    );
  }
}

class _ArenaInfoSheet extends StatelessWidget {
  const _ArenaInfoSheet({required this.title, required this.icon, this.body, this.child});

  final String title;
  final IconData icon;
  final String? body;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(icon, color: const Color(0xFF1E40AF), size: 24),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (child != null) child!,
          if (child == null && body != null)
            Text(
              body!,
              style: const TextStyle(fontSize: 14, height: 1.6, color: Color(0xFF374151)),
            ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1F2937),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Close', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}
