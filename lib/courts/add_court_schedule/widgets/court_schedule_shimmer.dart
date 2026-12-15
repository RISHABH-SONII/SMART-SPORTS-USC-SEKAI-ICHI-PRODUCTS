import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Shared helpers
// ─────────────────────────────────────────────────────────────────────────────

const _kBase = Color(0xFFE2E8F0);
const _kHighlight = Color(0xFFF8FAFF);

class _Box extends StatelessWidget {
  final double? width;
  final double? height;
  final BorderRadius? radius;
  final BoxShape shape;

  const _Box({
    this.width,
    this.height,
    this.radius,
    this.shape = BoxShape.rectangle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: shape,
        borderRadius: shape == BoxShape.circle
            ? null
            : (radius ?? BorderRadius.circular(6)),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 1. Branch tabs skeleton row
// ─────────────────────────────────────────────────────────────────────────────

class BranchTabsShimmer extends StatelessWidget {
  final int tabCount;
  const BranchTabsShimmer({super.key, this.tabCount = 3});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: _kBase,
      highlightColor: _kHighlight,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        child: Row(
          children: List.generate(tabCount, (i) {
            final widths = [88.0, 72.0, 96.0];
            return Container(
              margin: const EdgeInsets.only(right: 8),
              width: widths[i % widths.length],
              height: 32,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
            );
          }),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 2. Sport tabs skeleton (inside the light-blue rounded card)
// ─────────────────────────────────────────────────────────────────────────────

class SportTabsShimmer extends StatelessWidget {
  final int tabCount;
  const SportTabsShimmer({super.key, this.tabCount = 4});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: _kBase,
      highlightColor: _kHighlight,
      child: Row(
        children: List.generate(tabCount, (i) {
          return Expanded(
            child: Container(
              margin: EdgeInsets.only(right: i < tabCount - 1 ? 6 : 0),
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 3. Court schedule header skeleton ("Court Schedule" label + Add Court button)
// ─────────────────────────────────────────────────────────────────────────────

class CourtScheduleHeaderShimmer extends StatelessWidget {
  const CourtScheduleHeaderShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: _kBase,
      highlightColor: _kHighlight,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Label placeholder
          _Box(width: 130, height: 16, radius: BorderRadius.circular(6)),
          // "Add Court" button placeholder
          _Box(width: 100, height: 32, radius: BorderRadius.circular(20)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 4. Court card skeleton (mirrors CourtCard layout)
// ─────────────────────────────────────────────────────────────────────────────

class CourtScheduleShimmer extends StatelessWidget {
  /// Number of court-card skeletons to show. Defaults to 2.
  final int cardCount;

  const CourtScheduleShimmer({super.key, this.cardCount = 2});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(cardCount, (i) => _CourtCardSkeleton(index: i)),
    );
  }
}

class _CourtCardSkeleton extends StatelessWidget {
  final int index;
  const _CourtCardSkeleton({required this.index});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE4E8EF), width: 1.5),
      ),
      child: Shimmer.fromColors(
        baseColor: _kBase,
        highlightColor: _kHighlight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Court header placeholder ───────────────────────
            Container(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
              decoration: const BoxDecoration(
                color: Color(0xFFF8FAFC),
                borderRadius: BorderRadius.vertical(top: Radius.circular(19)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Court tab nubs
                  Row(
                    children: List.generate(3, (t) {
                      return Container(
                        margin: const EdgeInsets.only(right: 8),
                        width: t == 0 ? 68 : 52,
                        height: 26,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 12),
                  // Court name
                  Container(
                    width: 120,
                    height: 13,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: 80,
                    height: 10,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ],
              ),
            ),
  
            // ── Body ────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Info pill row
                  Row(
                    children: List.generate(3, (i) {
                      return Container(
                        margin: const EdgeInsets.only(right: 8),
                        width: i == 0 ? 90 : 70,
                        height: 26,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(30),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 14),
  
                  // Schedule rows
                  ...List.generate(2, (_) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _ScheduleRowSkeleton(),
                    );
                  }),
  
                  const SizedBox(height: 4),
  
                  // "Add schedule" placeholder button
                  Container(
                    width: 140,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Schedule row skeleton (inside court card)
// ─────────────────────────────────────────────────────────────────────────────

class _ScheduleRowSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          // Day pill
          Container(
            width: 48,
            height: 20,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(width: 10),
          // From time
          Container(
            width: 76,
            height: 14,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          // Arrow circle
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: _CircleSkeleton(size: 26),
          ),
          // To time
          Container(
            width: 76,
            height: 14,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const Spacer(),
          // Delete icon
          _CircleSkeleton(size: 30),
        ],
      ),
    );
  }
}

class _CircleSkeleton extends StatelessWidget {
  final double size;
  const _CircleSkeleton({required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 5. Full-page shimmer — used when branchSportsAsync is loading
//    Shows: branch tabs + sport-tabs card + court card skeletons
// ─────────────────────────────────────────────────────────────────────────────

class FullCourtScheduleShimmer extends StatelessWidget {
  final int cardCount;
  const FullCourtScheduleShimmer({super.key, this.cardCount = 2});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Branch tab pills ─────────────────────────────────────────
        const BranchTabsShimmer(tabCount: 3),
        const SizedBox(height: 16),

        // ── Sport-tabs card container ────────────────────────────────
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Sport tab pills row
              const SportTabsShimmer(tabCount: 4),
              const SizedBox(height: 20),

              // Court schedule header
              const CourtScheduleHeaderShimmer(),
              const SizedBox(height: 14),

              // Court card skeletons
              CourtScheduleShimmer(cardCount: cardCount),
            ],
          ),
        ),
      ],
    );
  }
}
