class PhoneNumberUtils {
  static String normalizePhoneNumber(String number) {
    if (number.isEmpty) return '';
    return number.replaceAll(RegExp(r'[^\d]'), '');
  }

  static String getLastNDigits(String number, int n) {
    final normalized = normalizePhoneNumber(number);
    if (normalized.length <= n) return normalized;
    return normalized.substring(normalized.length - n);
  }

  static bool matchesFilter(String address, String filterNumber) {
    if (filterNumber.isEmpty) return false;

    final normalizedAddress = normalizePhoneNumber(address);
    final normalizedFilter = normalizePhoneNumber(filterNumber);

    // Exact match
    if (normalizedAddress == normalizedFilter) {
      return true;
    }

    // Last 10 digits match (Pakistan numbers)
    final last10Address = getLastNDigits(address, 10);
    final last10Filter = getLastNDigits(filterNumber, 10);
    if (last10Address == last10Filter && last10Address.length == 10) {
      return true;
    }

    // Partial match for numbers >= 7 digits
    if (normalizedAddress.length >= 7 && normalizedFilter.length >= 7) {
      if (normalizedAddress.contains(normalizedFilter) ||
          normalizedFilter.contains(normalizedAddress)) {
        return true;
      }
    }

    // Last 7 digits match
    final last7Address = getLastNDigits(address, 7);
    final last7Filter = getLastNDigits(filterNumber, 7);
    if (last7Address == last7Filter && last7Address.length == 7) {
      return true;
    }

    return false;
  }
}
