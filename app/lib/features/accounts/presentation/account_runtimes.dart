import '../../account_state/presentation/cubit/account_state_cubit.dart';
import '../../alerts/presentation/cubit/alert_cubit.dart';
import '../../autopilot/presentation/autopilot.dart';
import '../../settings/presentation/cubit/settings_cubit.dart';
import '../../logs/presentation/cubit/log_cubit.dart';
import '../../session/presentation/cubit/session_cubit.dart';

class AccountRuntime {
  final SessionCubit session;
  final LogCubit log;
  final AccountStateCubit numbers;
  final AlertCubit alerts;
  final SettingsCubit settings;
  final Autopilot? autopilot; // null in tests that do not need it

  const AccountRuntime({
    required this.session,
    required this.log,
    required this.numbers,
    required this.alerts,
    required this.settings,
    this.autopilot,
  });
}

// One per account for the whole app run
class AccountRuntimes {
  final AccountRuntime Function(int userId) _create;

  AccountRuntimes(this._create);

  final _byAccount = <int, AccountRuntime>{};

  AccountRuntime of(int userId) =>
      _byAccount.putIfAbsent(userId, () => _create(userId));
}
