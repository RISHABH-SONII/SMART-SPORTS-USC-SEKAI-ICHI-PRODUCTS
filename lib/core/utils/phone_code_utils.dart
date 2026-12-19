class PhoneCodeUtils {
  PhoneCodeUtils._();

  /// Normalize phone-code value for API payloads.
  ///
  /// Keeps registration flow behavior by preserving the raw selected value
  /// (e.g. "12_+91" or "91"), only trimming whitespace.
  static String? normalizeForApi(String? raw) {
    if (raw == null) return null;
    final value = raw.trim();
    if (value.isEmpty) return null;
    return value;
  }
}
