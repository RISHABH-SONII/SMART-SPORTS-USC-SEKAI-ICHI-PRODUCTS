import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/auth/providers/auth_provider.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smart_sports/common/models/club_item.dart';
import 'package:smart_sports/common/widgets/certificate_preview_dialog.dart';
import 'package:smart_sports/common/widgets/common_coach_card.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/core/utils/auth_utils.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/shared/navigation/role_navigation_manager.dart';
import 'package:smart_sports/shared/widgets/circular_back_button.dart';
import 'package:smart_sports/shared/widgets/role_sidebar.dart';
import '../models/all_coaches_response.dart';
import '../models/club_detail_item.dart';
import '../providers/all_coaches_provider.dart';
import '../providers/club_detail_provider.dart';
import 'package:smart_sports/core/providers/subscription_provider.dart';

class CoachItemData {
  final int id;
  final String name;
  final String avatarUrl;
  final bool isBlocked;
  final String genderPrefer;
  final String specialization;
  final String experience;
  final String certification;
  final String certificateUrl;
  final String language;
  final String availability;
  final double rating;
  final int reviews;
  final String distance;
  final String hourlyRate;
  final bool isClubCoach;

  const CoachItemData({
    required this.id,
    required this.name,
    required this.avatarUrl,
    required this.isBlocked,
    required this.genderPrefer,
    required this.specialization,
    required this.experience,
    required this.certification,
    this.certificateUrl = '',
    required this.language,
    required this.availability,
    required this.rating,
    required this.reviews,
    required this.distance,
    required this.hourlyRate,
    this.isClubCoach = false,
  });

  CoachItemData copyWith({
    bool? isBlocked,
    String? certification,
    String? certificateUrl,
  }) {
    return CoachItemData(
      id: id,
      name: name,
      avatarUrl: avatarUrl,
      isBlocked: isBlocked ?? this.isBlocked,
      genderPrefer: genderPrefer,
      specialization: specialization,
      experience: experience,
      certification: certification ?? this.certification,
      certificateUrl: certificateUrl ?? this.certificateUrl,
      language: language,
      availability: availability,
      rating: rating,
      reviews: reviews,
      distance: distance,
      hourlyRate: hourlyRate,
      isClubCoach: isClubCoach,
    );
  }

  factory CoachItemData.fromAllCoachModel(
    AllCoachModel model, {
    bool isBlocked = false,
    bool isClubCoach = false,
  }) {
    return CoachItemData(
      id: model.coachId != 0 ? model.coachId : model.userId,
      name: model.coachName,
      avatarUrl: formatImageUrl(model.coachImageUrl),
      isBlocked: isBlocked || model.blocked,
      genderPrefer: model.genderPreference.isNotEmpty
          ? model.genderPreference.join(', ')
          : '-',
      specialization: model.specialization.isNotEmpty
          ? model.specialization.join(', ')
          : '-',
      experience: model.coachingExperienceSummary,
      certification: model.certificationSummary,
      certificateUrl: model.certificateUrl,
      language: model.languageSpoken.isNotEmpty
          ? model.languageSpoken.join(', ')
          : '-',
      availability: model.availabilitySummary,
      rating: model.rating,
      reviews: model.totalReviews,
      distance: model.distance,
      hourlyRate: model.hourlySessionRateDisplay,
      isClubCoach: isClubCoach,
    );
  }
}

class CoachesScreen extends ConsumerStatefulWidget {
  final int? clubId;
  final String? clubName;
  final ClubItem? clubItem;

  const CoachesScreen({super.key, this.clubId, this.clubName, this.clubItem});

  @override
  ConsumerState<CoachesScreen> createState() => _CoachesScreenState();
}

class _CoachesScreenState extends ConsumerState<CoachesScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  // final Map<int, bool> _blockedOverrides = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final lastFetched = allCoachesLastFetchedAt;
      if (lastFetched == null ||
          DateTime.now().difference(lastFetched) > const Duration(minutes: 5)) {
        ref.invalidate(allCoachesProvider);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ===========================================================================
  // TODO [Coach Matching Note]:
  // When integrating with `/api/get-all-coaches-list`:
  // Match club assigned coaches (from club list response) with all coaches response using:
  // 1. ID Match: (allCoach.coachId == clubCoach.id || allCoach.userId == clubCoach.id)
  // 2. Name Match: allCoach.coachName.trim().toLowerCase() == clubCoach.name.trim().toLowerCase()
  // Reference Artifact: coach_matching_logic_note.md
  // ===========================================================================
  List<CoachItemData> _extractCoaches({ClubDetailItem? clubDetail}) {
    final Map<String, CoachItemData> coachMap = {};
    final Set<int> seenIds = {};
    final Set<String> seenNames = {};

    void addCoach({
      required int id,
      int? coachUserId,
      required String name,
      required String avatarUrl,
      required String specialization,
      String experience = '-',
      String certification = '-',
      String certificateUrl = '',
      String language = '-',
      String availability = '-',
      double rating = 0.0,
      int reviews = 0,
      String distance = '-',
      String hourlyRate = '-',
      bool isBlocked = false,
      String genderPrefer = '-',
    }) {
      final cleanName = name.trim();
      final nameLower = cleanName.toLowerCase();
      if (cleanName.isEmpty || cleanName == '-') return;

      if (seenNames.contains(nameLower)) return;
      if (id != 0 && seenIds.contains(id)) return;
      if (coachUserId != null && coachUserId != 0 && seenIds.contains(coachUserId)) return;

      if (id != 0) seenIds.add(id);
      if (coachUserId != null && coachUserId != 0) seenIds.add(coachUserId);
      seenNames.add(nameLower);

      final key = id != 0
          ? 'id_$id'
          : (coachUserId != null && coachUserId != 0 ? 'cuid_$coachUserId' : 'name_$nameLower');
      coachMap[key] = CoachItemData(
        id: id != 0 ? id : (coachUserId ?? 0),
        name: cleanName,
        avatarUrl: formatImageUrl(avatarUrl),
        isBlocked: isBlocked,
        genderPrefer: genderPrefer.isNotEmpty ? genderPrefer : '-',
        specialization: specialization.isNotEmpty ? specialization : '-',
        experience: experience.isNotEmpty ? experience : '-',
        certification: certification.isNotEmpty ? certification : '-',
        certificateUrl: certificateUrl,
        language: language.isNotEmpty ? language : '-',
        availability: availability.isNotEmpty ? availability : '-',
        rating: rating,
        reviews: reviews,
        distance: distance.isNotEmpty ? distance : '-',
        hourlyRate: hourlyRate.isNotEmpty ? hourlyRate : '-',
        isClubCoach: true,
      );
    }

    // 1. Extract club-assigned coaches directly from widget.clubItem.coachDetails passed from club listing
    if (widget.clubItem != null && widget.clubItem!.coachDetails.isNotEmpty) {
      for (final cd in widget.clubItem!.coachDetails) {
        addCoach(
          id: cd.id != 0 ? cd.id : (cd.coachUserId ?? 0),
          coachUserId: cd.coachUserId,
          name: cd.name,
          avatarUrl: cd.imageUrl,
          specialization: cd.sportType,
          experience: cd.experience ?? '-',
          certification: cd.certification ?? '-',
          language: cd.language ?? '-',
          availability: cd.availability ?? '-',
          rating: cd.rating,
          reviews: cd.reviews,
          distance: cd.distance ?? '-',
          hourlyRate: cd.hourlyRate ?? '-',
          isBlocked: cd.isBlocked,
          genderPrefer: cd.genderPrefer ?? '-',
        );
      }
    }

    // 2. Extract from clubDetail (e.g. from clubDetailProvider)
    if (clubDetail != null) {
      for (final sport in clubDetail.sports) {
        for (final c in sport.coaches) {
          final id = c.coachId != 0 ? c.coachId : c.coachUserId;
          final rate = c.hourlySessionRate.isNotEmpty
              ? '${c.currency.isNotEmpty ? c.currency : "\$"} ${c.hourlySessionRate}'
              : '-';
          addCoach(
            id: id,
            name: c.coachName,
            avatarUrl: c.companyImageUrl,
            specialization: c.sportType.isNotEmpty ? c.sportType : sport.sportsName,
            experience: c.experience,
            certification: c.certificateName,
            certificateUrl: c.certificateUrl,
            language: c.languageSpoken,
            availability: c.availabilityString,
            rating: c.rating,
            reviews: c.totalReviews,
            distance: c.distance,
            hourlyRate: rate,
            isBlocked: c.blocked,
          );
        }
      }

      for (final pac in clubDetail.parentAssignedCoaches) {
        final id = pac.coachId != 0 ? pac.coachId : (pac.coach?.id ?? pac.userId);
        final rate = pac.hourlySessionRate.isNotEmpty
            ? '${pac.currency.isNotEmpty ? pac.currency : "\$"} ${pac.hourlySessionRate}'
            : '-';
        addCoach(
          id: id,
          name: pac.coach?.fullName ?? '',
          avatarUrl: pac.coach?.companyLogo ?? '',
          specialization: pac.sportType,
          experience: pac.experience,
          certification: pac.certificateName,
          certificateUrl: pac.certificateUrl,
          language: pac.languageSpoken,
          availability: pac.availabilityString,
          rating: pac.rating,
          reviews: pac.totalReviews,
          distance: pac.distance,
          hourlyRate: rate,
          isBlocked: pac.blocked,
        );
      }
    }

    return coachMap.values.toList();
  }

  List<CoachItemData> _getDisplayCoaches({
    required List<AllCoachModel> allApiCoaches,
    required List<CoachItemData> fallbackClubCoaches,
  }) {
    final bool isClubContext =
        widget.clubItem != null || widget.clubId != null;

    // When viewing a specific club:
    if (isClubContext) {
      final clubCoaches = widget.clubItem?.coachDetails ?? [];
      // If the selected club has no coaches assigned, return empty list
      if (clubCoaches.isEmpty && fallbackClubCoaches.isEmpty) {
        return [];
      }
    } else {
      // Generic view (no club selected): show all API coaches
      if (allApiCoaches.isNotEmpty) {
        final Map<String, CoachItemData> uniqueGeneric = {};
        for (final c in allApiCoaches) {
          final id = c.coachId != 0 ? c.coachId : c.userId;
          final nameLower = c.coachName.trim().toLowerCase();
          final key = id != 0 ? 'id_$id' : 'name_$nameLower';
          if (!uniqueGeneric.containsKey(key)) {
            uniqueGeneric[key] =
                CoachItemData.fromAllCoachModel(c, isClubCoach: false);
          }
        }
        return uniqueGeneric.values.toList();
      }
      return fallbackClubCoaches;
    }

    final clubCoaches = widget.clubItem?.coachDetails ?? [];

    final Set<int> clubCoachIds = {};
    final Set<String> clubCoachNames = {};

    for (final cd in clubCoaches) {
      if (cd.id != 0) clubCoachIds.add(cd.id);
      if (cd.coachUserId != null && cd.coachUserId != 0) {
        clubCoachIds.add(cd.coachUserId!);
      }
      final cleanName = cd.name.trim().toLowerCase();
      if (cleanName.isNotEmpty && cleanName != '-') {
        clubCoachNames.add(cleanName);
      }
    }

    for (final fc in fallbackClubCoaches) {
      if (fc.id != 0) clubCoachIds.add(fc.id);
      final cleanName = fc.name.trim().toLowerCase();
      if (cleanName.isNotEmpty && cleanName != '-') {
        clubCoachNames.add(cleanName);
      }
    }

    final List<CoachItemData> displayList = [];
    final Set<int> addedCoachIds = {};
    final Set<String> addedCoachNames = {};

    bool tryAddToDisplayList(CoachItemData coach) {
      final cleanName = coach.name.trim().toLowerCase();
      if (cleanName.isEmpty || cleanName == '-') return false;
      if (addedCoachNames.contains(cleanName)) return false;
      if (coach.id != 0 && addedCoachIds.contains(coach.id)) return false;

      if (coach.id != 0) addedCoachIds.add(coach.id);
      addedCoachNames.add(cleanName);
      displayList.add(coach);
      return true;
    }

    // 1. Filter from allApiCoaches by matching coach ID or name
    for (final apiCoach in allApiCoaches) {
      final nameLower = apiCoach.coachName.trim().toLowerCase();
      final bool matchesId =
          (apiCoach.coachId != 0 && clubCoachIds.contains(apiCoach.coachId)) ||
              (apiCoach.userId != 0 && clubCoachIds.contains(apiCoach.userId));
      final bool matchesName =
          nameLower.isNotEmpty && clubCoachNames.contains(nameLower);

      if (matchesId || matchesName) {
        if (!addedCoachNames.contains(nameLower) &&
            (apiCoach.coachId == 0 || !addedCoachIds.contains(apiCoach.coachId)) &&
            (apiCoach.userId == 0 || !addedCoachIds.contains(apiCoach.userId))) {
          print(
            '🎯 [CoachesScreen] Matched coach with all-coaches API: "${apiCoach.coachName}" (coachId: ${apiCoach.coachId}, userId: ${apiCoach.userId})',
          );
          CoachItemData? matchedFallback;
          for (final fc in fallbackClubCoaches) {
            final fcName = fc.name.trim().toLowerCase();
            final bool idMatch =
                fc.id != 0 &&
                (fc.id == apiCoach.coachId || fc.id == apiCoach.userId);
            final bool nameMatch = nameLower.isNotEmpty && fcName == nameLower;
            if (idMatch || nameMatch) {
              matchedFallback = fc;
              break;
            }
          }
          final itemData = CoachItemData.fromAllCoachModel(
            apiCoach,
            isBlocked: matchedFallback?.isBlocked ?? false,
            isClubCoach: true,
          );
          final resolvedCertification =
              (itemData.certification == '-' ||
                      itemData.certification.isEmpty) &&
                  (matchedFallback?.certification.isNotEmpty ?? false) &&
                  matchedFallback!.certification != '-'
              ? matchedFallback.certification
              : itemData.certification;
          final resolvedCertUrl =
              (matchedFallback?.certificateUrl.isNotEmpty ?? false)
              ? matchedFallback!.certificateUrl
              : itemData.certificateUrl;
          tryAddToDisplayList(
            itemData.copyWith(
              certification: resolvedCertification,
              certificateUrl: resolvedCertUrl,
            ),
          );
          if (apiCoach.coachId != 0) addedCoachIds.add(apiCoach.coachId);
          if (apiCoach.userId != 0) addedCoachIds.add(apiCoach.userId);
        }
      }
    }

    // 2. Include any club coach that wasn't found in allApiCoaches response
    for (final fc in fallbackClubCoaches) {
      final nameLower = fc.name.trim().toLowerCase();
      final bool alreadyAdded =
          (fc.id != 0 && addedCoachIds.contains(fc.id)) ||
              (nameLower.isNotEmpty && addedCoachNames.contains(nameLower));
      if (!alreadyAdded) {
        print(
          '⚠️ [CoachesScreen] Coach "${fc.name}" (id: ${fc.id}) not found in all-coaches API; displaying fallback with basic details',
        );
        tryAddToDisplayList(fc);
      }
    }

    return displayList;
  }

  Widget _buildShimmerList() {
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 24, top: 4),
      itemCount: 4,
      itemBuilder: (context, index) {
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          height: 180,
          decoration: BoxDecoration(
            gradient: AppTheme.onboardingCardGradientSoft,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(19),
            child: Shimmer.fromColors(
              baseColor: const Color(0xFFE2E8F0),
              highlightColor: const Color(0xFFF8FAFF),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          width: 120,
                          height: 16,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          width: 60,
                          height: 24,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          width: 80,
                          height: 14,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        Container(
                          width: 80,
                          height: 14,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        Container(
                          width: 80,
                          height: 14,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          width: 80,
                          height: 14,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        Container(
                          width: 80,
                          height: 14,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        Container(
                          width: 80,
                          height: 14,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // Future<String?> _showBlockNoteDialog(BuildContext context) {
  //   return showDialog<String>(
  //     context: context,
  //     builder: (dialogCtx) => const _CoachNoteDialog(
  //       title: 'Block Coach',
  //       hintText: 'Kindly provide the reason for blocking this coach',
  //       actionButtonText: 'Block',
  //       actionButtonColor: AppTheme.error,
  //       actionShadowColor: Color(0x66EF4444),
  //     ),
  //   );
  // }

  // Future<String?> _showUnblockNoteDialog(BuildContext context) {
  //   return showDialog<String>(
  //     context: context,
  //     builder: (dialogCtx) => const _CoachNoteDialog(
  //       title: 'Unblock Coach',
  //       hintText: 'Kindly provide the reason for unblocking this coach',
  //       actionButtonText: 'Unblock',
  //       actionButtonColor: Color(0xFF22284F),
  //       actionShadowColor: Color(0x4D000000),
  //     ),
  //   );
  // }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final currentRole = authState.user?.role?.toUserRole() ?? UserRole.member;

    final hasCoachRatings = ref.watch(coachRatingsAccessProvider);
    final allCoachesAsync = ref.watch(allCoachesProvider);
    final allApiCoaches = allCoachesAsync.value ?? [];

    allCoachesAsync.whenOrNull(
      data: (data) =>
          print('✅ [CoachesScreen] allCoachesProvider returned ${data.length} coaches'),
      error: (err, _) =>
          print('❌ [CoachesScreen] allCoachesProvider error: $err'),
    );

    final clubDetailAsync = widget.clubId != null
        ? ref.watch(clubDetailProvider(widget.clubId!))
        : null;
    final clubDetail = clubDetailAsync?.value?.data;

    final currentUserId = authState.user?.id;
    final ownerUserId = clubDetail?.userId ?? widget.clubItem?.userId ?? 0;
    final bool isClubOwner =
        widget.clubId != null &&
        currentUserId != null &&
        ownerUserId != 0 &&
        currentUserId == ownerUserId;

    final fallbackClubCoaches = _extractCoaches(clubDetail: clubDetail);
    final rawCoaches = _getDisplayCoaches(
      allApiCoaches: allApiCoaches,
      fallbackClubCoaches: fallbackClubCoaches,
    );

    // Apply search filter
    final coachesList = rawCoaches.where((c) {
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return c.name.toLowerCase().contains(q) ||
          c.specialization.toLowerCase().contains(q) ||
          c.experience.toLowerCase().contains(q);
    }).toList();

    final bool isClubLoading = widget.clubId != null &&
        (widget.clubItem == null || widget.clubItem!.coachDetails.isEmpty) &&
        (clubDetailAsync?.isLoading ?? false);

    final bool isKnownEmptyClub = (widget.clubItem != null ||
            (widget.clubId != null && clubDetailAsync?.hasValue == true)) &&
        fallbackClubCoaches.isEmpty;

    final bool showShimmer = ((allCoachesAsync.isLoading ||
                (allApiCoaches.isEmpty && !allCoachesAsync.hasError)) ||
            isClubLoading) &&
        !isKnownEmptyClub;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFFEFF6FF), // Light blue background
      drawer: Drawer(
        elevation: 0,
        child: SafeArea(
          child: RoleSidebar(
            role: currentRole,
            selectedIndex: -1,
            edgeToEdge: true,
            onSelectIndex: (index) => RoleNavigationManager.navigateToScreen(
              context,
              currentRole,
              index,
            ),
            onProfileTap: () =>
                RoleNavigationManager.navigateToProfile(context, currentRole),
            onSignOut: () => AuthUtils.handleLogoutFromContext(context),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Header matching screenshot exactly
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 12.0,
              ),
              child: Row(
                children: [
                  CircularBackButton(onTap: () => Navigator.of(context).pop()),
                  const SizedBox(width: 12),
                  const Text(
                    'COACHES',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: Colors.black,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const Spacer(),
                  if (!hasCoachRatings)
                    InkWell(
                      onTap: () {
                        final authState = ref.read(authStateProvider);
                        final currentRole =
                            authState.user?.role?.toUserRole() ?? UserRole.member;
                        final int targetTab = currentRole == UserRole.corporate
                            ? 3
                            : 4;
                        RoleNavigationManager.navigateToProfile(
                          context,
                          currentRole,
                          closeDrawer: false,
                          initialTabIndex: targetTab,
                        );
                      },
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF22284F),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: Colors.white, width: 1.5),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.22),
                              blurRadius: 8,
                              spreadRadius: 0,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: const Text(
                          'Unlock Coach Ratings & Review',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Search Bar matching screenshot exactly
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 8.0,
              ),
              child: Row(
                children: [
                  InkWell(
                    onTap: () => _scaffoldKey.currentState?.openDrawer(),
                    borderRadius: BorderRadius.circular(20),
                    child: const Padding(
                      padding: EdgeInsets.all(4.0),
                      child: Icon(Icons.menu, size: 28, color: Colors.black87),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      height: 42,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: const Color(0xFF22284F),
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16.0,
                              ),
                              child: Theme(
                                data: Theme.of(context).copyWith(
                                  inputDecorationTheme: const InputDecorationTheme(
                                    filled: false,
                                    fillColor: Colors.transparent,
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    disabledBorder: InputBorder.none,
                                    errorBorder: InputBorder.none,
                                    focusedErrorBorder: InputBorder.none,
                                  ),
                                ),
                                child: TextField(
                                  controller: _searchController,
                                  onChanged: (val) {
                                    setState(() => _searchQuery = val.trim());
                                  },
                                  decoration: const InputDecoration(
                                    hintText: 'Search Here',
                                    hintStyle: TextStyle(
                                      color: Colors.grey,
                                      fontSize: 13,
                                    ),
                                    filled: false,
                                    fillColor: Colors.transparent,
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    contentPadding: EdgeInsets.only(bottom: 10),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Container(
                            width: 42,
                            height: 42,
                            decoration: const BoxDecoration(
                              color: Color(0xFF22284F),
                            ),
                            child: const Center(
                              child: Icon(
                                Icons.search,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // if (allCoachesAsync.hasError && allApiCoaches.isEmpty)
            //   Container(
            //     margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            //     padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            //     decoration: BoxDecoration(
            //       color: Colors.red.shade50,
            //       borderRadius: BorderRadius.circular(8),
            //       border: Border.all(color: Colors.red.shade200),
            //     ),
            //     child: Row(
            //       children: [
            //         const Icon(Icons.error_outline, size: 18, color: Colors.red),
            //         const SizedBox(width: 8),
            //         Expanded(
            //           child: Text(
            //             'Failed to load all coaches: ${allCoachesAsync.error}',
            //             style: const TextStyle(fontSize: 12, color: Colors.red),
            //             maxLines: 2,
            //             overflow: TextOverflow.ellipsis,
            //           ),
            //         ),
            //         IconButton(
            //           icon: const Icon(Icons.refresh, size: 18, color: Colors.red),
            //           onPressed: () {
            //             return ref.refresh(allCoachesProvider);
            //           },
            //         ),
            //       ],
            //     ),
            //   ),

            // Coach Cards List using CommonCoachCard
            Expanded(
              child: showShimmer
                  ? _buildShimmerList()
                  : RefreshIndicator(
                      onRefresh: () async {
                        ref.invalidate(subscriptionsProvider);
                        ref.invalidate(allCoachesProvider);
                        if (widget.clubId != null) {
                          ref.invalidate(clubDetailProvider(widget.clubId!));
                        }
                        await Future.wait([
                          ref.read(subscriptionsProvider.future),
                          ref.read(allCoachesProvider.future),
                          if (widget.clubId != null)
                            ref.read(clubDetailProvider(widget.clubId!).future),
                        ]);
                      },
                      child: coachesList.isEmpty
                          ? ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: [
                                SizedBox(
                                  height:
                                      MediaQuery.of(context).size.height * 0.4,
                                  child: Center(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.sports,
                                          size: 48,
                                          color: Colors.grey.shade400,
                                        ),
                                        const SizedBox(height: 12),
                                        const Text(
                                          'No coaches found',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF1E293B),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: 24, top: 4),
                      itemCount: coachesList.length,
                      itemBuilder: (context, index) {
                        final coach = coachesList[index];
                        // final bool isBlocked =
                        //     _blockedOverrides[coach.id] ?? coach.isBlocked;

                        return CommonCoachCard(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          coachName: coach.name,
                          avatarUrl: coach.avatarUrl,
                          isBlocked: coach.isBlocked,
                          isBlockEnabled: false,
                          onBlockToggled: isClubOwner ? () {} : null,
                          // onBlockToggled: isClubOwner
                          //     ? () async {
                          //         if (!isBlocked) {
                          //           final note = await _showBlockNoteDialog(context);
                          //           if (note == null) return;
                          //           setState(() {
                          //             _blockedOverrides[coach.id] = true;
                          //           });
                          //           if (context.mounted) {
                          //             ScaffoldMessenger.of(context)
                          //               ..hideCurrentSnackBar()
                          //               ..showSnackBar(
                          //                 SnackBar(
                          //                   content: Text(
                          //                     '${coach.name} has been blocked',
                          //                   ),
                          //                   backgroundColor: AppTheme.error,
                          //                   behavior: SnackBarBehavior.floating,
                          //                   duration: const Duration(seconds: 2),
                          //                 ),
                          //               );
                          //           }
                          //         } else {
                          //           final note = await _showUnblockNoteDialog(
                          //             context,
                          //           );
                          //           if (note == null) return;
                          //           setState(() {
                          //             _blockedOverrides[coach.id] = false;
                          //           });
                          //           if (context.mounted) {
                          //             ScaffoldMessenger.of(context)
                          //               ..hideCurrentSnackBar()
                          //               ..showSnackBar(
                          //                 SnackBar(
                          //                   content: Text(
                          //                     '${coach.name} has been unblocked',
                          //                   ),
                          //                   backgroundColor: AppTheme.success,
                          //                   behavior: SnackBarBehavior.floating,
                          //                   duration: const Duration(seconds: 2),
                          //                 ),
                          //               );
                          //           }
                          //         }
                          //       }
                          //     : null,
                          genderPrefer: coach.genderPrefer,
                          specialization: coach.specialization,
                          experience: coach.experience,
                          certification: coach.certification,
                          linkifyCertification: true,
                          onCertificationTap: () => showCertificatePreviewDialog(
                            context,
                            coachName: coach.name,
                            certificationName: coach.certification,
                            certificationUrl: coach.certificateUrl,
                          ),
                          language: coach.language,
                          availability: coach.availability,
                          rating: coach.rating,
                          reviews: coach.reviews,
                          canShowRating: hasCoachRatings,
                          distance: coach.distance,
                          hourlyRate: coach.hourlyRate,
                        );
                      },
                    ),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

// class _CoachNoteDialog extends StatefulWidget {
//   final String title;
//   final String hintText;
//   final String actionButtonText;
//   final Color actionButtonColor;
//   final Color actionShadowColor;
//
//   const _CoachNoteDialog({
//     super.key,
//     required this.title,
//     required this.hintText,
//     required this.actionButtonText,
//     required this.actionButtonColor,
//     required this.actionShadowColor,
//   });
//
//   @override
//   State<_CoachNoteDialog> createState() => _CoachNoteDialogState();
// }
//
// class _CoachNoteDialogState extends State<_CoachNoteDialog> {
//   String _note = '';
//
//   @override
//   Widget build(BuildContext context) {
//     return Dialog(
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(12),
//       ),
//       backgroundColor: Colors.transparent,
//       elevation: 0,
//       insetPadding: const EdgeInsets.symmetric(horizontal: 24),
//       child: Container(
//         width: double.infinity,
//         constraints: const BoxConstraints(maxWidth: 400),
//         padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
//         decoration: BoxDecoration(
//           gradient: AppTheme.onboardingCardGradient,
//           borderRadius: BorderRadius.circular(12),
//           border: Border.all(
//             color: Colors.white.withValues(alpha: 0.6),
//             width: 1.5,
//           ),
//           boxShadow: [
//             BoxShadow(
//               color: Colors.black.withValues(alpha: 0.16),
//               blurRadius: 16,
//               offset: const Offset(0, 8),
//             ),
//           ],
//         ),
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Text(
//               widget.title,
//               style: const TextStyle(
//                 fontSize: 20,
//                 fontWeight: FontWeight.bold,
//                 color: Color(0xFF1E293B),
//               ),
//             ),
//             const SizedBox(height: 20),
//             Container(
//               width: double.infinity,
//               padding: const EdgeInsets.symmetric(
//                 horizontal: 12,
//                 vertical: 4,
//               ),
//               decoration: BoxDecoration(
//                 color: Colors.white.withValues(alpha: 0.6),
//                 border: Border.all(
//                   color: Colors.black.withValues(alpha: 0.08),
//                   width: 1,
//                 ),
//                 borderRadius: BorderRadius.circular(8),
//               ),
//               child: TextField(
//                 onChanged: (val) => _note = val,
//                 decoration: InputDecoration(
//                   hintText: widget.hintText,
//                   hintStyle: TextStyle(
//                     fontSize: 14,
//                     color: const Color(0xFF1E293B).withValues(alpha: 0.5),
//                   ),
//                   border: InputBorder.none,
//                   enabledBorder: InputBorder.none,
//                   focusedBorder: InputBorder.none,
//                   filled: false,
//                 ),
//                 maxLines: 3,
//                 style: const TextStyle(
//                   fontSize: 14,
//                   color: Color(0xFF1E293B),
//                   fontWeight: FontWeight.w500,
//                 ),
//               ),
//             ),
//             const SizedBox(height: 24),
//             Row(
//               mainAxisAlignment: MainAxisAlignment.center,
//               children: [
//                 SizedBox(
//                   height: 44,
//                   child: TextButton(
//                     onPressed: () => Navigator.pop(context),
//                     style: TextButton.styleFrom(
//                       foregroundColor: const Color(0xFF475569),
//                       padding: const EdgeInsets.symmetric(horizontal: 24),
//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(24),
//                       ),
//                     ),
//                     child: const Text(
//                       'Cancel',
//                       style: TextStyle(
//                         fontWeight: FontWeight.w700,
//                         fontSize: 15,
//                       ),
//                     ),
//                   ),
//                 ),
//                 const SizedBox(width: 16),
//                 SizedBox(
//                   height: 44,
//                   child: ElevatedButton(
//                     onPressed: () => Navigator.pop(context, _note),
//                     style: ElevatedButton.styleFrom(
//                       backgroundColor: widget.actionButtonColor,
//                       foregroundColor: Colors.white,
//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(24),
//                       ),
//                       padding: const EdgeInsets.symmetric(horizontal: 32),
//                       elevation: 4,
//                       shadowColor: widget.actionShadowColor,
//                     ),
//                     child: Text(
//                       widget.actionButtonText,
//                       style: const TextStyle(
//                         fontWeight: FontWeight.w800,
//                         fontSize: 15,
//                       ),
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }

