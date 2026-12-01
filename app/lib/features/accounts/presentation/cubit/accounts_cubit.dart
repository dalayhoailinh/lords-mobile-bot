import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../domain/entities/account.dart';
import '../../domain/repositories/account_repository.dart';

part 'accounts_state.dart';

class AccountsCubit extends Cubit<AccountsState> {
  final AccountRepository _repository;

  AccountsCubit(this._repository) : super(const AccountsLoading());

  Future<void> load() async {
    emit(const AccountsLoading());
    final result = await _repository.loadAccounts();
    emit(switch (result) {
      Ok(:final value) => AccountsLoaded(value),
      Err(:final failure) => AccountsFailed(failure.message),
    });
  }
}
