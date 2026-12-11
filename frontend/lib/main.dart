import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/config/app_config.dart';
import 'core/network/api_client.dart';
import 'core/network/token_store.dart';
import 'core/theme/app_theme.dart';
import 'core/viewmodels/settings_view_model.dart';
import 'features/auth/repositories/auth_repository.dart';
import 'features/auth/viewmodels/auth_view_model.dart';
import 'features/auth/views/auth_screen.dart';
import 'features/expenses/repositories/api_expense_repository.dart';
import 'features/expenses/repositories/demo_expense_repository.dart';
import 'features/expenses/viewmodels/expense_view_model.dart';
import 'features/dashboard/views/dashboard_screen.dart';
import 'features/expenses/views/expenses_screen.dart';
import 'features/budgets/views/budgets_screen.dart';
import 'features/assistant/views/assistant_screen.dart';
import 'features/settings/views/settings_screen.dart';
import 'core/widgets/app_scaffold.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final api = ApiClient();
  final tokens = const TokenStore();
  final auth = AuthViewModel(AuthRepository(api, tokens));
  await auth.restore();
  final settings = SettingsViewModel();
  await settings.load();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider.value(value: settings),
        Provider.value(value: api),
        ChangeNotifierProxyProvider<AuthViewModel, ExpenseViewModel>(
          create: (_) => ExpenseViewModel(
            demoRepository: DemoExpenseRepository(),
            apiRepository: ApiExpenseRepository(api),
            demo: AppConfig.demoMode || auth.isDemo,
          ),
          update: (_, auth, expenses) =>
              expenses!..setDemoMode(auth.isDemo || !auth.isAuthenticated),
        ),
      ],
      child: const SmartExpenseApp(),
    ),
  );
}

class SmartExpenseApp extends StatefulWidget {
  const SmartExpenseApp({super.key});
  @override
  State<SmartExpenseApp> createState() => _SmartExpenseAppState();
}

class _SmartExpenseAppState extends State<SmartExpenseApp> {
  late final GoRouter _router;
  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthViewModel>();
    _router = GoRouter(
      initialLocation: auth.isAuthenticated ? '/' : '/login',
      refreshListenable: auth,
      redirect: (context, state) {
        final open = state.matchedLocation == '/login' ||
            state.matchedLocation == '/register';
        if (!auth.isAuthenticated && !open) return '/login';
        if (auth.isAuthenticated && open) return '/';
        return null;
      },
      routes: [
        GoRoute(path: '/login', builder: (_, __) => const AuthScreen()),
        GoRoute(
          path: '/register',
          builder: (_, __) => const AuthScreen(register: true),
        ),
        GoRoute(
          path: '/',
          builder: (_, __) =>
              const AppScaffold(location: '/', child: DashboardScreen()),
        ),
        GoRoute(
          path: '/expenses',
          builder: (_, __) =>
              const AppScaffold(location: '/expenses', child: ExpensesScreen()),
        ),
        GoRoute(
          path: '/budgets',
          builder: (_, __) =>
              const AppScaffold(location: '/budgets', child: BudgetsScreen()),
        ),
        GoRoute(
          path: '/assistant',
          builder: (_, __) => const AppScaffold(
            location: '/assistant',
            child: AssistantScreen(),
          ),
        ),
        GoRoute(
          path: '/settings',
          builder: (_, __) =>
              const AppScaffold(location: '/settings', child: SettingsScreen()),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Consumer<SettingsViewModel>(
        builder: (context, settings, _) => MaterialApp.router(
          title: 'SmartExpense',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: settings.themeMode,
          locale: settings.locale,
          supportedLocales: const [Locale('en'), Locale('fr'), Locale('ar')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          routerConfig: _router,
        ),
      );
}
