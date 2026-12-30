import 'enums.dart';

class BudgetProposalItem {
  const BudgetProposalItem({
    required this.categoryId,
    required this.categoryName,
    required this.currentLimit,
    required this.proposedLimit,
    required this.difference,
    this.reason,
  });

  final String categoryId;
  final String categoryName;
  final double currentLimit;
  final double proposedLimit;
  final double difference;
  final String? reason;

  factory BudgetProposalItem.fromJson(Map<String, dynamic> json) {
    return BudgetProposalItem(
      categoryId: (json['category_id'] as String?) ?? '',
      categoryName: (json['category_name'] as String?) ?? 'Tanpa Kategori',
      currentLimit: parseNumeric(json['current_limit']),
      proposedLimit: parseNumeric(json['proposed_limit']),
      difference: parseNumeric(json['difference']),
      reason: json['reason'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'category_id': categoryId,
      'category_name': categoryName,
      'current_limit': currentLimit,
      'proposed_limit': proposedLimit,
      'difference': difference,
      if (reason != null && reason!.trim().isNotEmpty) 'reason': reason,
    };
  }
}

class BudgetProposalPayload {
  const BudgetProposalPayload({
    required this.periodStart,
    required this.periodEnd,
    required this.summary,
    required this.items,
    this.assumptions = const <String>[],
  });

  final String periodStart;
  final String periodEnd;
  final String summary;
  final List<String> assumptions;
  final List<BudgetProposalItem> items;

  factory BudgetProposalPayload.fromJson(Map<String, dynamic> json) {
    final rawAssumptions = json['assumptions'];
    final assumptions = rawAssumptions is List<dynamic>
        ? rawAssumptions.whereType<String>().toList()
        : const <String>[];

    final rawItems = json['items'];
    final items = rawItems is List<dynamic>
        ? rawItems
              .whereType<Map<String, dynamic>>()
              .map(BudgetProposalItem.fromJson)
              .toList()
        : const <BudgetProposalItem>[];

    return BudgetProposalPayload(
      periodStart: (json['period_start'] as String?) ?? '',
      periodEnd: (json['period_end'] as String?) ?? '',
      summary: (json['summary'] as String?) ?? 'Format payload tidak valid.',
      assumptions: assumptions,
      items: items,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'period_start': periodStart,
      'period_end': periodEnd,
      'summary': summary,
      if (assumptions.isNotEmpty) 'assumptions': assumptions,
      'items': items.map((item) => item.toJson()).toList(),
    };
  }
}

class AgentActionExecutionResult {
  const AgentActionExecutionResult({
    required this.appliedCount,
    required this.periodStart,
    required this.periodEnd,
  });

  final int appliedCount;
  final String periodStart;
  final String periodEnd;

  factory AgentActionExecutionResult.fromJson(Map<String, dynamic> json) {
    return AgentActionExecutionResult(
      appliedCount: (json['applied_count'] as num?)?.toInt() ?? 0,
      periodStart: (json['period_start'] as String?) ?? '',
      periodEnd: (json['period_end'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'applied_count': appliedCount,
      'period_start': periodStart,
      'period_end': periodEnd,
    };
  }
}

class AgentSession {
  const AgentSession({
    required this.id,
    required this.userId,
    required this.userInstruction,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.assistantResponse,
  });

  final String id;
  final String userId;
  final String userInstruction;
  final String? assistantResponse;
  final AgentSessionStatus status;
  final String createdAt;
  final String updatedAt;

  AgentSession copyWith({
    String? assistantResponse,
    AgentSessionStatus? status,
    String? updatedAt,
  }) {
    return AgentSession(
      id: id,
      userId: userId,
      userInstruction: userInstruction,
      assistantResponse: assistantResponse ?? this.assistantResponse,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory AgentSession.fromJson(Map<String, dynamic> json) {
    return AgentSession(
      id: (json['id'] as String?) ?? '',
      userId: (json['user_id'] as String?) ?? '',
      userInstruction: (json['user_instruction'] as String?) ?? '',
      assistantResponse: json['assistant_response'] as String?,
      status: AgentSessionStatus.fromValue(
        (json['status'] as String?) ?? 'running',
      ),
      createdAt: (json['created_at'] as String?) ?? '',
      updatedAt: (json['updated_at'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'user_id': userId,
      'user_instruction': userInstruction,
      'assistant_response': assistantResponse,
      'status': status.value,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}

class AgentAction {
  const AgentAction({
    required this.id,
    required this.sessionId,
    required this.userId,
    required this.actionType,
    required this.payload,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.executionResult,
    this.errorMessage,
    this.approvedAt,
    this.executedAt,
  });

  final String id;
  final String sessionId;
  final String userId;
  final String actionType;
  final BudgetProposalPayload payload;
  final ActionStatus status;
  final AgentActionExecutionResult? executionResult;
  final String? errorMessage;
  final String? approvedAt;
  final String? executedAt;
  final String createdAt;
  final String updatedAt;

  AgentAction copyWith({
    ActionStatus? status,
    AgentActionExecutionResult? executionResult,
    String? errorMessage,
    String? approvedAt,
    String? executedAt,
    String? updatedAt,
    bool clearError = false,
  }) {
    return AgentAction(
      id: id,
      sessionId: sessionId,
      userId: userId,
      actionType: actionType,
      payload: payload,
      status: status ?? this.status,
      executionResult: executionResult ?? this.executionResult,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      approvedAt: approvedAt ?? this.approvedAt,
      executedAt: executedAt ?? this.executedAt,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory AgentAction.fromJson(Map<String, dynamic> json) {
    final rawPayload = json['payload'];
    final payload = rawPayload is Map<String, dynamic>
        ? BudgetProposalPayload.fromJson(rawPayload)
        : const BudgetProposalPayload(
            periodStart: '',
            periodEnd: '',
            summary: 'Format payload proposal tidak valid.',
            items: <BudgetProposalItem>[],
          );

    final rawResult = json['execution_result'];
    final executionResult = rawResult is Map<String, dynamic>
        ? AgentActionExecutionResult.fromJson(rawResult)
        : null;

    return AgentAction(
      id: (json['id'] as String?) ?? '',
      sessionId: (json['session_id'] as String?) ?? '',
      userId: (json['user_id'] as String?) ?? '',
      actionType: (json['action_type'] as String?) ?? 'propose_budget',
      payload: payload,
      status: ActionStatus.fromValue((json['status'] as String?) ?? 'pending'),
      executionResult: executionResult,
      errorMessage: json['error_message'] as String?,
      approvedAt: json['approved_at'] as String?,
      executedAt: json['executed_at'] as String?,
      createdAt: (json['created_at'] as String?) ?? '',
      updatedAt: (json['updated_at'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'session_id': sessionId,
      'user_id': userId,
      'action_type': actionType,
      'payload': payload.toJson(),
      'status': status.value,
      'execution_result': executionResult?.toJson(),
      'error_message': errorMessage,
      'approved_at': approvedAt,
      'executed_at': executedAt,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}

enum AgentStepStatus { completed, blocked, error }

class AgentStepLog {
  const AgentStepLog({
    required this.tool,
    required this.label,
    required this.status,
    this.detail,
  });

  final String tool;
  final String label;
  final AgentStepStatus status;
  final String? detail;
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.isUser,
    required this.content,
    required this.createdAt,
    this.steps = const <AgentStepLog>[],
    this.proposals = const <AgentAction>[],
    this.isUnavailable = false,
  });

  final String id;
  final bool isUser;
  final String content;
  final DateTime createdAt;
  final List<AgentStepLog> steps;
  final List<AgentAction> proposals;
  final bool isUnavailable;

  ChatMessage copyWith({List<AgentAction>? proposals}) {
    return ChatMessage(
      id: id,
      isUser: isUser,
      content: content,
      createdAt: createdAt,
      steps: steps,
      proposals: proposals ?? this.proposals,
      isUnavailable: isUnavailable,
    );
  }
}
