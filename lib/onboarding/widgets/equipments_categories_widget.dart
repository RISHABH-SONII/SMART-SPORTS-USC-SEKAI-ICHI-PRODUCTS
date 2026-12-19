import 'package:flutter/material.dart';
import 'package:smart_sports/core/theme/app_theme.dart';

class EquipmentsCategoriesWidget extends StatefulWidget {
  final Set<String> likedItems;

  const EquipmentsCategoriesWidget({super.key, required this.likedItems});

  @override
  State<EquipmentsCategoriesWidget> createState() =>
      _EquipmentsCategoriesWidgetState();
}

class _EquipmentsCategoriesWidgetState
    extends State<EquipmentsCategoriesWidget> {
  int _selectedCategoryIndex = 0;

  final List<Map<String, dynamic>> _categories = [
    {'name': 'Shoes', 'image': 'assets/images/shoes_icon.png'},
    {'name': 'Rackets', 'image': 'assets/images/bedminton_icon.png'},
    {'name': 'Balls', 'image': 'assets/images/balls_icon.png'},
    {'name': 'Bags', 'image': 'assets/images/bags_icon.png'},
    {'name': 'Dumbbells', 'image': 'assets/images/dumbells_icon.png'},
  ];

  final Map<int, List<Map<String, String>>> _categoryItems = {
    0: [
      {
        'id': 'cat_shoes_1',
        'title': 'Bullpadel Beker\n24 White & Grey',
        'price': '\$108',
      },
      {
        'id': 'cat_shoes_2',
        'title': 'Bullpadel Beker\n24 White & Grey',
        'price': '\$108',
      },
      {
        'id': 'cat_shoes_3',
        'title': 'Bullpadel Beker\n24 White & Grey',
        'price': '\$108',
      },
    ],
    1: [
      {'id': 'cat_rac_1', 'title': 'Tennis Racket\n3.4', 'price': '\$108'},
      {
        'id': 'cat_rac_2',
        'title': 'Adidas Cross It\nTeam Light 3.4',
        'price': '\$108',
      },
    ],
    2: [
      {
        'id': 'cat_ball_1',
        'title': 'Pro Ball Cart\nCapacity 150',
        'price': '\$65',
      },
    ],
    3: [
      {'id': 'cat_bag_1', 'title': 'Sports Duffel Bag\nLarge', 'price': '\$45'},
    ],
    4: [
      {
        'id': 'cat_dumb_1',
        'title': 'Hex Dumbbells\n10kg Pair',
        'price': '\$75',
      },
    ],
  };

  @override
  Widget build(BuildContext context) {
    final currentItems = _categoryItems[_selectedCategoryIndex] ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Categories Horizontal List
        SizedBox(
          height: 70,
          child: ListView.builder(
            padding: EdgeInsets.zero,
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: _categories.length,
            itemBuilder: (context, index) {
              final isSelected = _selectedCategoryIndex == index;
              return Padding(
                padding: const EdgeInsets.only(right: 12.0),
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedCategoryIndex = index;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      color: isSelected ? AppTheme.onboardingActiveNavy : null,
                      gradient: isSelected
                          ? null
                          : AppTheme.onboardingCardGradient,
                      borderRadius: BorderRadius.circular(16),
                      border: isSelected
                          ? null
                          : Border.all(color: Colors.white, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isSelected ? 0.2 : 0.05,
                          ),
                          blurRadius: isSelected ? 12 : 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Image.asset(
                          _categories[index]['image'] as String,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),

        // Selected Category Items Horizontal List
        SizedBox(
          height: 210,
          child: ListView.builder(
            padding: EdgeInsets.zero,
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: currentItems.length,
            itemBuilder: (context, index) {
              final item = currentItems[index];
              return _buildCategoryItemCard(
                id: item['id']!,
                title: item['title']!,
                price: item['price']!,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryItemCard({
    required String id,
    required String title,
    required String price,
  }) {
    final isLiked = widget.likedItems.contains(id);
    return Padding(
      padding: const EdgeInsets.only(right: 16.0),
      child: Container(
        width: 140,
        decoration: BoxDecoration(
          gradient: AppTheme.onboardingCardGradient,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(10.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product image with White Background Container and Heart Overlay
              Stack(
                children: [
                  Container(
                    height: 110,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.asset(
                        'assets/images/shoes_categories.jpg',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: GestureDetector(
                      onTap: () {
                        // For static mockup, we don't need complex toggle here unless using provider
                      },
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.transparent,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isLiked
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: isLiked ? Colors.red : const Color(0xFFD3D3D3),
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
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                  height: 1.2,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const Spacer(),
              Text(
                price,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
