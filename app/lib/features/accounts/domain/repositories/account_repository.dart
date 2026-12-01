import '../../../../core/result/result.dart';
import '../entities/account.dart';

abstract interface class AccountRepository {
  // Last recorded lord, no network
  Future<Result<List<Account>>> loadAccounts();
}
