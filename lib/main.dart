import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/app_config.dart';
import 'data/repositories/local_smartspend_repository.dart';
import 'data/repositories/smartspend_repository.dart';
import 'data/repositories/supabase_smartspend_repository.dart';
import 'data/services/agent/agent_orchestrator.dart';
import 'data/services/settings_storage.dart';
import 'ui/core/routing/app_router.dart';
import 'ui/core/state/app_scope.dart';
import 'ui/core/theme/app_colors.dart';
import 'ui/core/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final settingsStorage = SettingsStorage(prefs: prefs);

  SmartSpendRepository repository;
  if (AppConfig.isSupabaseConfigured) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
    );
    repository = SupabaseSmartSpendRepository(client: Supabase.instance.client);
  } else {
    repository = LocalSmartSpendRepository(prefs: prefs);
  }

  final orchestrator = SmartSpendAgentOrchestrator(
    repository: repository,
    settingsStorage: settingsStorage,
  );

  final container = AppContainer(
    repository: repository,
    settingsStorage: settingsStorage,
    orchestrator: orchestrator,
  );

  await container.authVm.initialize();

  runApp(SmartSpendApp(container: container));
}

class SmartSpendApp extends StatefulWidget {
  const SmartSpendApp({super.key, required this.container});

  final AppContainer container;

  @override
  State<SmartSpendApp> createState() => _SmartSpendAppState();
}

class _SmartSpendAppState extends State<SmartSpendApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = createAppRouter(widget.container.authVm);
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      container: widget.container,
      child: MaterialApp.router(
        title: 'SmartSpend',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        routerConfig: _router,
        builder: (context, child) {
          return Container(
            color: AppColors.bg,
            child: child ?? const SizedBox.shrink(),
          );
        },
      ),
    );
  }
}
