import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/auth/providers/auth_provider.dart';
import 'package:smart_sports/core/providers/profile_members_provider.dart';

import 'package:smart_sports/role_specific/common/role_router.dart';

import 'members_tab.dart';
import 'package:smart_sports/core/widgets/loading_widget.dart';

/// Member-role specific Members tab backed by `/api/profile/members`.
class MemberProfileMembersTab extends ConsumerStatefulWidget {
  final Color roleColor;
  final bool isMobile;
  final bool isEditMode;
  final int? userId;
  final bool useBookingStepBar;
  final UserRole? role;

  const MemberProfileMembersTab({
    super.key,
    required this.roleColor,
    required this.isMobile,
    this.isEditMode = true,
    this.userId,
    this.useBookingStepBar = false,
    this.role,
  });

  @override
  ConsumerState<MemberProfileMembersTab> createState() =>
      MemberProfileMembersTabState();
}

class MemberProfileMembersTabState
    extends ConsumerState<MemberProfileMembersTab> {
  final _membersTabKey = GlobalKey<MembersTabState>();

  /// Called by parent (AppBar Save) via GlobalKey.
  Future<bool> saveMembers() async {
    final success =
        await (_membersTabKey.currentState?.saveToApi() ?? Future.value(true));
    // No immediate invalidate here — local state already reflects edits.
    // Provider is invalidated in deactivate() when the user leaves the tab.
    return success;
  }

  @override
  Widget build(BuildContext context) {
    final asyncData = widget.userId != null
        ? ref.watch(profileMembersByIdProvider(widget.userId!))
        : ref.watch(profileMembersProvider);

    return asyncData.when(
      loading: () => const Center(
        child: ThemeRotatingLoader(size: 48, strokeWidth: 4.5),
      ),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 44, color: Colors.red),
              const SizedBox(height: 12),
              const Text('Failed to load members'),
              const SizedBox(height: 8),
              Text(
                e.toString(),
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey[700]),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () {
                  if (widget.userId != null) {
                    ref.invalidate(profileMembersByIdProvider(widget.userId!));
                  } else {
                    ref.invalidate(profileMembersProvider);
                  }
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (data) {
        // Expected:
        // { no_of_members: 0, members: [] }
        final noOfMembers = (data['no_of_members'] is num)
            ? (data['no_of_members'] as num).toInt()
            : int.tryParse('${data['no_of_members'] ?? ''}') ?? 0;

        final members = (data['members'] is List)
            ? List<Map<String, dynamic>>.from(
                (data['members'] as List).whereType<Map>().map(
                  (m) => Map<String, dynamic>.from(m),
                ),
              )
            : <Map<String, dynamic>>[];

        final user =
            widget.userId == null ? ref.watch(authStateProvider).user : null;
        final mainMemberPreferredClubs = user == null
            ? null
            : <String, dynamic>{
                'preferClubs': (user.preferClubs ?? const [])
                    .where((c) => c.clubId != null)
                    .map(
                      (c) => <String, dynamic>{
                        'club_id': c.clubId,
                        if (c.clubName != null &&
                            c.clubName!.trim().isNotEmpty)
                          'club_name': c.clubName!.trim(),
                      },
                    )
                    .toList(),
                'distance': (user.distance ?? '').trim(),
                'distanceUnit': (user.distanceUnit ?? '').trim(),
              };

        final mainMemberAddress = user == null
            ? null
            : <String, dynamic>{
                'line1': (user.addressLine1 ?? '').trim(),
                'line2': (user.addressLine2 ?? '').trim(),
                'city': (user.city ?? '').trim(),
                'state': (user.state ?? '').trim(),
                'zipCode': (user.zipCode ?? '').trim(),
                'country': (user.country ?? '').trim(),
                'timeZone': (user.timeZone ?? '').trim(),
              };

        final mainMemberPracticePlans = user == null
            ? null
            : (user.practicePlans ?? const [])
                .map(
                  (p) => <String, dynamic>{
                    'practice_day': p.practiceDay,
                    'practice_start_time': p.practiceStartTime,
                    'practice_end_time': p.practiceEndTime,
                  },
                )
                .toList();

        return MembersTab(
          key: _membersTabKey,
          roleColor: widget.roleColor,
          isMobile: widget.isMobile,
          isEditMode: widget.isEditMode,
          initialNoOfMembers: noOfMembers,
          initialMembersApi: members,
          mainMemberPreferredClubs: mainMemberPreferredClubs,
          mainMemberAddress: mainMemberAddress,
          mainMemberPracticePlans: mainMemberPracticePlans,
          useBookingStepBar: widget.useBookingStepBar,
          role: widget.role,
          onSaveMembersApi: widget.isEditMode
              ? (membersToSave) async {
                  final authService = ref.read(authServiceProvider);
                  final response = await authService.saveProfileMembers(
                    membersToSave,
                  );
                  // Do NOT invalidate the provider here — the local MembersTab
                  // state already reflects the saved data. The provider will be
                  // invalidated in deactivate() (when the user leaves this tab)
                  // so fresh data is fetched lazily on re-entry.
                  return response.success;
                }
              : null,
        );
      },
    );
  }

  /// Invalidate the cache when the user navigates away from this tab so that
  /// the next time they visit it they get a fresh GET from the server.
  @override
  void deactivate() {
    if (widget.userId != null) {
      ref.invalidate(profileMembersByIdProvider(widget.userId!));
    } else {
      ref.invalidate(profileMembersProvider);
    }
    super.deactivate();
  }
}
