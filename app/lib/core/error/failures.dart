import 'package:equatable/equatable.dart';

sealed class Failure extends Equatable {
  final String message;

  const Failure(this.message);

  @override
  List<Object?> get props => [message];
}

final class ConfigFailure extends Failure {
  const ConfigFailure(super.message);
}

final class StorageFailure extends Failure {
  const StorageFailure([super.message = 'Không đọc được file trên máy.']);
}

final class UnknownFailure extends Failure {
  const UnknownFailure([super.message = 'Lỗi không rõ, xem log.']);
}
