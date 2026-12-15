import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/core/config/api_config.dart';
import 'package:smart_sports/core/images/images.dart';
import 'package:smart_sports/role_specific/for_all/users/models/common_user_subscription_model.dart';
import 'package:smart_sports/shared/widgets/service_icon_widget.dart';

class ConfigurableServiceSubscriptionCard extends StatelessWidget {
  final SubscriptionItemModel item;
  final bool isPaid;
  final Color? cardColor;
  final bool? isSelected;
  final VoidCallback? onToggle;

  const ConfigurableServiceSubscriptionCard({
    super.key,
    required this.item,
    required this.isPaid,
    this.cardColor,
    this.isSelected,
    this.onToggle,
  });

  String _getImageUrl() {
    if (item.imageUrl != null && item.imageUrl!.isNotEmpty) {
      return item.imageUrl!;
    }
    if (item.iconName.isNotEmpty) {
      if (item.iconName.startsWith('http')) {
        return item.iconName;
      }
      return '${ApiConfig.baseUrl}/images/${item.iconName}';
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = _getImageUrl();
    final description = (item.description2 != null && item.description2!.trim().isNotEmpty)
        ? item.description2!
        : (item.description1 ?? '');
    final isChecked = isSelected ?? (isPaid || item.isPaid);
    final isBranch = item.nameSlug.toLowerCase().contains('branch') ||
        item.name.toLowerCase().contains('branch');
    final displayCount = item.itemCount ?? item.configuredItems.length;
    final hasConfiguredItems = isBranch && item.configuredItems.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Checkbox
          GestureDetector(
            onTap: onToggle,
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: 20,
              height: 20,
              margin: const EdgeInsets.only(top: 12, right: 6),
              decoration: BoxDecoration(
                color: isChecked ? const Color(0xFF223048) : Colors.white,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: isChecked
                      ? const Color(0xFF223048)
                      : Colors.grey.shade400,
                  width: 1.5,
                ),
              ),
              child: isChecked
                  ? const Icon(Icons.check, size: 14, color: Colors.white)
                  : null,
            ),
          ),

          // Main Card Body Container
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(
                color: cardColor ?? const Color(0xFFEFF5FA),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white, width: 1),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.16),
                    blurRadius: 5,
                    spreadRadius: 1,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title Row with Icon & Count Pill
                  Row(
                    children: [
                      _buildServiceIconWidget(item.name, imageUrl),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _formatServiceName(item.name),
                          style: GoogleFonts.montserrat(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF1E2838),
                          ),
                        ),
                      ),
                      if (displayCount > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCEAF5),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFFC0D7EA)),
                          ),
                          child: Text(
                            '$displayCount',
                            style: GoogleFonts.montserrat(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF1E2838),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),

                  // Description Text in Red/Coral
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      description.replaceAll('PRiority', 'Priority'),
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFFEF5350),
                        height: 1.3,
                      ),
                    ),
                  ],

                  // Interactive Chips Dropdown Row + Edit Button
                  if (hasConfiguredItems) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFFCFDEE9)),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: Row(
                                      children: item.configuredItems.map((chipLabel) {
                                        return Padding(
                                          padding: const EdgeInsets.only(
                                            right: 6.0,
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius: BorderRadius.circular(
                                                14,
                                              ),
                                              border: Border.all(
                                                color: const Color(0xFFB5D0E6),
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  chipLabel,
                                                  style: GoogleFonts.montserrat(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w600,
                                                    color: const Color(
                                                      0xFF1E2838,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 8),

                  // Price Pill Box
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFCFDEE9)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${item.duration} Fee',
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1E2838),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'USD ${item.amount}',
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1E2838),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceIconWidget(String name, String imageUrl, {double size = 22}) {
    return ServiceIconWidget(
      serviceName: name,
      imageUrl: imageUrl,
      size: size,
    );
  }

  String _formatServiceName(String name) {
    final withCapitalizedRoles = name.replaceAll(
      RegExp(r'\ball\s+roles\b', caseSensitive: false),
      'All Roles',
    );
    return withCapitalizedRoles.replaceAll(
      RegExp(r'(?<!\()\bAll Roles\b(?!\))'),
      '(All Roles)',
    );
  }
}
