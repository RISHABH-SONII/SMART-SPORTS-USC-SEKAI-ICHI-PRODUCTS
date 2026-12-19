import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smart_sports/core/theme/app_theme.dart';

const Color _kBase = Color(0xFFCBE0F0);
const Color _kHighlight = Color(0xFFF0F7FF);

class CommonSupportTicketCardShimmer extends StatelessWidget {
  const CommonSupportTicketCardShimmer({super.key});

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
        padding: const EdgeInsets.symmetric(
          horizontal: 16.0,
          vertical: 16.0,
        ),
        child: Shimmer.fromColors(
          baseColor: _kBase,
          highlightColor: _kHighlight,
          child: Column(
            children: [
              // Row 1: Title
              _buildRow(labelWidth: 70, valueWidth: 130),
              const SizedBox(height: 12),

              // Row 2: Category
              _buildRow(labelWidth: 90, valueWidth: 100),
              const SizedBox(height: 12),

              // Row 3: Description
              _buildRow(labelWidth: 100, valueWidth: 150),
              const SizedBox(height: 12),

              // Row 4: Complaint From
              _buildRow(labelWidth: 120, valueWidth: 110),
              const SizedBox(height: 12),

              // Row 5: Date
              _buildRow(labelWidth: 60, valueWidth: 90),
              const SizedBox(height: 12),

              // Row 6: Status Button
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    flex: 1,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          height: 16,
                          width: 60,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 1,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          height: 30,
                          width: 85,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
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
      ),
    );
  }

  Widget _buildRow({required double labelWidth, required double valueWidth}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 1,
          child: Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                height: 16,
                width: labelWidth,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ),
        Expanded(
          flex: 1,
          child: Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                height: 16,
                width: valueWidth,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class SupportTicketListShimmer extends StatelessWidget {
  final int itemCount;
  const SupportTicketListShimmer({super.key, this.itemCount = 4});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: 6),
      itemCount: itemCount,
      itemBuilder: (context, index) => const CommonSupportTicketCardShimmer(),
    );
  }
}
