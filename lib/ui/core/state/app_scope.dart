import 'package:material_ui/material_ui.dart';

import '../../../data/repositories/smartspend_repository.dart';
import '../../../data/services/agent/agent_orchestrator.dart';
import '../../../data/services/settings_storage.dart';
import '../../features/approvals/view_models/approvals_view_model.dart';
import '../../features/assistant/view_models/assistant_view_model.dart';
import '../../features/auth/view_models/auth_view_model.dart';
import '../../features/budgets/view_models/budgets_view_model.dart';
import '../../features/dashboard/view_models/dashboard_view_model.dart';
import '../../features/transactions/view_models/transactions_view_model.dart';

/// Dependency container connecting repositories, AI orchestrator, and ViewModels.
class AppContainer {
  AppContainer({
    required this.repository,
    required this.settingsStorage,
    required this.orchestrator,
    this.enableRealtimeGlass = true,
  }) {
    dashboardVm = DashboardViewModel(repository: repository);
    transactionsVm = TransactionsViewModel(
      repository: repository,
      onDataMutated: syncAfterMutation,
    );
    budgetsVm = BudgetsViewModel(
      repository: repository,
      onDataMutated: syncAfterMutation,
    );
    approvalsVm = ApprovalsViewModel(
      repository: repository,
      onDataMutated: syncAfterMutation,
    );
    assistantVm = AssistantViewModel(
      repository: repository,
      orchestrator: orchestrator,
      onApprove: approvalsVm.approve,
      onReject: approvalsVm.reject,
      onPendingChanged: syncAfterMutation,
    );
    authVm = AuthViewModel(
      repository: repository,
      onAuthenticated: () {
        syncAfterMutation();
      },
      onSignedOut: () {
        dashboardVm.clear();
        transactionsVm.clear();
        budgetsVm.clear();
        approvalsVm.clear();
        assistantVm.clear();
      },
    );
  }

  final SmartSpendRepository repository;
  final SettingsStorage settingsStorage;
  final SmartSpendAgentOrchestrator orchestrator;
  final bool enableRealtimeGlass;

  late final AuthViewModel authVm;
  late final DashboardViewModel dashboardVm;
  late final TransactionsViewModel transactionsVm;
  late final BudgetsViewModel budgetsVm;
  late final ApprovalsViewModel approvalsVm;
  late final AssistantViewModel assistantVm;

  Future<void> syncAfterMutation() async {
    await Future.wait<void>(<Future<void>>[
      dashboardVm.load(),
      transactionsVm.load(),
      budgetsVm.load(),
      approvalsVm.load(),
    ]);
    assistantVm.syncProposalUpdatedFromOutside(approvalsVm.actions);
  }

  void dispose() {
    authVm.dispose();
    dashboardVm.dispose();
    transactionsVm.dispose();
    budgetsVm.dispose();
    approvalsVm.dispose();
    assistantVm.dispose();
  }
}

class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.container, required super.child});

  final AppContainer container;

  static AppContainer of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in widget tree.');
    return scope!.container;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      container != oldWidget.container;
}
