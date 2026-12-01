import 'package:equatable/equatable.dart';

enum AlertKind {
  scoutComing, // watch tower line, kind 8
  attackComing, // 5
  rallyComing, // 4 / 11, no real sample yet
  attacked, // BEINGATTACK: the battle is over
  shieldEnding,
  shieldGone,
}

// One warning; `until` is when it stops being current (null = only history)
class Alert extends Equatable {
  final String key; // one alert per key
  final AlertKind kind;
  final DateTime raisedAt;
  final DateTime? until;
  final bool unshielded; // no shield was running when it was raised

  const Alert({
    required this.key,
    required this.kind,
    required this.raisedAt,
    this.until,
    this.unshielded = false,
  });

  @override
  List<Object?> get props => [key, kind, raisedAt, until, unshielded];
}
