import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../../core/theme/app_theme.dart';
import 'countries_reach_widget.dart';
import 'most_played_sports_widget.dart';
import 'global_subscribers_widget.dart';
import 'event_tournaments_widget.dart';
import 'utilisation_widget.dart';
import 'revenue_widget.dart';
import 'corporate_health_benefits_widget.dart';

class DashboardMainWidget extends StatefulWidget {
  final Widget categorySelection;

  const DashboardMainWidget({
    super.key,
    required this.categorySelection,
  });

  @override
  State<DashboardMainWidget> createState() => _DashboardMainWidgetState();
}

class _DashboardMainWidgetState extends State<DashboardMainWidget> {
  int _selectedTabIndex = 0;
  final ScrollController _chipsScrollController = ScrollController();
  final ScrollController _outerScrollController = ScrollController();

  final List<String> _tabs = [
    'Countries Reach',
    'Most Played Sports',
    'Global Subscribers',
    'Event Tournament',
    'Utilisation',
    'Revenue',
    'Corporate Health',
    'Sponsorship',
  ];

  final List<GlobalKey> _cardKeys = List.generate(8, (_) => GlobalKey());

  @override
  void dispose() {
    _chipsScrollController.dispose();
    _outerScrollController.dispose();
    super.dispose();
  }

  void _scrollToCard(int index) {
    setState(() {
      _selectedTabIndex = index;
    });

    // Auto-scroll the chips list so the selected chip is centered
    if (_chipsScrollController.hasClients) {
      final double screenWidth = MediaQuery.of(context).size.width;
      final double targetOffset = (index * 130.0) - (screenWidth / 2) + 65.0;
      final double maxScroll = _chipsScrollController.position.maxScrollExtent;
      final double minScroll = _chipsScrollController.position.minScrollExtent;
      _chipsScrollController.animateTo(
        targetOffset.clamp(minScroll, maxScroll),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }

    void performScroll() {
      final key = _cardKeys[index];
      final cardContext = key.currentContext;
      if (cardContext != null) {
        final scrollable = Scrollable.maybeOf(cardContext);
        if (scrollable != null) {
          if (index == 0) {
            // Scroll to the very top of the dashboard so the first card and header are fully visible
            if (_outerScrollController.hasClients) {
              _outerScrollController.animateTo(
                0.0,
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeInOutCubic,
              );
            }
            scrollable.position.animateTo(
              0.0,
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeInOutCubic,
            );
          } else {
            final renderBox = cardContext.findRenderObject() as RenderBox?;
            if (renderBox != null) {
              final viewport = RenderAbstractViewport.maybeOf(renderBox);
              if (viewport != null) {
                final RevealedOffset offsetToReveal =
                    viewport.getOffsetToReveal(renderBox, 0.0);
                // Subtract pinned header height (44.0) + clean top margin (16.0)
                // so the entire card (including top border, rounded corners, and padding) is fully shown
                const double headerHeightWithMargin = 44.0 + 16.0;
                final double targetOffset =
                    (offsetToReveal.offset - headerHeightWithMargin).clamp(
                  0.0,
                  scrollable.position.maxScrollExtent,
                );
                scrollable.position.animateTo(
                  targetOffset,
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeInOutCubic,
                );
                return;
              }
            }
            final renderObject = cardContext.findRenderObject();
            if (renderObject != null) {
              scrollable.position.ensureVisible(
                renderObject,
                alignment: 0.1,
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeInOutCubic,
              );
            }
          }
        }
      }
    }

    if (_cardKeys[index].currentContext != null) {
      performScroll();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => performScroll());
    }
  }

  @override
  Widget build(BuildContext context) {
    return NestedScrollView(
      controller: _outerScrollController,
      physics: const BouncingScrollPhysics(),
      headerSliverBuilder: (BuildContext context, bool innerBoxIsScrolled) {
        return [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  widget.categorySelection,
                  const SizedBox(height: 12),
                  const Text(
                    'Dashboard',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.onboardingTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Overview Of Platform Performance And Key Merits',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.onboardingTextSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: _DashboardChipsDelegate(
              selectedIndex: _selectedTabIndex,
              child: SizedBox(
                height: 32,
                child: ListView.builder(
                  controller: _chipsScrollController,
                  scrollDirection: Axis.horizontal,
                  itemCount: _tabs.length,
                  physics: const BouncingScrollPhysics(),
                  itemBuilder: (context, index) {
                    final isSelected = _selectedTabIndex == index;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: GestureDetector(
                        onTap: () => _scrollToCard(index),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppTheme.onboardingActiveNavy
                                : AppTheme.onboardingInactiveBlue,
                            borderRadius: BorderRadius.circular(4),
                            border: isSelected
                                ? null
                                : Border.all(color: Colors.white, width: 1.5),
                          ),
                          child: Center(
                            child: Text(
                              _tabs[index],
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: isSelected ? Colors.white : Colors.black87,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ];
      },
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Column(
          children: [
            // 1. Countries Reach
            KeyedSubtree(
              key: _cardKeys[0],
              child: const CountriesReachWidget(),
            ),
            const SizedBox(height: 16),

            // 2. Most Played Sports
            KeyedSubtree(
              key: _cardKeys[1],
              child: const _DeferredCardWidget(
                delayMs: 50,
                child: MostPlayedSportsWidget(),
              ),
            ),
            const SizedBox(height: 16),

            // 3. Global Subscribers
            KeyedSubtree(
              key: _cardKeys[2],
              child: const _DeferredCardWidget(
                delayMs: 150,
                child: GlobalSubscribersWidget(),
              ),
            ),
            const SizedBox(height: 16),

            // 4. Event Tournament
            KeyedSubtree(
              key: _cardKeys[3],
              child: const _DeferredCardWidget(
                delayMs: 250,
                child: EventTournamentsWidget(),
              ),
            ),
            const SizedBox(height: 16),

            // 5. Utilisation
            KeyedSubtree(
              key: _cardKeys[4],
              child: const _DeferredCardWidget(
                delayMs: 350,
                child: UtilisationWidget(),
              ),
            ),
            const SizedBox(height: 16),

            // 6. Revenue
            KeyedSubtree(
              key: _cardKeys[5],
              child: const _DeferredCardWidget(
                delayMs: 450,
                child: RevenueWidget(),
              ),
            ),
            const SizedBox(height: 16),

            // 7. Corporate Health Benefits
            KeyedSubtree(
              key: _cardKeys[6],
              child: const _DeferredCardWidget(
                delayMs: 550,
                child: CorporateHealthBenefitsWidget(),
              ),
            ),
            const SizedBox(height: 16),

            // 8. Sponsorship
            KeyedSubtree(
              key: _cardKeys[7],
              child: Container(
                height: 220,
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: AppTheme.dashboardWidgetGradient,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Sponsorship',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.onboardingTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Sponsorship And Partnership Performance',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.onboardingTextSecondary,
                      ),
                    ),
                    const Expanded(
                      child: Center(
                        child: Text(
                          'Coming Soon',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.black54,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Generous bottom spacing so even the last cards can scroll to the very top
            SizedBox(height: MediaQuery.of(context).size.height * 0.8),
          ],
        ),
      ),
    );
  }
}

class _DeferredCardWidget extends StatefulWidget {
  final Widget child;
  final int delayMs;

  const _DeferredCardWidget({
    required this.child,
    this.delayMs = 0,
  });

  @override
  State<_DeferredCardWidget> createState() => _DeferredCardWidgetState();
}

class _DeferredCardWidgetState extends State<_DeferredCardWidget> {
  bool _shouldRender = false;

  @override
  void initState() {
    super.initState();
    if (widget.delayMs == 0) {
      _shouldRender = true;
    } else {
      Future.delayed(Duration(milliseconds: widget.delayMs), () {
        if (mounted) {
          setState(() {
            _shouldRender = true;
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_shouldRender) {
      return Container(
        height: 180,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white, width: 2),
        ),
        child: const Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    return widget.child;
  }
}

class _DashboardChipsDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final int selectedIndex;

  _DashboardChipsDelegate({
    required this.child,
    required this.selectedIndex,
  });

  @override
  double get minExtent => 44.0;

  @override
  double get maxExtent => 44.0;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: AppTheme.onboardingBackground,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: child,
    );
  }

  @override
  bool shouldRebuild(covariant _DashboardChipsDelegate oldDelegate) {
    return oldDelegate.selectedIndex != selectedIndex || oldDelegate.child != child;
  }
}
