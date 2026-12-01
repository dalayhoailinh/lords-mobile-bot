import 'package:equatable/equatable.dart';

class Lord extends Equatable {
  final String name;
  final int level;
  final int gems;
  final int? power;
  final int? kingdom;

  const Lord({
    required this.name,
    required this.level,
    required this.gems,
    this.power,
    this.kingdom,
  });

  @override
  List<Object?> get props => [name, level, gems, power, kingdom];
}
