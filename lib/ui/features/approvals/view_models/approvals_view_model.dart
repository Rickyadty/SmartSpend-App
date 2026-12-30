import 'package:flutter/foundation.dart';

import '../../../../data/repositories/service_exception.dart';
import '../../../../data/repositories/smartspend_repository.dart';
import '../../../../domain/models/agent_models.dart';
import '../../../../domain/models/enums.dart';

enum ApprovalFilter { pending, all, executed, rejected, failed }

class ApprovalsViewModel extends ChangeNotifier {
  ApprovalsViewModel({required this._repository, required this._onDataMutated});

  final SmartSpendRepository _repository;
  final Future<void> Function() _onDataMutated;

  List<AgentAction> _actions = const <AgentAction>[];
  List<AgentAction> get actions => _actions;

  ApprovalFilter _filter = ApprovalFilter.pending;
  ApprovalFilter get filter => _filter;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  int get pendingCount =>
      _actions.where((a) => a.status == ActionStatus.pending).length;

  int countFor(ApprovalFilter target) {
    return switch (target) {
      ApprovalFilter.all => _actions.length,
      ApprovalFilter.pending =>
        _actions.where((a) => a.status == ActionStatus.pending).length,
      ApprovalFilter.executed =>
        _actions.where((a) => a.status == ActionStatus.executed).length,
      ApprovalFilter.rejected =>
        _actions.where((a) => a.status == ActionStatus.rejected).length,
      ApprovalFilter.failed =>
        _actions.where((a) => a.status == ActionStatus.failed).length,
    };
  }

  List<AgentAction> get visibleActions {
    return switch (_filter) {
      ApprovalFilter.all => _actions,
      ApprovalFilter.pending =>
        _actions.where((a) => a.status == ActionStatus.pending).toList(),
      ApprovalFilter.executed =>
        _actions.where((a) => a.status == ActionStatus.executed).toList(),
      ApprovalFilter.rejected =>
        _actions.where((a) => a.status == ActionStatus.rejected).toList(),
      ApprovalFilter.failed =>
        _actions.where((a) => a.status == ActionStatus.failed).toList(),
    };
  }

  void setFilter(ApprovalFilter filter) {
    if (_filter == filter) return;
    _filter = filter;
    notifyListeners();
  }

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _actions = await _repository.listAgentActions();
    } on ServiceException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Gagal memuat daftar proposal.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<({AgentAction? updated, String? error})> approve(
    String actionId,
  ) async {
    try {
      final result = await _repository.approveAgentBudgetAction(actionId);
      await _onDataMutated();
      return (updated: result.action, error: null);
    } on ServiceException catch (e) {
      return (updated: null, error: e.message);
    } catch (_) {
      return (
        updated: null,
        error: 'Gagal menerapkan proposal budget. Silakan coba lagi.',
      );
    }
  }

  Future<({AgentAction? updated, String? error})> reject(
    String actionId,
  ) async {
    try {
      final updated = await _repository.rejectAgentBudgetAction(actionId);
      await _onDataMutated();
      return (updated: updated, error: null);
    } on ServiceException catch (e) {
      return (updated: null, error: e.message);
    } catch (_) {
      return (
        updated: null,
        error: 'Gagal menolak proposal budget. Silakan coba lagi.',
      );
    }
  }

  void clear() {
    _actions = const <AgentAction>[];
    _filter = ApprovalFilter.pending;
    _errorMessage = null;
    notifyListeners();
  }
}
