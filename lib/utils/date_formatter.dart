class DateFormatter {
  /// sms_reader returns date as milliseconds-since-epoch string
  static DateTime? _parse(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return null;
    final millis = int.tryParse(dateStr);
    if (millis != null) return DateTime.fromMillisecondsSinceEpoch(millis);
    try {
      return DateTime.parse(dateStr);
    } catch (_) {
      return null;
    }
  }

  static String formatDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return 'Unknown';
    
    try {
      final date = _parse(dateStr);
      if (date == null) return dateStr;
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inDays == 0) {
        if (difference.inHours == 0) {
          if (difference.inMinutes == 0) {
            return 'Just now';
          }
          return '${difference.inMinutes} min ago';
        }
        return '${difference.inHours} hours ago';
      } else if (difference.inDays == 1) {
        return 'Yesterday';
      } else if (difference.inDays < 7) {
        return '${difference.inDays} days ago';
      } else {
        return '${date.day}/${date.month}/${date.year}';
      }
    } catch (e) {
      return dateStr;
    }
  }

  static String formatFullDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return 'Unknown';
    
    try {
      final date = _parse(dateStr);
      if (date == null) return dateStr;
      return '${date.day}/${date.month}/${date.year} at ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return dateStr;
    }
  }
}
