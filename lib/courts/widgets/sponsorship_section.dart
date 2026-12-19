import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SponsorshipSection extends StatelessWidget {
  final List<Map<String, dynamic>> sponsorships;

  final List<Map<String, dynamic>> typeList;
  final List<Map<String, dynamic>> inclusionList;
  final List<Map<String, dynamic>> roleList;

  final VoidCallback onAdd;
  final Function(int) onDelete;
  final Function(int, Map<String, dynamic>) onUpdate;

  const SponsorshipSection({
    super.key,
    required this.sponsorships,
    required this.typeList,
    required this.inclusionList,
    required this.roleList,
    required this.onAdd,
    required this.onDelete,
    required this.onUpdate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _boxDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _header(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: sponsorships
                  .asMap()
                  .entries
                  .map((entry) => _buildCard(
                context,
                entry.key,
                entry.value,
              ))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ================= HEADER =================

  Widget _header() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Color(0xFF1E40AF),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(12),
          topRight: Radius.circular(12),
        ),
      ),
      child: Row(
        children: [
          Text(
            'Sponsorship Type',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const Spacer(),
          ElevatedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add, size: 16, color: Colors.white),
            label: Text(
              'Add Sponsorship',
              style: GoogleFonts.poppins(fontSize: 12, color: Colors.white),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white.withOpacity(0.2),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }

  // ================= CARD =================

  Widget _buildCard(
      BuildContext context,
      int index,
      Map<String, dynamic> sponsorship,
      ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          /// Title Row
          Row(
            children: [
              Text(
                'Sponsorship ${index + 1}',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: () => onDelete(index),
                icon: const Icon(Icons.close, color: Colors.red),
              ),
            ],
          ),

          const SizedBox(height: 16),

          /// Type & Inclusion Row
          Row(
            children: [
              Expanded(
                child: _buildDropdown(
                  label: 'Type',
                  value: sponsorship['typeId'],
                  items: typeList,
                  onChanged: (val) {
                    sponsorship['typeId'] = val;
                    onUpdate(index, sponsorship);
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildDropdown(
                  label: 'Inclusions',
                  value: sponsorship['inclusionId'],
                  items: inclusionList,
                  onChanged: (val) {
                    sponsorship['inclusionId'] = val;
                    onUpdate(index, sponsorship);
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          /// Role Dropdown
          _buildDropdown(
            label: 'Applicable To Role',
            value: sponsorship['roleId'],
            items: roleList,
            onChanged: (val) {
              sponsorship['roleId'] = val;
              onUpdate(index, sponsorship);
            },
          ),

          const SizedBox(height: 16),

          /// Billing Row 1
          Row(
            children: [
              Expanded(
                child: _buildInput(
                  label: 'Per Day',
                  value: sponsorship['perDay'],
                  onChanged: (val) {
                    sponsorship['perDay'] = val;
                    onUpdate(index, sponsorship);
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildInput(
                  label: 'Per Week',
                  value: sponsorship['perWeek'],
                  onChanged: (val) {
                    sponsorship['perWeek'] = val;
                    onUpdate(index, sponsorship);
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          /// Billing Row 2
          Row(
            children: [
              Expanded(
                child: _buildInput(
                  label: 'Per Month',
                  value: sponsorship['perMonth'],
                  onChanged: (val) {
                    sponsorship['perMonth'] = val;
                    onUpdate(index, sponsorship);
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildInput(
                  label: 'Per Year',
                  value: sponsorship['perYear'],
                  onChanged: (val) {
                    sponsorship['perYear'] = val;
                    onUpdate(index, sponsorship);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ================= DROPDOWN =================

  Widget _buildDropdown({
    required String label,
    required int? value,
    required List<Map<String, dynamic>> items,
    required Function(int?) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        DropdownButtonFormField<int>(
          initialValue: value,
          items: items.map((item) {
            return DropdownMenuItem<int>(
              value: item['id'],
              child: Text(
                item['name'],
                style: GoogleFonts.poppins(fontSize: 12),
              ),
            );
          }).toList(),
          onChanged: onChanged,
          decoration: _inputDecoration(),
        ),
      ],
    );
  }

  // ================= INPUT =================

  Widget _buildInput({
    required String label,
    required String? value,
    required Function(String) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        TextFormField(
          initialValue: value ?? '',
          keyboardType: TextInputType.number,
          style: GoogleFonts.poppins(fontSize: 12),
          decoration: _inputDecoration(),
          onChanged: onChanged,
        ),
      ],
    );
  }

  // ================= DECORATION =================

  InputDecoration _inputDecoration() {
    return InputDecoration(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 10,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
      ),
    );
  }

  BoxDecoration _boxDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      boxShadow: [
        BoxShadow(
          color: Colors.grey.withOpacity(0.1),
          blurRadius: 4,
          offset: const Offset(0, 2),
        ),
      ],
    );
  }
}