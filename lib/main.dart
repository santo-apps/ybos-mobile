import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/network/api_client.dart';
import 'core/storage/secure_storage.dart';
import 'core/theme/app_theme.dart';
import 'providers/assets_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/config_provider.dart';
import 'providers/crm_sales_provider.dart';
import 'providers/finance_provider.dart';
import 'providers/hrms_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/procurement_provider.dart';
import 'providers/projects_provider.dart';
import 'providers/reimbursement_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/shell/app_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const YbosApp());
}

class YbosApp extends StatefulWidget {
  const YbosApp({
    super.key,
    this.apiClient,
    this.storageService,
  });

  final ApiClient? apiClient;
  final SecureStorageService? storageService;

  @override
  State<YbosApp> createState() => _YbosAppState();
}

class _YbosAppState extends State<YbosApp> {
  late final ApiClient _apiClient;
  late final SecureStorageService _storage;

  @override
  void initState() {
    super.initState();
    _apiClient = widget.apiClient ?? ApiClient();
    _storage = widget.storageService ?? SecureStorageService();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: _apiClient),
        Provider<SecureStorageService>.value(value: _storage),
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(
            apiClient: _apiClient,
            storage: _storage,
          )..bootstrap(),
        ),
        ChangeNotifierProxyProvider<AuthProvider, NotificationProvider>(
          create: (_) => NotificationProvider(_apiClient),
          update: (_, auth, prev) => (prev ?? NotificationProvider(_apiClient))
            ..syncAuth(auth),
        ),
        ChangeNotifierProxyProvider<AuthProvider, HrmsProvider>(
          create: (_) => HrmsProvider(_apiClient),
          update: (_, auth, prev) =>
              (prev ?? HrmsProvider(_apiClient))..syncAuth(auth),
        ),
        ChangeNotifierProxyProvider<AuthProvider, ReimbursementProvider>(
          create: (_) => ReimbursementProvider(_apiClient),
          update: (_, auth, prev) =>
              (prev ?? ReimbursementProvider(_apiClient))..syncAuth(auth),
        ),
        ChangeNotifierProxyProvider<AuthProvider, ProjectsProvider>(
          create: (_) => ProjectsProvider(_apiClient),
          update: (_, auth, prev) =>
              (prev ?? ProjectsProvider(_apiClient))..syncAuth(auth),
        ),
        ChangeNotifierProxyProvider<AuthProvider, FinanceProvider>(
          create: (_) => FinanceProvider(_apiClient),
          update: (_, auth, prev) =>
              (prev ?? FinanceProvider(_apiClient))..syncAuth(auth),
        ),
        ChangeNotifierProxyProvider<AuthProvider, ProcurementProvider>(
          create: (_) => ProcurementProvider(_apiClient),
          update: (_, auth, prev) =>
              (prev ?? ProcurementProvider(_apiClient))..syncAuth(auth),
        ),
        ChangeNotifierProxyProvider2<AuthProvider, ProcurementProvider,
            AssetsProvider>(
          create: (_) => AssetsProvider(_apiClient),
          update: (_, auth, procurement, prev) =>
              (prev ?? AssetsProvider(_apiClient))
                ..syncAuth(auth)
                ..linkProcurement(procurement),
        ),
        ChangeNotifierProxyProvider<AuthProvider, CrmSalesProvider>(
          create: (_) => CrmSalesProvider(_apiClient),
          update: (_, auth, prev) =>
              (prev ?? CrmSalesProvider(_apiClient))..syncAuth(auth),
        ),
        ChangeNotifierProxyProvider<AuthProvider, ConfigProvider>(
          create: (_) => ConfigProvider(_apiClient),
          update: (_, auth, prev) =>
              (prev ?? ConfigProvider(_apiClient))..syncAuth(auth),
        ),
      ],
      child: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          final seedColor =
              AppTheme.parseHexColor(auth.orgProfile.primaryColor);
          final Widget currentScreen = !auth.isInitialized
              ? const _BootstrapSplash(key: ValueKey('splash'))
              : auth.isAuthenticated
                  ? const AppShell(key: ValueKey('shell'))
                  : const LoginScreen(key: ValueKey('login'));

          return MaterialApp(
            title: auth.orgProfile.name,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(seedColor: seedColor),
            home: AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              switchInCurve: Curves.easeOutCubic,
              child: currentScreen,
            ),
          );
        },
      ),
    );
  }
}

class _BootstrapSplash extends StatelessWidget {
  const _BootstrapSplash({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.heroGradient),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.25),
                  ),
                ),
                child: const Icon(
                  Icons.hub_rounded,
                  size: 36,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'YBOS',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
