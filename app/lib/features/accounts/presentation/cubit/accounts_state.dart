part of 'accounts_cubit.dart';

sealed class AccountsState extends Equatable {
  const AccountsState();

  @override
  List<Object?> get props => [];
}

final class AccountsLoading extends AccountsState {
  const AccountsLoading();
}

final class AccountsLoaded extends AccountsState {
  final List<Account> accounts;

  const AccountsLoaded(this.accounts);

  @override
  List<Object?> get props => [accounts];
}

final class AccountsFailed extends AccountsState {
  final String message;

  const AccountsFailed(this.message);

  @override
  List<Object?> get props => [message];
}
