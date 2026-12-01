import '../../account_state/domain/entities/account_state.dart';
import 'entities/alert.dart';

// What deserves a warning, read from the account's numbers. No clock, no state of its own.
abstract final class AlertRules {
  static const scoutLine = 8;
  static const attackLine = 5;
  static const rallyLines = {4, 11};
  static const attackedShown = Duration(minutes: 10);
  static const shieldGoneShown = Duration(minutes: 30);

  static AlertKind? lineKind(int kind) => switch (kind) {
    scoutLine => AlertKind.scoutComing,
    attackLine => AlertKind.attackComing,
    _ when rallyLines.contains(kind) => AlertKind.rallyComing,
    _ => null,
  };

  static String lineKey(int lineId) => 'line:$lineId';

  // Shields running now: key -> end
  static Map<String, DateTime> shields(AccountState state, DateTime now) => {
    for (final buff in state.buffs)
      if (buff.kind == BuffKind.shield && buff.endsAt.isAfter(now))
        '${buff.buffId}:${buff.endsAt.millisecondsSinceEpoch}': buff.endsAt,
  };

  // A new enemy line at the watch tower, or a battle just fought
  static List<Alert> onChange(
    AccountState before,
    AccountState after,
    DateTime now,
  ) {
    final unshielded = shields(after, now).isEmpty;
    final known = {for (final l in before.map.watchLines) l.lineId};
    return [
      for (final line in after.map.watchLines)
        if (!known.contains(line.lineId))
          if (lineKind(line.kind) case final kind?)
            Alert(
              key: lineKey(line.lineId),
              kind: kind,
              raisedAt: now,
              until: line.arrivesAt,
              unshielded: unshielded,
            ),
      if (after.map.attacks > before.map.attacks)
        Alert(
          key: 'attacked:${now.millisecondsSinceEpoch}',
          kind: AlertKind.attacked,
          raisedAt: now,
          until: now.add(attackedShown),
          unshielded: unshielded,
        ),
    ];
  }

  // Shields about to end (once per shield), and shields that ran out with none after them
  static List<Alert> onClock({
    required Map<String, DateTime> tracked,
    required Map<String, DateTime> running,
    required Set<String> warned,
    required DateTime now,
    required Duration warnBefore,
  }) => [
    for (final MapEntry(key: key, value: end) in running.entries)
      if (!warned.contains(key) && end.difference(now) <= warnBefore)
        Alert(
          key: 'shield-ending:$key',
          kind: AlertKind.shieldEnding,
          raisedAt: now,
          until: end,
        ),
    if (running.isEmpty)
      for (final MapEntry(key: key, value: end) in tracked.entries)
        if (!end.isAfter(now))
          Alert(
            key: 'shield-gone:$key',
            kind: AlertKind.shieldGone,
            raisedAt: now,
            until: now.add(shieldGoneShown),
            unshielded: true,
          ),
  ];
}
