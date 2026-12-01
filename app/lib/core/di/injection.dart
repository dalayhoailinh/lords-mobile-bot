import 'dart:async';

import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';

import '../../features/account_state/data/repositories/account_state_repository_impl.dart';
import '../../features/account_state/domain/repositories/account_state_repository.dart';
import '../../features/account_state/presentation/cubit/account_state_cubit.dart';
import '../../features/accounts/data/datasources/account_file_source.dart';
import '../../features/alerts/presentation/alert_texts.dart';
import '../../features/alerts/presentation/cubit/alert_cubit.dart';
import '../../features/autopilot/presentation/autopilot.dart';
import '../../features/settings/data/settings_file_store.dart';
import '../../features/settings/domain/repositories/settings_store.dart';
import '../../features/settings/presentation/cubit/settings_cubit.dart';
import '../../features/logs/domain/entities/log_entry.dart';
import '../../features/accounts/data/datasources/recording_source.dart';
import '../../features/accounts/data/repositories/account_repository_impl.dart';
import '../../features/accounts/domain/repositories/account_repository.dart';
import '../../features/accounts/presentation/account_runtimes.dart';
import '../../features/accounts/presentation/cubit/accounts_cubit.dart';
import '../../features/logs/data/datasources/log_file_store.dart';
import '../../features/logs/domain/repositories/log_store.dart';
import '../../features/logs/presentation/cubit/log_cubit.dart';
import '../../features/session/data/datasources/credentials_source.dart';
import '../../features/session/data/datasources/game_key_source.dart';
import '../../features/session/data/repositories/session_repository_impl.dart';
import '../../features/session/domain/repositories/session_repository.dart';
import '../../features/session/presentation/cubit/session_cubit.dart';
import '../paths/repo_paths.dart';
import '../tables/game_tables.dart';

final getIt = GetIt.instance;

void configureDependencies(RepoPaths paths, GameTables tables) {
  getIt
    ..registerSingleton<RepoPaths>(paths)
    ..registerSingleton<GameTables>(tables)
    ..registerLazySingleton<AccountRepository>(
      () => AccountRepositoryImpl(
        AccountFileSource(paths.accounts),
        RecordingSource(paths.captures),
      ),
    )
    ..registerFactory<AccountsCubit>(
      () => AccountsCubit(getIt<AccountRepository>()),
    )
    ..registerLazySingleton<SessionRepository>(
      () => SessionRepositoryImpl(
        credentials: CredentialsSource(paths.accounts),
        gameKey: GameKeySource(paths.gameStrings),
        captures: paths.captures,
      ),
    )
    ..registerLazySingleton<LogStore>(() => LogFileStore(paths.logs))
    ..registerLazySingleton<SettingsStore>(
      () => SettingsFileStore(paths.settings),
    )
    ..registerLazySingleton<AccountStateRepository>(
      () => AccountStateRepositoryImpl(tables),
    )
    ..registerLazySingleton<AccountRuntimes>(
      () => AccountRuntimes((userId) {
        final settings = SettingsCubit(
          userId: userId,
          store: getIt<SettingsStore>(),
        );
        final session = SessionCubit(
          userId,
          getIt<SessionRepository>(),
          settings: () => settings.saved.reconnect,
        );
        final log = LogCubit(
          userId: userId,
          sessions: session.stream,
          current: session.state,
          store: getIt<LogStore>(),
        );
        final numbers = AccountStateCubit(
          repository: getIt<AccountStateRepository>(),
          statuses: session.stream,
          packets: session.packets,
        );
        return AccountRuntime(
          session: session,
          log: log,
          numbers: numbers,
          alerts: AlertCubit(
            numbers: numbers.stream,
            current: numbers.state,
            clock: Stream<void>.periodic(const Duration(seconds: 15)),
            warnBefore: () => settings.saved.shieldWarning,
            onRaised: (alert) {
              log.note(LogLevel.warning, AlertTexts.message(alert));
              unawaited(SystemSound.play(SystemSoundType.alert));
            },
          ),
          settings: settings,
          autopilot: Autopilot(
            settings: () => settings.saved,
            numbers: () => numbers.state,
            status: () => session.state,
            statuses: session.stream,
            send: session.send,
            log: log.note,
            tables: tables,
            clock: Stream<void>.periodic(const Duration(seconds: 1)),
          ),
        );
      }),
    );
}
