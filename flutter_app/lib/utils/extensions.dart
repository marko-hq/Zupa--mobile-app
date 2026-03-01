import 'package:intl/intl.dart';

extension StringExtensions on String {
  String get capitalized =>
      isEmpty ? this : '${this[0].toUpperCase()}${substring(1)}';

  String get titleCase => split(' ')
      .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');

  String truncate(int maxLength, {String ellipsis = '...'}) {
    if (length <= maxLength) return this;
    return '${substring(0, maxLength - ellipsis.length)}$ellipsis';
  }
}

extension DateTimeExtensions on DateTime {
  String get relativeTime {
    final now = DateTime.now();
    final diff = now.difference(this);

    if (diff.inSeconds < 60) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat('MMM d, y').format(this);
  }

  String get formattedDate => DateFormat('MMM d, y').format(this);
  String get formattedDateTime =>
      DateFormat('MMM d, y · h:mm a').format(this);
}

extension StringDateExtensions on String {
  DateTime? toDateTime() {
    try {
      return DateTime.parse(this).toLocal();
    } catch (_) {
      return null;
    }
  }

  String get relativeTime => toDateTime()?.relativeTime ?? this;
}
