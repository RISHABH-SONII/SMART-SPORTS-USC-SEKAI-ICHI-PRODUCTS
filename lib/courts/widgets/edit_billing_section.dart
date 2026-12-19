import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class EditBillingSection extends StatelessWidget {
  final Map<String, String> billingRates;
  final ValueChanged<String> onCurrencyChanged;
  final Function(String period, String value) onAmountChanged;

  const EditBillingSection({
    super.key,
    required this.billingRates,
    required this.onCurrencyChanged,
    required this.onAmountChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _boxDecoration(),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Billing Method & Charges',
              style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),

            ...billingRates.entries.map(
              (entry) => _buildBillingRow(entry.key, entry.value),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBillingRow(String period, String amount) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              period,
              style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
          const SizedBox(width: 16),

          // Currency Dropdown
          Expanded(
            child: DropdownButtonFormField<String>(
              initialValue: 'USD',
              decoration: _inputDecoration(),
              items: ['USD', 'EUR', 'INR']
                  .map(
                    (value) => DropdownMenuItem(
                      value: value,
                      child: Text(value, style: GoogleFonts.poppins(fontSize: 12)),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  onCurrencyChanged(value);
                }
              },
            ),
          ),

          const SizedBox(width: 8),

          // Amount Field
          Expanded(
            child: TextFormField(
              initialValue: amount,
              keyboardType: TextInputType.number,
              style: GoogleFonts.poppins(fontSize: 12),
              decoration: _inputDecoration(),
              onChanged: (value) {
                onAmountChanged(period, value);
              },
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration() {
    return InputDecoration(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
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
