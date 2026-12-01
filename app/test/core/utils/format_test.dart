import 'package:app/core/utils/format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('countdown: clock under a day, days above, text once it ran out', () {
    expect(
      countdown(const Duration(hours: 3, minutes: 4, seconds: 5)),
      '03:04:05',
    );
    expect(
      countdown(const Duration(days: 2, hours: 3, minutes: 4, seconds: 5)),
      '2 ngày 03:04:05',
    );
    expect(countdown(Duration.zero), 'hết hạn');
    expect(countdown(const Duration(seconds: -4)), 'hết hạn');
  });
}
