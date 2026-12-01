import 'package:equatable/equatable.dart';

sealed class AutoAction extends Equatable {
  const AutoAction();
}

final class UseItemAction extends AutoAction {
  final int itemId;
  final int quantity;

  const UseItemAction(this.itemId, this.quantity);

  @override
  List<Object?> get props => [itemId, quantity];
}

final class RecallAction extends AutoAction {
  final int slot;

  const RecallAction(this.slot);

  @override
  List<Object?> get props => [slot];
}

final class AskHelpAction extends AutoAction {
  final int kind; // help kind

  const AskHelpAction(this.kind);

  @override
  List<Object?> get props => [kind];
}

// Why a rule wants to act; the texts are in the presentation layer
sealed class Why extends Equatable {
  const Why();

  @override
  List<Object?> get props => [];
}

final class ThreatComing extends Why {
  final int lineKind; // kind of the nearest enemy line
  final Duration left;

  const ThreatComing(this.lineKind, this.left);

  @override
  List<Object?> get props => [lineKind, left];
}

final class AlwaysOnMissing extends Why {
  const AlwaysOnMissing();
}

final class EndingSoon extends Why {
  final Duration left;
  final int redeployMinutes;

  const EndingSoon(this.left, this.redeployMinutes);

  @override
  List<Object?> get props => [left, redeployMinutes];
}

final class QueueRunning extends Why {
  final int helpKind;

  const QueueRunning(this.helpKind);

  @override
  List<Object?> get props => [helpKind];
}

final class BagItem extends Why {
  final bool vip; // false = a chest

  const BagItem({required this.vip});

  @override
  List<Object?> get props => [vip];
}

enum Cover { shield, antiScout }

// The rule wants to act but cannot
sealed class Blocked extends Equatable {
  const Blocked();

  @override
  List<Object?> get props => [];
}

final class NoneInBag extends Blocked {
  final Cover cover;

  const NoneInBag(this.cover);

  @override
  List<Object?> get props => [cover];
}

final class HoldingPrisoners extends Blocked {
  final int count;

  const HoldingPrisoners(this.count);

  @override
  List<Object?> get props => [count];
}

// One thing the autopilot would do now; one per key at a time
class Intent extends Equatable {
  final String key;
  final AutoAction? action; // null when blocked
  final Why why;
  final Blocked? blocked;
  // An enemy is coming: before everything else, no rate limit
  final bool urgent;
  final bool once; // at most one send per key per session (a help request)

  const Intent({
    required this.key,
    required this.why,
    this.action,
    this.blocked,
    this.urgent = false,
    this.once = false,
  });

  @override
  List<Object?> get props => [key, action, why, blocked, urgent, once];
}

// A shield or anti-scout running from begin to end
class Protection extends Equatable {
  final DateTime begin;
  final DateTime end;

  const Protection(this.begin, this.end);

  @override
  List<Object?> get props => [begin, end];
}
