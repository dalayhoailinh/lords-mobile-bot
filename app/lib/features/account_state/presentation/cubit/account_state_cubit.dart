import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../session/domain/entities/session_event.dart';
import '../../../session/domain/entities/session_status.dart';
import '../../domain/entities/account_state.dart';
import '../../domain/repositories/account_state_repository.dart';

// Packets in, numbers out; a new login starts from empty, a stop keeps the last numbers
class AccountStateCubit extends Cubit<AccountState> {
  final AccountStateRepository repository;
  late final StreamSubscription<SessionStatus> _statuses;
  late final StreamSubscription<ServerPacket> _packets;

  AccountStateCubit({
    required this.repository,
    required Stream<SessionStatus> statuses,
    required Stream<ServerPacket> packets,
  }) : super(const AccountState()) {
    _statuses = statuses.listen(_onStatus);
    _packets = packets.listen(_onPacket);
  }

  void _onStatus(SessionStatus status) {
    if (status case SessionConnecting(step: LoginStep.loginServer)) {
      emit(const AccountState());
    }
  }

  void _onPacket(ServerPacket packet) {
    final change = repository.read(packet);
    if (change == null) return;
    emit(state.apply(change));
  }

  @override
  Future<void> close() async {
    await _statuses.cancel();
    await _packets.cancel();
    return super.close();
  }
}
