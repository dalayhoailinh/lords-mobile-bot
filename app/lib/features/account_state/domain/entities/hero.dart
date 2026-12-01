import 'package:equatable/equatable.dart';

// A hero the lord owns
class OwnedHero extends Equatable {
  final int heroId;
  final int level;
  final int exp;
  final int enhance; // rank colour step
  final int star;
  final int equipped; // gear slots filled, of 6
  final List<int> skills; // four skill levels

  const OwnedHero({
    required this.heroId,
    required this.level,
    required this.exp,
    required this.enhance,
    required this.star,
    required this.equipped,
    required this.skills,
  });

  @override
  List<Object?> get props => [
    heroId,
    level,
    exp,
    enhance,
    star,
    equipped,
    skills,
  ];
}
