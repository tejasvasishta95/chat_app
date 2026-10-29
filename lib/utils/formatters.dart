const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// 10:24 AM
String formatClock(DateTime t) {
  final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final minute = t.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${t.hour < 12 ? 'AM' : 'PM'}';
}

int _daysAgo(DateTime t) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(t.year, t.month, t.day);
  return today.difference(day).inDays;
}

/// Chat list time: "10:24 AM", "Yesterday" or "Aug 28".
String formatChatTime(int millis) {
  if (millis == 0) return '';
  final t = DateTime.fromMillisecondsSinceEpoch(millis);
  final days = _daysAgo(t);
  if (days == 0) return formatClock(t);
  if (days == 1) return 'Yesterday';
  return '${_months[t.month - 1]} ${t.day}';
}

/// Day separator inside a chat: "Today", "Yesterday" or "Aug 28".
String formatDayLabel(DateTime t) {
  final days = _daysAgo(t);
  if (days == 0) return 'Today';
  if (days == 1) return 'Yesterday';
  return '${_months[t.month - 1]} ${t.day}';
}

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
