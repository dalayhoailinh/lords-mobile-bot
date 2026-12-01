import 'package:equatable/equatable.dart';

import '../../../../core/utils/format.dart' as format;
import '../../../role/domain/entities/lord.dart';

class Account extends Equatable {
  final int userId;
  final Lord? lord;
  final DateTime? recordedAt;

  const Account({required this.userId, this.lord, this.recordedAt});

  // Last 4 digits only
  String get maskedId => format.maskedId(userId);

  @override
  List<Object?> get props => [userId, lord, recordedAt];
}
