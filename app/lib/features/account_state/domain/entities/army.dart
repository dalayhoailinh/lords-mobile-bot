import 'package:equatable/equatable.dart';

// (troop kind 0..3, tier 1..5) -> quantity; zeros left out
typedef SoldierGrid = Map<(int, int), int>;

// Training queue: what is being trained and when it ends
class Training extends Equatable {
  final int kind; // TroopType 0..3
  final int tier; // 1..5
  final int quantity;
  final DateTime? endsAt; // null = idle

  const Training({
    required this.kind,
    required this.tier,
    required this.quantity,
    this.endsAt,
  });

  bool get isBusy => endsAt != null && quantity != 0;

  @override
  List<Object?> get props => [kind, tier, quantity, endsAt];
}

class Hospital extends Equatable {
  final SoldierGrid injured;
  final SoldierGrid healing;
  final DateTime? healingEndsAt;

  const Hospital({
    required this.injured,
    required this.healing,
    this.healingEndsAt,
  });

  @override
  List<Object?> get props => [injured, healing, healingEndsAt];
}

class Wall extends Equatable {
  final int now;
  final int max;

  const Wall({required this.now, required this.max});

  @override
  List<Object?> get props => [now, max];
}

// Everything under the Army tab; null until that packet arrives
class ArmyState extends Equatable {
  final SoldierGrid? soldiers;
  final Training? training;
  final Hospital? hospital;
  final Wall? wall;
  final int? traps;
  final int? trapsDamaged;
  final int? trapsRepairing;
  final int? sheltered;

  const ArmyState({
    this.soldiers,
    this.training,
    this.hospital,
    this.wall,
    this.traps,
    this.trapsDamaged,
    this.trapsRepairing,
    this.sheltered,
  });

  // Null keeps the current value
  ArmyState copyWith({
    SoldierGrid? soldiers,
    Training? training,
    Hospital? hospital,
    Wall? wall,
    int? traps,
    int? trapsDamaged,
    int? trapsRepairing,
    int? sheltered,
  }) => ArmyState(
    soldiers: soldiers ?? this.soldiers,
    training: training ?? this.training,
    hospital: hospital ?? this.hospital,
    wall: wall ?? this.wall,
    traps: traps ?? this.traps,
    trapsDamaged: trapsDamaged ?? this.trapsDamaged,
    trapsRepairing: trapsRepairing ?? this.trapsRepairing,
    sheltered: sheltered ?? this.sheltered,
  );

  @override
  List<Object?> get props => [
    soldiers,
    training,
    hospital,
    wall,
    traps,
    trapsDamaged,
    trapsRepairing,
    sheltered,
  ];
}
