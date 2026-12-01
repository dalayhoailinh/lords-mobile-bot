import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/di/injection.dart';
import 'core/tables/game_tables.dart';
import 'core/theme/app_theme.dart';
import 'features/accounts/presentation/account_runtimes.dart';
import 'features/accounts/presentation/cubit/accounts_cubit.dart';
import 'features/accounts/presentation/pages/accounts_page.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    // Above MaterialApp: pages pushed by the Navigator (an account's page) must see it too.
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<GameTables>.value(value: getIt<GameTables>()),
        RepositoryProvider<AccountRuntimes>.value(
          value: getIt<AccountRuntimes>(),
        ),
      ],
      child: MaterialApp(
        title: 'Lords Mobile',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        home: BlocProvider(
          create: (_) => getIt<AccountsCubit>()..load(),
          child: const AccountsPage(),
        ),
      ),
    );
  }
}
