import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SponsorshipSection extends StatefulWidget {
  const SponsorshipSection({
    super.key,
    required this.sponsorships,
    required this.onChanged,
  });

  final List<Map<String, dynamic>> sponsorships;
  final ValueChanged<List<Map<String, dynamic>>> onChanged;

  @override
  State<SponsorshipSection> createState() => _SponsorshipSectionState();
}

class _SponsorshipSectionState extends State<SponsorshipSection> {
  String _activeTab = 'My Offers';
  String _subFilter = 'My Offers';
  String _searchQuery = '';
  String _sortOption = 'none'; // 'none', 'price_asc', 'price_desc'

  final List<String> _tabs = [
    'My Offers',
    'Corporate Offers',
    'Merchandisers Offers',
    'Freelancers Offers',
  ];

  void _changeTab(String newTab) {
    setState(() {
      _activeTab = newTab;
      if (newTab == 'My Offers') {
        _subFilter = 'My Offers';
      } else {
        _subFilter = newTab;
      }
    });
  }

  List<String> _getSubFilterItems() {
    if (_activeTab == 'My Offers') {
      return ['My Offers', 'Member', 'Coach'];
    } else if (_activeTab == 'Corporate Offers') {
      return ['Corporate Offers', 'Corporate'];
    } else if (_activeTab == 'Merchandisers Offers') {
      return ['Merchandisers Offers', 'Merchandiser'];
    } else if (_activeTab == 'Freelancers Offers') {
      return ['Freelancers Offers', 'Freelancer'];
    }
    return [_activeTab];
  }

  List<Map<String, dynamic>> _getFilteredSponsorships() {
    List<Map<String, dynamic>> filtered = [];

    // Filter by top-level active tab
    for (var offer in widget.sponsorships) {
      final roles = _getRoles(offer['applicable_to_role']);
      bool matchesTab = false;

      if (_activeTab == 'My Offers') {
        // "My Offers" tab displays Member, Coach or if no roles are selected yet
        matchesTab =
            roles.isEmpty ||
            roles.contains('Member') ||
            roles.contains('Coach');
      } else if (_activeTab == 'Corporate Offers') {
        matchesTab = roles.contains('Corporate');
      } else if (_activeTab == 'Merchandisers Offers') {
        matchesTab = roles.contains('Merchandiser');
      } else if (_activeTab == 'Freelancers Offers') {
        matchesTab = roles.contains('Freelancer');
      }

      if (matchesTab) {
        filtered.add(offer);
      }
    }

    // Filter by subFilter (if user specified Member or Coach specifically under My Offers)
    if (_activeTab == 'My Offers' && _subFilter != 'My Offers') {
      filtered = filtered.where((offer) {
        final roles = _getRoles(offer['applicable_to_role']);
        return roles.contains(_subFilter);
      }).toList();
    } else if (_activeTab == 'Corporate Offers' && _subFilter == 'Corporate') {
      filtered = filtered.where((offer) {
        final roles = _getRoles(offer['applicable_to_role']);
        return roles.contains('Corporate');
      }).toList();
    } else if (_activeTab == 'Merchandisers Offers' &&
        _subFilter == 'Merchandiser') {
      filtered = filtered.where((offer) {
        final roles = _getRoles(offer['applicable_to_role']);
        return roles.contains('Merchandiser');
      }).toList();
    } else if (_activeTab == 'Freelancers Offers' &&
        _subFilter == 'Freelancer') {
      filtered = filtered.where((offer) {
        final roles = _getRoles(offer['applicable_to_role']);
        return roles.contains('Freelancer');
      }).toList();
    }

    // Filter by search query (type or inclusions)
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((offer) {
        final type = (offer['type'] ?? '').toString().toLowerCase();
        final inclusions = (offer['inclusions'] ?? '').toString().toLowerCase();
        return type.contains(query) || inclusions.contains(query);
      }).toList();
    }

    // Apply sorting based on per_booking_amt
    if (_sortOption == 'price_asc') {
      filtered.sort((a, b) {
        final valA = a['per_booking_amt'] ?? 0;
        final valB = b['per_booking_amt'] ?? 0;
        return valA.compareTo(valB);
      });
    } else if (_sortOption == 'price_desc') {
      filtered.sort((a, b) {
        final valA = a['per_booking_amt'] ?? 0;
        final valB = b['per_booking_amt'] ?? 0;
        return valB.compareTo(valA);
      });
    }

    return filtered;
  }

  void _addSponsorship() {
    List<String> defaultRoles = [];
    if (_activeTab == 'Corporate Offers') {
      defaultRoles = ['Corporate'];
    } else if (_activeTab == 'Merchandisers Offers') {
      defaultRoles = ['Merchandiser'];
    } else if (_activeTab == 'Freelancers Offers') {
      defaultRoles = ['Freelancer'];
    } else {
      defaultRoles = ['Member'];
    }

    final newSponsorships = [
      ...widget.sponsorships,
      {
        'type': '',
        'inclusions': '',
        'applicable_to_role': defaultRoles,
        'currency': 'USD',
        'per_booking_amt': 0,
        'per_day_amt': 0,
        'per_week_amt': 0,
        'per_month_amt': 0,
        'per_year_amt': 0,
      },
    ];
    widget.onChanged(newSponsorships);
  }

  void _deleteSponsorship(Map<String, dynamic> offerToDelete) {
    final masterList = [...widget.sponsorships];
    masterList.remove(offerToDelete);
    widget.onChanged(masterList);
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

  @override
  Widget build(BuildContext context) {
    final filtered = _getFilteredSponsorships();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Sponsorship Type',
              style: GoogleFonts.poppins(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF1E293B),
              ),
            ),
            ElevatedButton.icon(
              onPressed: _addSponsorship,
              icon: const Icon(Icons.add, size: 14, color: Colors.white),
              label: Text(
                'Add Sponsorship',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E2E43),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Tabs
        _buildTabBar(),
        const SizedBox(height: 8),

        // Filter Bar (Navy container)
        _buildFilterBar(),
        const SizedBox(height: 16),

        // Sponsorship Cards List
        if (filtered.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'No sponsorships found in this section.',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: const Color(0xFF64748B),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          )
        else
          Column(
            children: filtered.map((offer) => _buildOfferCard(offer)).toList(),
          ),
      ],
    );
  }

  Widget _buildTabBar() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: _tabs.map((tab) {
          final isSelected = _activeTab == tab;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () => _changeTab(tab),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : Colors.transparent,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(8),
                    topRight: Radius.circular(8),
                  ),
                  border: isSelected
                      ? Border.all(color: const Color(0xFFE2E8F0), width: 1)
                      : null,
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 4,
                            offset: const Offset(0, -2),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  tab,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected
                        ? const Color(0xFF1E2E43)
                        : const Color(0xFF64748B),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildFilterBar() {
    final subFilterItems = _getSubFilterItems();
    if (!subFilterItems.contains(_subFilter)) {
      _subFilter = subFilterItems.first;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2E43),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          // Sub-Filter Dropdown Button
          Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _subFilter,
                icon: const Icon(
                  Icons.keyboard_arrow_down,
                  size: 16,
                  color: Color(0xFF1E2E43),
                ),
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1E2E43),
                ),
                items: subFilterItems.map((val) {
                  return DropdownMenuItem<String>(value: val, child: Text(val));
                }).toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _subFilter = val);
                  }
                },
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Search Field
          Expanded(
            child: Container(
              height: 34,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: TextField(
                onChanged: (val) => setState(() => _searchQuery = val),
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: const Color(0xFF1E2E43),
                ),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'Search',
                  hintStyle: GoogleFonts.poppins(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                  prefixIcon: const Icon(
                    Icons.search,
                    size: 16,
                    color: Colors.grey,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  border: InputBorder.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Sort Button
          PopupMenuButton<String>(
            onSelected: (val) => setState(() => _sortOption = val),
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'none', child: Text('No Sorting')),
              const PopupMenuItem(
                value: 'price_asc',
                child: Text('Price: Low to High'),
              ),
              const PopupMenuItem(
                value: 'price_desc',
                child: Text('Price: High to Low'),
              ),
            ],
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.sort, size: 16, color: Color(0xFF1E2E43)),
                  const SizedBox(width: 6),
                  Text(
                    'Sort',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1E2E43),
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

  Widget _buildOfferCard(Map<String, dynamic> offer) {
    final roles = _getRoles(offer['applicable_to_role']);
    final currentCurrency = offer['currency']?.toString() ?? 'USD';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(
          0xFFCBE3F7,
        ), // Soft blue background reflecting target mockup
        borderRadius: BorderRadius.circular(12),
      ),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Roles Selection (Applicable To)
              Text(
                'Applicable To',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children:
                    [
                      'Merchandiser',
                      'Member',
                      'Corporate',
                      'Coach',
                      'Freelancer',
                    ].map((role) {
                      final isChecked = roles.contains(role);
                      return _buildRoleCheckbox(
                        label: role,
                        isChecked: isChecked,
                        onChanged: (val) {
                          final newRoles = [...roles];
                          if (val == true) {
                            if (!newRoles.contains(role)) {
                              newRoles.add(role);
                            }
                          } else {
                            newRoles.remove(role);
                          }
                          offer['applicable_to_role'] = newRoles;
                          widget.onChanged([...widget.sponsorships]);
                        },
                      );
                    }).toList(),
              ),
              const SizedBox(height: 14),

              // 2. Inclusions textarea
              _buildTextArea(
                label: 'Inclusion',
                value: offer['inclusions']?.toString() ?? '',
                onChanged: (val) {
                  offer['inclusions'] = val;
                  widget.onChanged([...widget.sponsorships]);
                },
              ),
              const SizedBox(height: 14),

              // 3. Grid Row 1: Type & Per Booking
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _buildTextInputField(
                      label: 'Type',
                      value: offer['type']?.toString() ?? '',
                      onChanged: (val) {
                        offer['type'] = val;
                        widget.onChanged([...widget.sponsorships]);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildPriceInput(
                      label: 'Per Booking',
                      value: offer['per_booking_amt']?.toString() ?? '0',
                      currency: currentCurrency,
                      onValueChanges: (val) {
                        offer['per_booking_amt'] = int.tryParse(val) ?? 0;
                        widget.onChanged([...widget.sponsorships]);
                      },
                      onCurrencyChanged: (val) {
                        if (val != null) {
                          offer['currency'] = val;
                          widget.onChanged([...widget.sponsorships]);
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 4. Grid Row 2: Per Day & Per Week
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _buildPriceInput(
                      label: 'Per Day',
                      value: offer['per_day_amt']?.toString() ?? '0',
                      currency: currentCurrency,
                      onValueChanges: (val) {
                        offer['per_day_amt'] = int.tryParse(val) ?? 0;
                        widget.onChanged([...widget.sponsorships]);
                      },
                      onCurrencyChanged: (val) {
                        if (val != null) {
                          offer['currency'] = val;
                          widget.onChanged([...widget.sponsorships]);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildPriceInput(
                      label: 'Per Week',
                      value: offer['per_week_amt']?.toString() ?? '0',
                      currency: currentCurrency,
                      onValueChanges: (val) {
                        offer['per_week_amt'] = int.tryParse(val) ?? 0;
                        widget.onChanged([...widget.sponsorships]);
                      },
                      onCurrencyChanged: (val) {
                        if (val != null) {
                          offer['currency'] = val;
                          widget.onChanged([...widget.sponsorships]);
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 5. Grid Row 3: Per Month & Per Year
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _buildPriceInput(
                      label: 'Per Month',
                      value: offer['per_month_amt']?.toString() ?? '0',
                      currency: currentCurrency,
                      onValueChanges: (val) {
                        offer['per_month_amt'] = int.tryParse(val) ?? 0;
                        widget.onChanged([...widget.sponsorships]);
                      },
                      onCurrencyChanged: (val) {
                        if (val != null) {
                          offer['currency'] = val;
                          widget.onChanged([...widget.sponsorships]);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildPriceInput(
                      label: 'Per Year',
                      value: offer['per_year_amt']?.toString() ?? '0',
                      currency: currentCurrency,
                      onValueChanges: (val) {
                        offer['per_year_amt'] = int.tryParse(val) ?? 0;
                        widget.onChanged([...widget.sponsorships]);
                      },
                      onCurrencyChanged: (val) {
                        if (val != null) {
                          offer['currency'] = val;
                          widget.onChanged([...widget.sponsorships]);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
          // Float standard close button
          Positioned(
            right: 0,
            top: 0,
            child: InkWell(
              onTap: () => _deleteSponsorship(offer),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.6),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.close,
                  size: 16,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleCheckbox({
    required String label,
    required bool isChecked,
    required ValueChanged<bool?> onChanged,
  }) {
    final bool _checked = isChecked;
    return GestureDetector(
      onTap: () => onChanged(!_checked),
      behavior: HitTestBehavior.opaque,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: _checked ? const Color(0xFF1E2E43) : Colors.transparent,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: _checked
                    ? const Color(0xFF1E2E43)
                    : const Color(0xFF94A3B8),
                width: 1.5,
              ),
            ),
            child: _checked
                ? const Icon(Icons.check, size: 11, color: Colors.white)
                : null,
          ),
          const SizedBox(width: 16),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF1F2937),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextArea({
    required String label,
    required String value,
    required ValueChanged<String> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF374151),
          ),
        ),
        const SizedBox(height: 4),
        TextFormField(
          key: ValueKey(value),
          initialValue: value,
          maxLines: 3,
          style: GoogleFonts.poppins(
            fontSize: 11.5,
            color: const Color(0xFF1F2937),
          ),
          decoration: InputDecoration(
            fillColor: Colors.white,
            filled: true,
            hintText: 'Enter inclusions...',
            hintStyle: const TextStyle(
              color: Color(0xFF9CA3AF),
              fontSize: 11.5,
            ),
            contentPadding: const EdgeInsets.all(10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(
                color: Color(0xFF1E2E43),
                width: 1.5,
              ),
            ),
          ),
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildTextInputField({
    required String label,
    required String value,
    required ValueChanged<String> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF374151),
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 38,
          child: TextFormField(
            key: ValueKey(value),
            initialValue: value,
            style: GoogleFonts.poppins(
              fontSize: 11.5,
              color: const Color(0xFF1F2937),
            ),
            decoration: InputDecoration(
              fillColor: Colors.white,
              filled: true,
              hintText: 'e.g. Bill Board',
              hintStyle: const TextStyle(
                color: Color(0xFF9CA3AF),
                fontSize: 11.5,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 8,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(
                  color: Color(0xFF1E2E43),
                  width: 1.5,
                ),
              ),
            ),
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  Widget _buildPriceInput({
    required String label,
    required String value,
    required String currency,
    required ValueChanged<String> onValueChanges,
    required ValueChanged<String?> onCurrencyChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF374151),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          height: 38,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          child: Row(
            children: [
              // Dropdown
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: currency.isEmpty ? 'USD' : currency,
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: const Color(0xFF1F2937),
                      fontWeight: FontWeight.w600,
                    ),
                    icon: const Icon(
                      Icons.keyboard_arrow_down,
                      color: Color(0xFF6B7280),
                      size: 14,
                    ),
                    items: ['USD', 'EUR', 'GBP', 'INR'].map((String val) {
                      return DropdownMenuItem<String>(
                        value: val,
                        child: Text(val),
                      );
                    }).toList(),
                    onChanged: onCurrencyChanged,
                  ),
                ),
              ),
              // Vertical Divider
              Container(
                width: 1,
                color: const Color(0xFFCBD5E1),
                margin: const EdgeInsets.symmetric(vertical: 6),
              ),
              // Text Field
              Expanded(
                child: TextFormField(
                  key: ValueKey(value),
                  initialValue: value == '0' ? '' : value,
                  keyboardType: TextInputType.number,
                  style: GoogleFonts.poppins(
                    fontSize: 11.5,
                    color: const Color(0xFF1F2937),
                  ),
                  decoration: const InputDecoration(
                    hintText: '50000',
                    hintStyle: TextStyle(
                      color: Color(0xFF9CA3AF),
                      fontSize: 11.5,
                    ),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                  onChanged: onValueChanges,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
