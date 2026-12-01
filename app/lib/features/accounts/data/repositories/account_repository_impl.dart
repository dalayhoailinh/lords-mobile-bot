import '../../../../core/result/guard.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/account.dart';
import '../../domain/repositories/account_repository.dart';
import '../datasources/account_file_source.dart';
import '../datasources/recording_source.dart';

class AccountRepositoryImpl implements AccountRepository {
  final AccountFileSource _files;
  final RecordingSource _recordings;

  const AccountRepositoryImpl(this._files, this._recordings);

  @override
  Future<Result<List<Account>>> loadAccounts() => guard(() async {
    final ids = await _files.userIds();
    final roles = await _recordings.latestRoles(ids.toSet());
    return [
      for (final id in ids)
        Account(
          userId: id,
          lord: roles[id]?.role.toEntity(),
          recordedAt: roles[id]?.recordedAt,
        ),
    ];
  });
}
