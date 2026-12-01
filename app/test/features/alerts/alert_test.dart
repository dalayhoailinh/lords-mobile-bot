import 'dart:async';
import 'dart:typed_data';

import 'package:app/core/tables/game_tables.dart';
import 'package:app/features/account_state/data/models/account_packets.dart';
import 'package:app/features/account_state/data/repositories/account_state_repository_impl.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/world.dart';
import 'package:app/features/alerts/domain/alert_rules.dart';
import 'package:app/features/alerts/domain/entities/alert.dart';
import 'package:app/features/alerts/presentation/alert_texts.dart';
import 'package:app/features/alerts/presentation/cubit/alert_cubit.dart';
import 'package:app/features/session/domain/entities/session_event.dart';
import 'package:flutter_test/flutter_test.dart';

List<int> le(int value, int size) => [
  for (var i = 0; i < size; i++) (value >> (8 * i)) & 0xFF,
];

DateTime at(int seconds) => DateTime.fromMillisecondsSinceEpoch(seconds * 1000);

AccountState withLines(List<WatchLine> lines, [AccountState? base]) {
  var state = base ?? const AccountState();
  for (final line in lines) {
    state = state.apply(WatchLineAdded(line));
  }
  return state;
}

Buff shield(int id, DateTime end) =>
    Buff(buffId: id, itemId: 1053, kind: BuffKind.shield, endsAt: end);

void main() {
  const repository = AccountStateRepositoryImpl(GameTables());

  test(
    'packets: BEINGATTACK counts a battle, the shield log keeps running rows',
    () {
      var state = const AccountState();
      state = state.apply(
        repository.read(
          ServerPacket(AccountPackets.beingAttackedOpcode, Uint8List(188)),
        )!,
      );
      expect(state.map.attacks, 1);

      final log = repository.read(
        ServerPacket(
          AccountPackets.shieldLogOpcode,
          Uint8List.fromList([
            2,
            ...le(1146, 2),
            ...le(41, 8),
            ...le(107, 8),
            ...le(1053, 2),
            ...le(200, 8),
            ...le(0, 8),
          ]),
        ),
      );
      expect((log as ShieldLogLoaded).entries, [
        ShieldLogEntry(itemId: 1146, begin: at(41), end: at(107)),
        ShieldLogEntry(itemId: 1053, begin: at(200)),
      ]);
    },
  );

  group('rules', () {
    final now = at(1000);

    test(
      'a new scout or attack line raises once; an unknown kind does not',
      () {
        final before = withLines([
          WatchLine(lineId: 1, kind: 8, arrivesAt: at(1010)),
        ]);
        final after = withLines([
          WatchLine(lineId: 2, kind: 5, arrivesAt: at(1044)),
          WatchLine(lineId: 3, kind: 16, arrivesAt: at(1044)),
        ], before);

        final alerts = AlertRules.onChange(before, after, now);
        expect(alerts.map((a) => (a.kind, a.key)), [
          (AlertKind.attackComing, 'line:2'),
        ]);
        expect(alerts.single.until, at(1044));
        expect(alerts.single.unshielded, isTrue);
        expect(AlertTexts.message(alerts.single), contains('KHÔNG có khiên'));
      },
    );

    test('a running shield is noted on the alert', () {
      final before = const AccountState().apply(
        BuffsLoaded([shield(2, at(5000))]),
      );
      final after = before.apply(
        WatchLineAdded(WatchLine(lineId: 9, kind: 8, arrivesAt: at(1007))),
      );
      final alert = AlertRules.onChange(before, after, now).single;
      expect(alert.unshielded, isFalse);
      expect(AlertTexts.message(alert), isNot(contains('KHÔNG')));
    });

    test('BEINGATTACK raises an attacked alert', () {
      final after = const AccountState().apply(const CastleAttacked());
      expect(
        AlertRules.onChange(const AccountState(), after, now).single.kind,
        AlertKind.attacked,
      );
    });

    test(
      'shield: ending inside the warning window, gone when none follows',
      () {
        final running = {'2:5000': at(1300)};
        final ending = AlertRules.onClock(
          tracked: const {},
          running: running,
          warned: const {},
          now: now,
          warnBefore: const Duration(minutes: 10),
        );
        expect(ending.single.kind, AlertKind.shieldEnding);
        expect(
          AlertRules.onClock(
            tracked: const {},
            running: running,
            warned: const {'2:5000'},
            now: now,
            warnBefore: const Duration(minutes: 10),
          ),
          isEmpty,
        );

        final gone = AlertRules.onClock(
          tracked: {'2:5000': at(999)},
          running: const {},
          warned: const {},
          now: now,
          warnBefore: const Duration(minutes: 10),
        );
        expect(gone.single.kind, AlertKind.shieldGone);

        final replaced = AlertRules.onClock(
          tracked: {'2:5000': at(999)},
          running: {'3:9000': at(9000)},
          warned: const {},
          now: now,
          warnBefore: const Duration(minutes: 10),
        );
        expect(replaced, isEmpty, reason: 'a new shield took over');
      },
    );
  });

  test('cubit: each alert once, current while its line exists', () async {
    var clockNow = at(1000);
    final numbers = StreamController<AccountState>();
    final ticks = StreamController<void>();
    final raised = <Alert>[];
    final cubit = AlertCubit(
      numbers: numbers.stream,
      current: const AccountState(),
      clock: ticks.stream,
      onRaised: raised.add,
      now: () => clockNow,
    );
    addTearDown(cubit.close);

    final line = WatchLine(lineId: 7, kind: 8, arrivesAt: at(1060));
    final withLine = const AccountState().apply(WatchLineAdded(line));
    numbers.add(withLine);
    await pumpEventQueue();
    numbers.add(withLine.apply(const GemsChanged(5)));
    await pumpEventQueue();

    expect(raised.map((a) => a.kind), [AlertKind.scoutComing]);
    expect(cubit.state.active, hasLength(1));

    numbers.add(withLine.apply(const WatchLineRemoved(7)));
    await pumpEventQueue();
    expect(cubit.state.active, isEmpty);
    expect(cubit.state.history, hasLength(1));

    // A shield that runs out with the clock
    numbers.add(const AccountState().apply(BuffsLoaded([shield(2, at(1100))])));
    await pumpEventQueue();
    expect(raised.last.kind, AlertKind.shieldEnding);

    clockNow = at(1101);
    ticks.add(null);
    await pumpEventQueue();
    expect(raised.last.kind, AlertKind.shieldGone);
    expect(cubit.state.active.single.kind, AlertKind.shieldGone);
    expect(raised, hasLength(3));
  });
}
