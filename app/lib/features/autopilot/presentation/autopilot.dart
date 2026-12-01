import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import '../../../core/tables/game_tables.dart';
import '../../account_state/domain/entities/account_state.dart';
import '../../logs/domain/entities/log_entry.dart';
import '../../session/domain/entities/session_status.dart';
import '../../settings/domain/entities/account_settings.dart';
import '../data/action_packets.dart';
import '../domain/auto_planner.dart';
import '../domain/entities/intent.dart';
import 'autopilot_texts.dart';

// Turns the planner's intents into requests: a random delay before each, a cooldown after,
// a cap per minute on routine ones, at most 3 tries per reason. With "Gửi thật" off (the default)
// it only writes what it would send. Acts only while the session is in the game.
class Autopilot {
  static const settle = Duration(
    seconds: 8,
  ); // let the login burst (bag, buffs, marches) arrive
  static const urgentDelayMs = (500, 2000);
  static const normalDelayMs = (3000, 15000);
  static const urgentCooldown = Duration(seconds: 20);
  static const normalCooldown = Duration(minutes: 2);
  static const dryCooldown = Duration(minutes: 10);
  static const blockedRepeat = Duration(minutes: 10);
  static const maxRoutinePerMinute = 4;
  static const routineRetry = Duration(seconds: 20);
  static const maxTries = 3;

  final AccountSettings Function() settings;
  final AccountState Function() numbers;
  final SessionStatus Function() status;
  final bool Function(int opcode, Uint8List params) send;
  final void Function(LogLevel level, String text) log;
  final GameTables tables;
  final Random _rng;
  final DateTime Function() _now;
  late final StreamSubscription<SessionStatus> _statuses;
  late final StreamSubscription<Object?> _clock;

  DateTime? _readyAt;
  Protection? _ownShield;
  Protection? _ownAnti;
  var _wasSending = false;
  final _due = <String, DateTime>{};
  final _cooldown = <String, DateTime>{};
  final _tries = <String, int>{};
  final _done = <String>{};
  final _blockedLogged = <String, (String, DateTime)>{};
  final _extra = <String, Duration>{};
  var _routineSent = <DateTime>[];

  Autopilot({
    required this.settings,
    required this.numbers,
    required this.status,
    required Stream<SessionStatus> statuses,
    required this.send,
    required this.log,
    required this.tables,
    required Stream<Object?> clock, // a tick every second or so
    Random? rng,
    DateTime Function()? now,
  }) : _rng = rng ?? Random(),
       _now = now ?? DateTime.now {
    _statuses = statuses.listen(_onStatus);
    _clock = clock.listen((_) => tick());
  }

  void _onStatus(SessionStatus next) {
    switch (next) {
      case SessionConnecting(step: LoginStep.loginServer):
        _reset();
      case SessionInGame() when _readyAt == null:
        _readyAt = _now().add(settle);
      default:
    }
  }

  // A new login: nothing carries over
  void _reset() {
    _readyAt = null;
    _ownShield = null;
    _ownAnti = null;
    _due.clear();
    _cooldown.clear();
    _tries.clear();
    _done.clear();
    _blockedLogged.clear();
    _extra.clear();
    _routineSent = [];
  }

  void tick() {
    final now = _now();
    final ready = _readyAt;
    final current = status();
    if (ready == null || now.isBefore(ready) || current is! SessionInGame) {
      return;
    }
    final s = settings();
    final sending = s.flag(BoolSetting.sendActions);
    if (sending && !_wasSending) {
      _cooldown.clear(); // just switched on: what was only written goes out now
      _blockedLogged.clear();
    }
    _wasSending = sending;
    final intents = {
      for (final intent in AutoPlanner.decide(
        state: numbers(),
        settings: s,
        tables: tables,
        now: now,
        lordName: current.lord?.name,
        ownShield: _ownShield,
        ownAnti: _ownAnti,
        extraFor: _extraFor,
      ))
        intent.key: intent,
    };
    _due.removeWhere((key, _) => !intents.containsKey(key));
    _tries.removeWhere((key, _) => !intents.containsKey(key));
    final ordered = intents.values.toList()
      ..sort((a, b) => (b.urgent ? 1 : 0) - (a.urgent ? 1 : 0));
    for (final intent in ordered) {
      _consider(intent, sending, now);
    }
  }

  Duration _extraFor(String key, int maxMinutes) => _extra.putIfAbsent(
    key,
    () => Duration(seconds: _rng.nextInt(maxMinutes * 60 + 1)),
  );

  void _consider(Intent intent, bool sending, DateTime now) {
    final action = intent.action;
    final blocked = intent.blocked;
    if (action == null) {
      if (blocked != null) {
        _logBlocked(
          intent.key,
          '${AutopilotTexts.why(intent.why)}, nhưng ${AutopilotTexts.blocked(blocked)}',
          now,
        );
      }
      return;
    }
    final until = _cooldown[intent.key];
    if ((until != null && until.isAfter(now)) || _done.contains(intent.key)) {
      return;
    }
    final text =
        '${AutopilotTexts.action(tables, action)}: ${AutopilotTexts.why(intent.why)}';
    if ((_tries[intent.key] ?? 0) >= maxTries) {
      _logBlocked(
        intent.key,
        '$text: đã gửi $maxTries lần, server vẫn chưa nhận',
        now,
      );
      return;
    }
    final due = _due[intent.key];
    if (due == null) {
      final (low, high) = intent.urgent ? urgentDelayMs : normalDelayMs;
      _due[intent.key] = now.add(
        Duration(milliseconds: low + _rng.nextInt(high - low + 1)),
      );
      return;
    }
    if (due.isAfter(now)) return;
    _due.remove(intent.key);

    if (!sending) {
      log(LogLevel.info, '[Thử, chưa gửi] $text');
      _cooldown[intent.key] = now.add(dryCooldown);
      return;
    }
    _routineSent = [
      for (final at in _routineSent)
        if (now.difference(at) < const Duration(minutes: 1)) at,
    ];
    if (!intent.urgent && _routineSent.length >= maxRoutinePerMinute) {
      _due[intent.key] = now.add(routineRetry);
      return;
    }
    if (!_send(action)) {
      log(LogLevel.warning, 'Không gửi được (phiên chưa vào game): $text');
      _cooldown[intent.key] = now.add(urgentCooldown);
      return;
    }
    if (!intent.urgent) _routineSent.add(now);
    _tries[intent.key] = (_tries[intent.key] ?? 0) + 1;
    if (intent.once) _done.add(intent.key);
    _cooldown[intent.key] = now.add(
      intent.urgent ? urgentCooldown : normalCooldown,
    );
    if (action is UseItemAction) _noteUsed(action.itemId, now);
    log(LogLevel.info, 'Đã gửi: $text');
  }

  bool _send(AutoAction action) => switch (action) {
    UseItemAction(:final itemId, :final quantity) => send(
      ActionPackets.useItemOpcode,
      ActionPackets.useItem(itemId, quantity),
    ),
    RecallAction(:final slot) => send(
      ActionPackets.troopReturnOpcode,
      ActionPackets.troopReturn(slot),
    ),
    AskHelpAction(:final kind) => send(
      ActionPackets.allianceHelpOpcode,
      ActionPackets.allianceHelp(kind),
    ),
  };

  // Until a push says otherwise, what we just used covers from now on
  void _noteUsed(int itemId, DateTime now) {
    final shield = AutoPlanner.protectionMinutes(
      tables,
      itemId,
      AutoPlanner.effectShield,
    );
    if (shield != null) {
      _ownShield = Protection(now, now.add(Duration(minutes: shield)));
    }
    final anti = AutoPlanner.protectionMinutes(
      tables,
      itemId,
      AutoPlanner.effectAntiScout,
    );
    if (anti != null) {
      _ownAnti = Protection(now, now.add(Duration(minutes: anti)));
    }
  }

  void _logBlocked(String key, String text, DateTime now) {
    final last = _blockedLogged[key];
    if (last != null &&
        last.$1 == text &&
        now.difference(last.$2) < blockedRepeat) {
      return;
    }
    _blockedLogged[key] = (text, now);
    log(LogLevel.warning, 'Không làm được: $text');
  }

  Future<void> close() async {
    await _clock.cancel();
    await _statuses.cancel();
  }
}
