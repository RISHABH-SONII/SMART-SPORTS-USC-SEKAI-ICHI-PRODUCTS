import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/core/services/payment_settings_service.dart';

class AddBillingSection extends ConsumerStatefulWidget {
  const AddBillingSection({
    super.key,
    required this.billing,
    required this.onChanged,
  });

  final Map<String, dynamic> billing;
  final ValueChanged<Map<String, dynamic>> onChanged;

  @override
  ConsumerState<AddBillingSection> createState() => _AddBillingSectionState();
}

class _AddBillingSectionState extends ConsumerState<AddBillingSection> {
  final List<String> _meterTypes = [
    'Per 30 Min',
    'Per Hour',
    'Per Day',
    'Per Week',
    'Per Month',
  ];

  final List<String> _currencies = ['USD', 'EUR', 'GBP', 'INR'];

  @override
  Widget build(BuildContext context) {
    final siteSettings = ref.watch(siteSettingsProvider).value;
    final bookingCommission = siteSettings?.bookingCommission ?? '';

    // Create a safe mutable copy of billing map to prevent modifying unmodifiable maps
    final billingMap = Map<String, dynamic>.from(widget.billing);

    final rawMeters = (billingMap['billing_meter'] as List? ?? []);

    // Ensure 5 meter rows exist matching design
    final meters = List<Map<String, dynamic>>.generate(5, (index) {
      final defaultType = _meterTypes[index];
      if (index < rawMeters.length && rawMeters[index] is Map) {
        final item = Map<String, dynamic>.from(rawMeters[index] as Map);
        if ((item['billing_type'] ?? '').toString().isEmpty) {
          item['billing_type'] = defaultType;
        }
        if (item['charges'] == null) {
          item['charges'] = 10;
        }
        if ((item['currency'] ?? '').toString().isEmpty) {
          item['currency'] = 'USD';
        }
        return item;
      }
      return {
        'billing_meter': index + 1,
        'billing_type': defaultType,
        'charges': 10,
        'currency': 'USD',
      };
    });

    billingMap['billing_meter'] = meters;

    final guestSeating = billingMap['guest_seating'] ?? 1;
    final isAvailable =
        (guestSeating == 1 || guestSeating == '1' || guestSeating == true);
    final isNotAvailable = !isAvailable;

    final rawCapacity = billingMap['capacity']?.toString() ?? '';
    final capacity = rawCapacity == '0' ? '' : rawCapacity;

    void updateAndNotify() {
      widget.onChanged(billingMap);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ─── Title: Billing Method ─────────────────────────────────────
        const Text(
          'Billing Method',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1E293B),
            fontFamily: 'Montserrat',
          ),
        ),
        if (bookingCommission.isNotEmpty) ...[
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              'Please Note That The Charges Below Are Including The Platform Fee Commission Of $bookingCommission%',
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w500,
                color: Color(0xFFFF4B4B),
              ),
              maxLines: 1,
            ),
          ),
        ],
        const SizedBox(height: 10),

        // ─── Billing Method Container ──────────────────────────────────
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFCBE3F7), Color(0xFFC7F0FD)],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              // Header Row: Billing Meter | Charges
              Container(
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFF233248),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  children: [
                    Expanded(
                      child: Center(
                        child: Text(
                          'Billing Meter',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          'Charges',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // 5 Meter Rows
              ...List.generate(meters.length, (index) {
                final meter = meters[index];
                final currentType =
                    meter['billing_type']?.toString() ?? _meterTypes[index];
                final currentCharges = meter['charges']?.toString() ?? '10';
                final currentCurrency = meter['currency']?.toString() ?? 'USD';

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      // Meter Dropdown Box
                      Expanded(
                        child: Container(
                          height: 36,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFCBD5E1)),
                          ),
                          alignment: Alignment.center,
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _meterTypes.contains(currentType)
                                  ? currentType
                                  : _meterTypes[index],
                              isExpanded: true,
                              icon: const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 20,
                                color: Color(0xFF334155),
                              ),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF64748B),
                              ),
                              items: _meterTypes.map((t) {
                                return DropdownMenuItem(
                                  value: t,
                                  child: Text(t),
                                );
                              }).toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  meter['billing_type'] = v;
                                  updateAndNotify();
                                }
                              },
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 10),

                      // Currency & Charges Split Box [ USD  v | 10 ]
                      Expanded(
                        child: Container(
                          height: 36,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFCBD5E1)),
                          ),
                          child: Row(
                            children: [
                              // Left: Currency Dropdown
                              Expanded(
                                flex: 1,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  alignment: Alignment.center,
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value:
                                          _currencies.contains(currentCurrency)
                                          ? currentCurrency
                                          : 'USD',
                                      isExpanded: true,
                                      icon: const Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        size: 18,
                                        color: Color(0xFF334155),
                                      ),
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF64748B),
                                      ),
                                      items: _currencies.map((c) {
                                        return DropdownMenuItem(
                                          value: c,
                                          child: Text(c),
                                        );
                                      }).toList(),
                                      onChanged: (v) {
                                        if (v != null) {
                                          meter['currency'] = v;
                                          updateAndNotify();
                                        }
                                      },
                                    ),
                                  ),
                                ),
                              ),

                              // Vertical Divider
                              Container(
                                width: 1.0,
                                height: double.infinity,
                                color: const Color(0xFFCBD5E1),
                              ),

                              // Right: Charges Input
                              Expanded(
                                flex: 1,
                                child: Center(
                                  child: TextFormField(
                                    initialValue: currentCharges,
                                    keyboardType: TextInputType.number,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF64748B),
                                    ),
                                    decoration: const InputDecoration(
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      contentPadding: EdgeInsets.zero,
                                      isDense: true,
                                    ),
                                    onChanged: (v) {
                                      meter['charges'] = int.tryParse(v) ?? 0;
                                      updateAndNotify();
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // ─── Guest Seating & Capacity Section ───────────────────────────
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left Column: Guest Seating (Flex 2)
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Guest Seating',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E293B),
                      fontFamily: 'Montserrat',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      // Available Option
                      Expanded(
                        child: _buildGuestOptionCard(
                          label: 'Available',
                          isSelected: isAvailable,
                          onTap: () {
                            billingMap['guest_seating'] = 1;
                            updateAndNotify();
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Not Available Option
                      Expanded(
                        child: _buildGuestOptionCard(
                          label: 'Not Available',
                          isSelected: isNotAvailable,
                          onTap: () {
                            billingMap['guest_seating'] = 0;
                            updateAndNotify();
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(width: 12),

            // Right Column: Capacity (Flex 1)
            Expanded(
              flex: 1,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Capacity',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E293B),
                      fontFamily: 'Montserrat',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    alignment: Alignment.center,
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value:
                            ['10', '20', '30', '50', '100'].contains(capacity)
                            ? capacity
                            : null,
                        hint: const Text(
                          'Input Text',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                        isExpanded: true,
                        icon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 20,
                          color: Color(0xFF334155),
                        ),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF334155),
                        ),
                        items: ['10', '20', '30', '50', '100'].map((val) {
                          return DropdownMenuItem(value: val, child: Text(val));
                        }).toList(),
                        onChanged: (v) {
                          if (v != null) {
                            billingMap['capacity'] = int.tryParse(v) ?? 0;
                            updateAndNotify();
                          }
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildGuestOptionCard({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF233248)
                : const Color(0xFFCBD5E1),
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            // Custom checkbox – fully respects its 14×14 size
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFF233248)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(3),
                border: Border.all(
                  color: isSelected
                      ? const Color(0xFF233248)
                      : const Color(0xFF94A3B8),
                  width: 1.5,
                ),
              ),
              child: isSelected
                  ? const Icon(Icons.check, size: 9, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: isSelected
                      ? const Color(0xFF1E293B)
                      : const Color(0xFF94A3B8),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
