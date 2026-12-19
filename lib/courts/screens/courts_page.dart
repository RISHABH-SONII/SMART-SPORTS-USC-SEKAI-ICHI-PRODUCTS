import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/clubs/providers/clubs_provider.dart';
import 'package:smart_sports/core/constants/app_strings.dart';
import 'package:smart_sports/core/utils/auth_utils.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/shared/navigation/role_navigation_manager.dart';
import 'package:smart_sports/shared/widgets/role_sidebar.dart';
import 'package:smart_sports/shared/widgets/slider_map.dart';

import '../../common/models/club_item.dart';
import '../add_court_schedule/screens/add_court_schedule_screen.dart';
import 'courts_list_page.dart';

class ClubCourtsPage extends ConsumerStatefulWidget {
  const ClubCourtsPage({super.key});

  @override
  ConsumerState<ClubCourtsPage> createState() => _ClubCourtsPageState();
}

class _ClubCourtsPageState extends ConsumerState<ClubCourtsPage> {
  int _selectedTab = 0;
  String _searchQuery = '';
  int _entriesLimit = 0;
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      setState(() => _searchQuery = value.trim().toLowerCase());
    });
  }

  List<ClubItem> _filterClubs(List<ClubItem> clubs) {
    var result = clubs.where((club) {
      if (_searchQuery.isEmpty) return true;
      final name = club.clubName.toLowerCase();
      final location = club.location.toLowerCase();
      final sports = club.sportsNames.join(' ').toLowerCase();
      return name.contains(_searchQuery) ||
          location.contains(_searchQuery) ||
          sports.contains(_searchQuery);
    }).toList();

    if (_entriesLimit > 0 && result.length > _entriesLimit) {
      result = result.take(_entriesLimit).toList();
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final clubsAsync = ref.watch(clubsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        title: const Text(AppStrings.myCourts),
        foregroundColor: Colors.white,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF202834), Color(0xFF15393A), Color(0xFF287A4B)],
            ),
          ),
        ),
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        actions: [
          IconButton(
            onPressed: _handleAddCourt,
            icon: const Icon(Icons.add),
            tooltip: 'Add Court',
          ),
        ],
      ),
      drawer: Drawer(
        elevation: 0,
        child: SafeArea(
          child: RoleSidebar(
            role: UserRole.club,
            selectedIndex: 3,
            edgeToEdge: true,
            onSelectIndex: (i) =>
                RoleNavigationManager.navigateToScreen(context, UserRole.club, i),
            onProfileTap: () => RoleNavigationManager.navigateToProfile(
              context,
              UserRole.club,
            ),
            onSignOut: () => AuthUtils.handleLogoutFromContext(context),
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(clubsProvider),
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            // ── Search + Entries ──
            SliverToBoxAdapter(
              child: _CourtsSearchHeader(
                searchController: _searchController,
                onSearchChanged: _onSearchChanged,
                selectedEntries: _entriesLimit,
                onEntriesChanged: (v) => setState(() => _entriesLimit = v),
              ),
            ),

            // ── Tab switch ──
            SliverToBoxAdapter(
              child: _CourtsTabSwitch(
                selectedTab: _selectedTab,
                onTabChanged: (i) => setState(() => _selectedTab = i),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 8)),

            // ── Map (onboarding style) ──
            const SliverToBoxAdapter(child: SliderMap()),
            const SliverToBoxAdapter(child: SizedBox(height: 8)),

            // ── Club / Court listing ──
            clubsAsync.when(
              data: (clubs) {
                final filtered = _filterClubs(clubs);
                if (filtered.isEmpty) {
                  return const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Text(
                        'No courts found',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  );
                }
                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                  sliver: SliverList.separated(
                    itemCount: filtered.length + 1,
                    separatorBuilder: (_, i) =>
                        i == 0 ? const SizedBox(height: 12) : const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return _SectionTitle(
                          title: 'Court Listings',
                          subtitle: '${filtered.length} clubs found',
                        );
                      }
                      final club = filtered[index - 1];
                      return _CourtClubCard(
                        club: club,
                        onTap: () => Navigator.of(
                          context,
                        ).push(MaterialPageRoute(builder: (_) => CourtsListPage())),
                      );
                    },
                  ),
                );
              },
              loading: () => const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: Text('Error: $e')),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _handleAddCourt,
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text(AppStrings.addEditCourt, style: TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF287A4B),
        foregroundColor: Colors.white,
      ),
    );
  }

  void _handleAddCourt() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const AddCourtScheduleScreen()));
  }
}

// ── Search Header ─────────────────────────────────────────────────────────────

class _CourtsSearchHeader extends StatelessWidget {
  const _CourtsSearchHeader({
    required this.searchController,
    required this.onSearchChanged,
    required this.selectedEntries,
    required this.onEntriesChanged,
  });

  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final int selectedEntries;
  final ValueChanged<int> onEntriesChanged;

  static const _entryOptions = [0, 10, 25, 50, 100];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFBFDBFE), width: 1.5),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: searchController,
                    onChanged: onSearchChanged,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: AppStrings.searchHere,
                      hintStyle: TextStyle(color: Colors.grey.shade500),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 13,
                      ),
                      isDense: true,
                    ),
                  ),
                ),
                Container(
                  decoration: const BoxDecoration(
                    color: Color(0xFF374151),
                    borderRadius: BorderRadius.only(
                      topRight: Radius.circular(30),
                      bottomRight: Radius.circular(30),
                    ),
                  ),
                  padding: const EdgeInsets.all(13),
                  child: const Icon(Icons.search, color: Colors.white, size: 20),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Text(
                AppStrings.show,
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade400),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: selectedEntries,
                    isDense: true,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: Colors.black87,
                    ),
                    icon: const Icon(Icons.keyboard_arrow_down, size: 18),
                    items: _entryOptions.map((n) {
                      return DropdownMenuItem<int>(
                        value: n,
                        child: Text(n == 0 ? AppStrings.all : '$n'),
                      );
                    }).toList(),
                    onChanged: (v) {
                      if (v != null) onEntriesChanged(v);
                    },
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                AppStrings.entries,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Tab Switch ────────────────────────────────────────────────────────────────

class _CourtsTabSwitch extends StatelessWidget {
  const _CourtsTabSwitch({required this.selectedTab, required this.onTabChanged});

  final int selectedTab;
  final ValueChanged<int> onTabChanged;

  static const _gradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFF202834), Color(0xFF15393A), Color(0xFF287A4B)],
    stops: [0.0, 0.45, 1.0],
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF2F6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(children: [_tab('All Courts', 0), _tab('My Courts', 1)]),
    );
  }

  Widget _tab(String title, int index) {
    final isSelected = selectedTab == index;
    return Expanded(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          gradient: isSelected ? _gradient : null,
          borderRadius: BorderRadius.circular(13),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.14),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => onTabChanged(index),
            borderRadius: BorderRadius.circular(13),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: isSelected ? Colors.white : const Color(0xFF4B5563),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Section Title ─────────────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1F2937),
            ),
          ),
        ),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Color(0xFF6B7280),
          ),
        ),
      ],
    );
  }
}

// ── Court Club Card ───────────────────────────────────────────────────────────

class _CourtClubCard extends StatelessWidget {
  const _CourtClubCard({required this.club, required this.onTap});

  final ClubItem club;
  final VoidCallback onTap;

  static const _dark = Color(0xFF374151);
  static const _chipBg = Color(0xFFEFF6FF);
  static const _chipBorder = Color(0xFFBFDBFE);
  static const _chipText = Color(0xFF1E40AF);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Image ──
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
              child: SizedBox(
                height: 160,
                width: double.infinity,
                child: club.imageUrl.isNotEmpty
                    ? Image.network(
                        club.imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Image.asset(
                          'assets/images/club_dummy.jpg',
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: 160,
                        ),
                      )
                    : Image.asset(
                        'assets/images/club_dummy.jpg',
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: 160,
                      ),
              ),
            ),

            // ── Details ──
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name row
                  Text(
                    club.clubName,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),

                  // Location chip
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _chipBg,
                      border: Border.all(color: _chipBorder, width: 1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      club.location,
                      style: const TextStyle(
                        color: _chipText,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Sports chips
                  if (club.sportsNames.isNotEmpty) ...[
                    const Text(
                      'AVAILABLE SPORTS',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: club.sportsNames.take(3).map((s) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _chipBg,
                            border: Border.all(color: _chipBorder, width: 1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            s,
                            style: const TextStyle(
                              color: _chipText,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                  ],

                  // Stats row
                  Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                club.rating.toStringAsFixed(1),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 22,
                                  color: Colors.black87,
                                ),
                              ),
                              if (club.totalReviews > 0) ...[
                                const SizedBox(width: 4),
                                Text(
                                  '(${club.totalReviews})',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          Row(
                            children: List.generate(5, (i) {
                              final r = club.rating;
                              if (r >= i + 1) {
                                return const Icon(Icons.star, size: 14, color: Colors.amber);
                              } else if (r > i) {
                                return const Icon(Icons.star_half, size: 14, color: Colors.amber);
                              } else {
                                return Icon(Icons.star_border, size: 14, color: Colors.grey.shade400);
                              }
                            }),
                          ),
                        ],
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Wrap(
                          spacing: 6,
                          alignment: WrapAlignment.end,
                          children: [
                            _statChip('COURTS', '${club.courts}'),
                            _statChip('BRANCHES', '${club.branches}'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ── Actions ──
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                ),
              ),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _actionBtn(Icons.sports_tennis, 'View Courts', onTap),
                  _actionBtn(Icons.add, 'Add Court', () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AddCourtScheduleScreen()),
                    );
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statChip(String label, String value) {
    return IntrinsicWidth(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: const TextStyle(fontSize: 9, color: Colors.grey)),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionBtn(IconData icon, String label, VoidCallback onTap) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 14),
      label: Text(
        label,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: _dark,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        elevation: 0,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}
