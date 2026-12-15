import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/auth/providers/auth_provider.dart';
import 'package:smart_sports/auth/models/sign_in_response.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/shared/navigation/role_navigation_manager.dart';
import 'package:smart_sports/common/widgets/certificate_preview_dialog.dart';
import 'package:smart_sports/common/widgets/common_coach_card.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/core/providers/subscription_provider.dart';

class CoachesSection extends ConsumerStatefulWidget {
  const CoachesSection({
    super.key,
    required this.coaches,
    required this.onChanged,
  });

  final List<Map<String, dynamic>> coaches;
  final VoidCallback onChanged;

  @override
  ConsumerState<CoachesSection> createState() => _CoachesSectionState();
}

class _CoachesSectionState extends ConsumerState<CoachesSection> {
  // No hardcoded mock data. Coaches are exclusively loaded from the API.

  ({bool canShow, bool showUpgrade}) _getCoachRatingsGating() {
    final hasAccess = ref.watch(coachRatingsAccessProvider);
    return (canShow: hasAccess, showUpgrade: !hasAccess);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.coaches.isEmpty) {
      return const SizedBox.shrink();
    }

    final gating = _getCoachRatingsGating();

    // Sync API coaches with display profiles
    final displayCoaches = List<Map<String, dynamic>>.generate(
      widget.coaches.length,
      (index) {
        final apiCoach = widget.coaches[index];
        final profile = <String, dynamic>{};

        profile['is_block'] = apiCoach['is_block'] == true;
        profile['coach_id'] = apiCoach['coach_id'] ?? 0;
        
        if (apiCoach['name'] != null &&
            apiCoach['name'].toString().isNotEmpty) {
          profile['name'] = apiCoach['name'];
        } else {
          profile['name'] = 'Coach';
        }

        if (apiCoach['avatar_url'] != null &&
            apiCoach['avatar_url'].toString().isNotEmpty) {
          profile['avatar_url'] = apiCoach['avatar_url'];
        } else {
          profile['avatar_url'] = '';
        }

        if (apiCoach['specialization'] != null &&
            apiCoach['specialization'].toString().isNotEmpty) {
          profile['specialization'] = apiCoach['specialization'];
        } else {
          profile['specialization'] = '-';
        }

        if (apiCoach['experience'] != null &&
            apiCoach['experience'].toString().isNotEmpty) {
          profile['experience'] = apiCoach['experience'];
        } else {
          profile['experience'] = '-';
        }

        if (apiCoach['certification'] != null &&
            apiCoach['certification'].toString().isNotEmpty) {
          profile['certification'] = apiCoach['certification'];
        } else {
          profile['certification'] = '-';
        }
        profile['certification_url'] =
            (apiCoach['certification_url'] ??
                    apiCoach['certi_filename_url'] ??
                    apiCoach['certificate_url'] ??
                    '')
                .toString();

        if (apiCoach['availability'] != null &&
            apiCoach['availability'].toString().isNotEmpty) {
          final avail = apiCoach['availability'];
          if (avail is List) {
            profile['availability'] = avail
                .map((e) => e.toString().trim())
                .where((e) => e.isNotEmpty)
                .join('\n');
          } else {
            final str = avail.toString().trim();
            final dayRegex = RegExp(
              r',\s*(?=(?:Monday|Tuesday|Wednesday|Thursday|Friday|Saturday|Sunday|Mon|Tue|Wed|Thu|Fri|Sat|Sun|Weekend|Weekends|Weekday|Weekdays|Daily|Everyday|Every\s+day|All\s+days|Holiday|Holidays|Public\s+Holiday|Public\s+Holidays)\b)',
              caseSensitive: false,
            );
            profile['availability'] = str.replaceAll(dayRegex, '\n');
          }
        } else {
          profile['availability'] = '-';
        }

        profile['gender_prefer'] = '-';
        profile['language'] = '-';
        profile['distance'] = '-';
        profile['rate'] = '-';
        profile['rating'] = 0.0;
        profile['reviews'] = '0 Reviews';

        return profile;
      },
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ─── Header Row: Coachs Title + Upgrade Pill Button ──────────
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
          child: Row(
            children: [
              const Text(
                'COACHES',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF1E293B),
                  letterSpacing: 0.5,
                ),
              ),
              if (gating.showUpgrade) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: InkWell(
                      onTap: () {
                        final userRole =
                            ref.read(currentUserProvider)?.role?.toUserRole() ??
                            UserRole.club;
                        final int index = userRole == UserRole.corporate
                            ? 3
                            : 4;
                        RoleNavigationManager.navigateToProfile(
                          context,
                          userRole,
                          initialTabIndex: index,
                        );
                      },
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [Color(0xFF22284F), Color(0xFF2C3F52)],
                          ),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: Colors.white, width: 1.5),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.04),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Text(
                          'Upgrade To Unlock Coach Ratings And Reviews',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 12),

        // ─── Coach Cards List ─────────────────────────────────────────
        ...displayCoaches.map((coach) {
          final isBlocked = coach['is_block'] == true;

          return CommonCoachCard(
            margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            coachName: coach['name'] ?? '',
            avatarUrl: coach['avatar_url'] ?? '',
            isBlocked: isBlocked,
            onBlockToggled: () async {
              String note = '';
              if (!isBlocked) {
                final result = await _showBlockNoteDialog(context);
                if (result == null) return; // User cancelled
                note = result;
              } else {
                final result = await _showUnblockNoteDialog(context);
                if (result == null) return; // User cancelled
                note = result;
              }

              // Update widget.coaches list for payload, but don't do demo UI update
              final targetId = coach['coach_id'];
              final index = widget.coaches.indexWhere(
                (c) => c['coach_id'] == targetId || c['coachId'] == targetId,
              );
              if (index != -1) {
                widget.coaches[index]['is_block'] = !isBlocked;
                widget.coaches[index]['note'] = note;
              } else {
                widget.coaches.add({
                  'coach_id': targetId,
                  'is_block': !isBlocked,
                  'note': note,
                });
              }
              widget.onChanged();
            },
            genderPrefer: coach['gender_prefer']?.toString() ?? '',
            specialization: coach['specialization']?.toString() ?? '',
            experience: coach['experience']?.toString() ?? '',
            certification: coach['certification']?.toString() ?? '',
            linkifyCertification: true,
            onCertificationTap: () => showCertificatePreviewDialog(
              context,
              coachName: coach['name']?.toString() ?? 'Coach',
              certificationName: coach['certification']?.toString() ?? '',
              certificationUrl: coach['certification_url']?.toString(),
            ),
            language: coach['language']?.toString() ?? '',
            availability: coach['availability']?.toString() ?? '',
            rating: (coach['rating'] as num?)?.toDouble() ?? 0.0,
            reviews:
                int.tryParse(
                  coach['reviews']?.toString().split(' ').first ?? '0',
                ) ??
                0,
            canShowRating: gating.canShow,
            distance: coach['distance']?.toString() ?? '',
            hourlyRate: coach['rate']?.toString() ?? '',
          );
        }),
      ],
    );
  }

  Future<String?> _showBlockNoteDialog(BuildContext context) async {
    final TextEditingController noteController = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 400),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            decoration: BoxDecoration(
              gradient: AppTheme.onboardingCardGradient,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withAlpha(150), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(40),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Block Coach',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(150),
                    border: Border.all(color: Colors.black.withAlpha(20), width: 1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: TextField(
                    controller: noteController,
                    decoration: InputDecoration(
                      hintText: 'Kindly provide the reason for blocking this coach',
                      hintStyle: TextStyle(
                        fontSize: 14,
                        color: const Color(0xFF1E293B).withOpacity(0.5),
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                    ),
                    maxLines: 3,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF1E293B),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      height: 44,
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF475569),
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    SizedBox(
                      height: 44,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context, noteController.text),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.error,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                          elevation: 4,
                          shadowColor: AppTheme.error.withOpacity(0.4),
                        ),
                        child: const Text(
                          'Block',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<String?> _showUnblockNoteDialog(BuildContext context) async {
    final TextEditingController noteController = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 400),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            decoration: BoxDecoration(
              gradient: AppTheme.onboardingCardGradient,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withAlpha(150), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(40),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Unblock Coach',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(150),
                    border: Border.all(color: Colors.black.withAlpha(20), width: 1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: TextField(
                    controller: noteController,
                    decoration: InputDecoration(
                      hintText: 'Kindly provide the reason for unblocking this coach',
                      hintStyle: TextStyle(
                        fontSize: 14,
                        color: const Color(0xFF1E293B).withOpacity(0.5),
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                    ),
                    maxLines: 3,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF1E293B),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      height: 44,
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF475569),
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    SizedBox(
                      height: 44,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context, noteController.text),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                          elevation: 4,
                          shadowColor: Colors.black.withOpacity(0.4),
                        ),
                        child: const Text(
                          'Unblock',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
