import 'package:flutter/material.dart';
import 'package:smart_sports/courts/add_court_schedule/widgets/pro_card.dart';

import 'court_schedule_colors.dart';
import 'court_schedule_common_widgets.dart';

class OffersSection extends StatelessWidget {
  const OffersSection({super.key, required this.offers, required this.onChanged});

  final List<Map<String, dynamic>> offers;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    if (offers.isEmpty) {
      return ProCard(
        title: 'Offers',
        icon: Icons.local_offer_rounded,
        usePrimaryGradient: true,
        child: const Text(
          'No offers available',
          style: TextStyle(
            color: CourtScheduleColors.greyText,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }

    return ProCard(
      title: 'Offers',
      icon: Icons.local_offer_rounded,
      usePrimaryGradient: true,
      child: Column(
        children: offers.asMap().entries.map((entry) {
          final offer = entry.value;

          final roles = _getRoles(offer['applicable_to_role']);

          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(14),
            decoration: CourtScheduleCommon.innerBoxDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  initialValue: offer['type']?.toString() ?? '',
                  decoration: CourtScheduleCommon.inputDecoration('Offer Type'),
                  onChanged: (v) {
                    offer['type'] = v;
                    onChanged();
                  },
                ),

                const SizedBox(height: 10),

                Wrap(
                  spacing: 8,
                  children: ['Member', 'Coach'].map((role) {
                    final isSelected = roles.contains(role);

                    return FilterChip(
                      label: Text(role),
                      selected: isSelected,
                      selectedColor: CourtScheduleColors.primaryBlue.withOpacity(0.2),
                      onSelected: (selected) {
                        if (selected) {
                          roles.add(role);
                        } else {
                          roles.remove(role);
                        }

                        offer['applicable_to_role'] = roles;
                        onChanged();
                      },
                    );
                  }).toList(),
                ),

                const SizedBox(height: 10),

                TextFormField(
                  initialValue: offer['inclusions']?.toString() ?? '',
                  maxLines: 2,
                  decoration: CourtScheduleCommon.inputDecoration('Inclusions'),
                  onChanged: (v) {
                    offer['inclusions'] = v;
                    onChanged();
                  },
                ),

                const SizedBox(height: 12),

                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 3,
                  children: [
                    _PriceField(
                      label: 'Per Booking',
                      offer: offer,
                      fieldKey: 'per_booking_amt',
                      onChanged: onChanged,
                    ),
                    _PriceField(
                      label: 'Per Day',
                      offer: offer,
                      fieldKey: 'per_day_amt',
                      onChanged: onChanged,
                    ),
                    _PriceField(
                      label: 'Per Week',
                      offer: offer,
                      fieldKey: 'per_week_amt',
                      onChanged: onChanged,
                    ),
                    _PriceField(
                      label: 'Per Month',
                      offer: offer,
                      fieldKey: 'per_month_amt',
                      onChanged: onChanged,
                    ),
                    _PriceField(
                      label: 'Per Year',
                      offer: offer,
                      fieldKey: 'per_year_amt',
                      onChanged: onChanged,
                    ),
                  ],
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  List<String> _getRoles(dynamic value) {
    if (value is List) {
      return value.map((e) => e.toString()).toList();
    }

    if (value is String) {
      return value
          .replaceAll('[', '')
          .replaceAll(']', '')
          .replaceAll('"', '')
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }

    return <String>[];
  }
}

class _PriceField extends StatelessWidget {
  const _PriceField({
    required this.label,
    required this.offer,
    required this.fieldKey,
    required this.onChanged,
  });

  final String label;
  final Map<String, dynamic> offer;
  final String fieldKey;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      initialValue: offer[fieldKey]?.toString() ?? '0',
      keyboardType: TextInputType.number,
      decoration: CourtScheduleCommon.inputDecoration(label),
      onChanged: (v) {
        offer[fieldKey] = int.tryParse(v) ?? 0;
        onChanged();
      },
    );
  }
}
