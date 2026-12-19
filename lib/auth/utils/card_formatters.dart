import 'package:flutter/services.dart';

/// Formatter for card number (adds spaces every 4 digits)
class CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text.replaceAll(' ', '');
    final buffer = StringBuffer();
    
    for (int i = 0; i < text.length; i++) {
      if (i > 0 && i % 4 == 0) {
        buffer.write(' ');
      }
      buffer.write(text[i]);
    }
    
    return TextEditingValue(
      text: buffer.toString(),
      selection: TextSelection.collapsed(offset: buffer.length),
    );
  }
}

/// Formatter for expiry date (MM/YY format) that strictly restricts month <= 12
class CardExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final newText = newValue.text;
    final oldText = oldValue.text;

    if (newText.isEmpty) {
      return newValue;
    }

    // Handle backspace / deletion
    if (newText.length < oldText.length) {
      // If user had "MM/" and pressed backspace, newValue is "MM"
      if (oldText.endsWith('/') &&
          newText == oldText.substring(0, oldText.length - 1)) {
        if (newText.length == 2 &&
            newText.startsWith('0') &&
            newText[1] != '0') {
          // If was auto-padded '0X/', backspace clears it completely
          return const TextEditingValue(
            text: '',
            selection: TextSelection.collapsed(offset: 0),
          );
        }
        // If was '12/', backspace takes user to '1'
        final truncated = newText.substring(0, newText.length - 1);
        return TextEditingValue(
          text: truncated,
          selection: TextSelection.collapsed(offset: truncated.length),
        );
      }
      return newValue;
    }

    // Only allow digits
    final digits = newText.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    // If user explicitly typed '1/' (slash after single digit)
    if (digits.length == 1) {
      final first = int.parse(digits[0]);
      if (newText.contains('/')) {
        // e.g. user typed '1/' -> auto-pad to '01/'
        return TextEditingValue(
          text: '0$digits/',
          selection: const TextSelection.collapsed(offset: 3),
        );
      }
      if (first > 1) {
        // Months are 01-12. Digits 2-9 cannot have another digit following them to form a valid month (e.g. 20-99).
        // Automatically format to '0X/'
        return TextEditingValue(
          text: '0$digits/',
          selection: const TextSelection.collapsed(offset: 3),
        );
      }
      // For '0' or '1', wait for next digit
      return TextEditingValue(
        text: digits,
        selection: const TextSelection.collapsed(offset: 1),
      );
    }

    // 2 or more digits entered: validate month
    final monthStr = digits.substring(0, 2);
    final month = int.tryParse(monthStr) ?? 0;
    if (month < 1 || month > 12) {
      // Month cannot be 00 or greater than 12 -> block typing this digit
      return oldValue;
    }

    final buffer = StringBuffer();
    buffer.write(monthStr);
    buffer.write('/');

    // Handle year (max 2 digits: YY)
    if (digits.length > 2) {
      final yearDigits =
          digits.substring(2, digits.length > 4 ? 4 : digits.length);
      buffer.write(yearDigits);
    }

    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

