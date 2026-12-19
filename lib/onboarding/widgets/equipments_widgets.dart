import 'package:flutter/material.dart';
import 'package:smart_sports/core/theme/app_theme.dart';

class EquipmentsWidgets extends StatelessWidget {
  final Set<String> likedItems;
  final bool isExpanded;

  const EquipmentsWidgets({
    super.key,
    required this.likedItems,
    this.isExpanded = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 210,
      child: ListView(
        padding: EdgeInsets.zero,
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        children: [
          _buildSaleCard(id: 'sale_1', title: 'Tennis Racket\n3.4', price: '\$108'),
          const SizedBox(width: 16),
          _buildSaleCard(id: 'sale_2', title: 'Adidas Cross It\nTeam Light 3.4', price: '\$108'),
          const SizedBox(width: 16),
          _buildSaleCard(id: 'sale_3', title: 'Bullpadel Bel\n24 White & G', price: '\$108'),
          if (isExpanded) ...[
            const SizedBox(width: 16),
            _buildSaleCard(id: 'sale_4', title: 'Pro Ball Cart\nCapacity 150', price: '\$65'),
            const SizedBox(width: 16),
            _buildSaleCard(id: 'sale_5', title: 'Precision Net\nPortable', price: '\$140'),
            const SizedBox(width: 16),
            _buildSaleCard(id: 'sale_6', title: 'Court Shoes\nSpeed Edition', price: '\$89'),
          ],
        ],
      ),
    );
  }

  Widget _buildSaleCard({required String id, required String title, required String price}) {
    final isLiked = likedItems.contains(id);
    return Padding(
      padding: const EdgeInsets.all(4.0),
      child: Container(
        width: 140,
        decoration: BoxDecoration(
          gradient: AppTheme.onboardingCardGradient,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white, width: 1.5),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Padding(
          padding: const EdgeInsets.all(10.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product image with White Background Container and Heart Overlay
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.asset('assets/images/pngtree-a-large-cricket-stadium-green-field-empty-picture-image_15985507.jpg', height: 110, width: double.infinity, fit: BoxFit.cover),
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: GestureDetector(
                      onTap: () {
                        // Empty toggle as requested
                      },
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.transparent,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                          color: isLiked ? Colors.red : Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black, height: 1.2),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const Spacer(),
              Text(
                price,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
