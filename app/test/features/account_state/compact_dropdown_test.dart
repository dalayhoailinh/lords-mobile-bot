import 'package:app/features/account_state/presentation/widgets/data_parts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a 30 px field; the list opens under it and a pick is reported', (
    tester,
  ) async {
    String? picked;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: CompactDropdown<int>(
              value: 0,
              entries: const [(0, 'Không chọn'), (1, 'Khiên 8 giờ')],
              onChanged: (id) => picked = '$id',
            ),
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byType(CompactDropdown<int>)).height, 30);
    expect(find.text('Khiên 8 giờ'), findsNothing);

    await tester.tap(find.byType(CompactDropdown<int>));
    await tester.pumpAndSettle();
    final field = tester.getRect(find.byType(CompactDropdown<int>));
    final row = tester.getRect(find.text('Khiên 8 giờ'));
    expect(
      row.top,
      greaterThanOrEqualTo(field.bottom - 1),
      reason: 'under the field',
    );

    await tester.tap(find.text('Khiên 8 giờ'));
    await tester.pumpAndSettle();
    expect(picked, '1');
  });
}
