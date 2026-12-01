import '../../../session/domain/entities/session_event.dart';
import '../entities/account_change.dart';

abstract interface class AccountStateRepository {
  // Null for packets that change none of the account's numbers
  AccountChange? read(ServerPacket packet);
}
