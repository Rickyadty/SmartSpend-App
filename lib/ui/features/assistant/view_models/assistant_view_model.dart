import 'package:flutter/foundation.dart';

import '../../../../data/repositories/smartspend_repository.dart';
import '../../../../data/services/agent/agent_orchestrator.dart';
import '../../../../domain/models/agent_models.dart';
import '../../../../domain/models/enums.dart';
import '../../../../domain/validations/validators.dart';

class AssistantViewModel extends ChangeNotifier {
  AssistantViewModel({
    required this._repository,
    required this._orchestrator,
    required this._onApprove,
    required this._onReject,
    required this._onPendingChanged,
  });

  final SmartSpendRepository _repository;
  final SmartSpendAgentOrchestrator _orchestrator;
  final Future<({AgentAction? updated, String? error})> Function(
    String actionId,
  )
  _onApprove;
  final Future<({AgentAction? updated, String? error})> Function(
    String actionId,
  )
  _onReject;
  final Future<void> Function() _onPendingChanged;

  final List<ChatMessage> _messages = <ChatMessage>[];
  List<ChatMessage> get messages => List<ChatMessage>.unmodifiable(_messages);

  List<AgentAction> _pendingActions = const <AgentAction>[];
  List<AgentAction> get pendingActions => _pendingActions;

  bool _isSending = false;
  bool get isSending => _isSending;

  String? _formError;
  String? get formError => _formError;

  bool get isLiveGeminiConfigured => _orchestrator.isLiveGeminiConfigured;

  void notifyModeChanged() => notifyListeners();

  Future<void> loadPendingActions() async {
    try {
      _pendingActions = await _repository.listAgentActions(
        status: ActionStatus.pending,
      );
      notifyListeners();
    } catch (_) {
      // Non-fatal.
    }
  }

  Future<String?> buildRevisionPrompt(String actionId) async {
    final action = await _repository.getAgentActionById(actionId);
    if (action == null) {
      return null;
    }
    return 'Tolong revisi proposal budget untuk periode '
        '${action.payload.periodStart} s.d. ${action.payload.periodEnd}. '
        'Sesuaikan kembali batas kategori agar lebih realistis.';
  }

  Future<bool> sendInstruction(String rawText) async {
    final error = Validators.validateChatInstruction(rawText);
    if (error != null) {
      _formError = error;
      notifyListeners();
      return false;
    }

    final trimmed = rawText.trim();
    _formError = null;
    _isSending = true;
    _messages.add(
      ChatMessage(
        id: 'u-${DateTime.now().microsecondsSinceEpoch}',
        isUser: true,
        content: trimmed,
        createdAt: DateTime.now(),
      ),
    );
    notifyListeners();

    try {
      final result = await _orchestrator.runWorkflow(trimmed);
      _messages.add(
        ChatMessage(
          id: 'a-${DateTime.now().microsecondsSinceEpoch}',
          isUser: false,
          content: result.response,
          createdAt: DateTime.now(),
          steps: result.steps,
          proposals: result.proposals,
          isUnavailable: result.isUnavailable,
        ),
      );
      if (result.proposals.isNotEmpty) {
        await _onPendingChanged();
      }
      return true;
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }

  void _replaceActionInMessages(AgentAction updated) {
    for (var i = 0; i < _messages.length; i++) {
      final msg = _messages[i];
      if (msg.proposals.any((p) => p.id == updated.id)) {
        final nextProposals = msg.proposals
            .map((p) => p.id == updated.id ? updated : p)
            .toList();
        _messages[i] = msg.copyWith(proposals: nextProposals);
      }
    }
  }

  Future<String?> approveProposal(String actionId) async {
    final result = await _onApprove(actionId);
    if (result.updated != null) {
      _replaceActionInMessages(result.updated!);
      await loadPendingActions();
    }
    return result.error;
  }

  Future<String?> rejectProposal(String actionId) async {
    final result = await _onReject(actionId);
    if (result.updated != null) {
      _replaceActionInMessages(result.updated!);
      await loadPendingActions();
    }
    return result.error;
  }

  void syncProposalUpdatedFromOutside(List<AgentAction> allActions) {
    final byId = <String, AgentAction>{for (final a in allActions) a.id: a};
    for (var i = 0; i < _messages.length; i++) {
      final msg = _messages[i];
      if (msg.proposals.isEmpty) continue;
      final next = msg.proposals.map((p) => byId[p.id] ?? p).toList();
      _messages[i] = msg.copyWith(proposals: next);
    }
    _pendingActions = allActions
        .where((a) => a.status == ActionStatus.pending)
        .toList();
    notifyListeners();
  }

  void clear() {
    _messages.clear();
    _pendingActions = const <AgentAction>[];
    _formError = null;
    _isSending = false;
    notifyListeners();
  }
}
