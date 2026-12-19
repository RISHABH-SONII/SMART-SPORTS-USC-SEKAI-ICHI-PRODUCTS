import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smart_sports/core/theme/app_theme.dart';

const Color _kBase = Color(0xFFCBE0F0);
const Color _kHighlight = Color(0xFFF0F7FF);

class CommonReferralCardShimmer extends StatelessWidget {
  const CommonReferralCardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        gradient: AppTheme.userCardGradient,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.white, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
        child: Shimmer.fromColors(
          baseColor: _kBase,
          highlightColor: _kHighlight,
          child: Column(
            children: [
              _buildRow(),
              const SizedBox(height: 10),
              _buildRow(),
              const SizedBox(height: 10),
              _buildRow(),
              const SizedBox(height: 10),
              _buildRow(),
              const SizedBox(height: 10),
              _buildRow(),
              const SizedBox(height: 10),
              _buildRow(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRow() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Container(
            height: 14,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            height: 14,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
      ],
    );
  }
}

class ReferralListShimmer extends StatelessWidget {
  final int itemCount;
  const ReferralListShimmer({super.key, this.itemCount = 4});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: 6),
      itemCount: itemCount,
      itemBuilder: (_, __) => const CommonReferralCardShimmer(),
    );
  }
}

