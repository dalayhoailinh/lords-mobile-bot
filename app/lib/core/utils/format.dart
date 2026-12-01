import 'package:intl/intl.dart';

const notRead = '—';

const _shownIdDigits = 4;

final _thousands = NumberFormat('#,##0', 'en_US');
final _dateTime = DateFormat('dd/MM HH:mm');
final _clock = DateFormat('HH:mm:ss');

String clockTime(DateTime value) => _clock.format(value);

// Last 4 digits only: screenshots get shared
String maskedId(int userId) {
  final text = '$userId';
  return text.length > _shownIdDigits
      ? '…${text.substring(text.length - _shownIdDigits)}'
      : text;
}

String thousands(int? value) =>
    value == null ? notRead : _thousands.format(value);

String shortDateTime(DateTime? value) =>
    value == null ? notRead : _dateTime.format(value);

// "+1,234" / "−1,234"
String signedThousands(int value) =>
    '${value < 0 ? '−' : '+'}${_thousands.format(value.abs())}';

// "2 ngày 03:04:05", "03:04:05"; "hết hạn" once it has run out
String countdown(Duration left) {
  if (left <= Duration.zero) return 'hết hạn';
  String two(int n) => n.toString().padLeft(2, '0');
  final days = left.inDays;
  final clock =
      '${two(left.inHours % 24)}:${two(left.inMinutes % 60)}:${two(left.inSeconds % 60)}';
  return days > 0 ? '$days ngày $clock' : clock;
}
