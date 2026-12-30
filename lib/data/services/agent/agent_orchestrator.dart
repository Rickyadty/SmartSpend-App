import '../../../core/config/app_config.dart';
import '../../../domain/models/agent_models.dart';
import '../../../domain/models/enums.dart';
import '../../../domain/utils/date_utils.dart';
import '../../repositories/smartspend_repository.dart';
import '../settings_storage.dart';
import 'agent_prompts.dart';
import 'agent_tool_executor.dart';
import 'gemini_llm_provider.dart';
import 'local_deterministic_advisor.dart';

const int maxToolIterations = 6;

class AgentWorkflowResult {
  const AgentWorkflowResult({
    required this.sessionId,
    required this.response,
    required this.steps,
    required this.proposals,
    this.isUnavailable = false,
    this.usedLocalAdvisor = false,
  });

  final String sessionId;
  final String response;
  final List<AgentStepLog> steps;
  final List<AgentAction> proposals;
  final bool isUnavailable;
  final bool usedLocalAdvisor;
}

/// Orchestrates the SmartSpend AI tool-calling loop with strict allowlisting,
/// human-in-the-loop proposal saving, and offline deterministic fallback.
class SmartSpendAgentOrchestrator {
  SmartSpendAgentOrchestrator({
    required SmartSpendRepository repository,
    required this._settingsStorage,
    this._overrideProvider,
  }) : _repository = repository,
       _toolExecutor = AgentToolExecutor(repository: repository),
       _localAdvisor = LocalDeterministicAdvisor(
         repository: repository,
         toolExecutor: AgentToolExecutor(repository: repository),
       );

  final SmartSpendRepository _repository;
  final SettingsStorage _settingsStorage;
  final LlmProvider? _overrideProvider;
  final AgentToolExecutor _toolExecutor;
  final LocalDeterministicAdvisor _localAdvisor;

  bool get isLiveGeminiConfigured =>
      _overrideProvider != null || _settingsStorage.isGeminiConfigured;

  /// Exposed for unit testing the exact Gemini tool-calling loop.
  Future<
    ({
      String responseText,
      List<AgentStepLog> steps,
      List<AgentAction> proposals,
    })
  >
  runAgentLoop({
    required String instruction,
    required String sessionId,
    required LlmProvider provider,
    required String todayIso,
    required String currentMonth,
  }) async {
    final systemInstruction = buildSystemInstruction(todayIso, currentMonth);
    final contents = <Map<String, dynamic>>[
      <String, dynamic>{
        'role': 'user',
        'parts': <Map<String, dynamic>>[
          <String, dynamic>{'text': instruction},
        ],
      },
    ];

    final steps = <AgentStepLog>[];
    final proposals = <AgentAction>[];

    for (var iteration = 0; iteration < maxToolIterations; iteration++) {
      final turn = await provider.generateTurn(
        systemInstruction: systemInstruction,
        contents: contents,
      );

      if (turn.functionCalls.isEmpty) {
        final fallbackText = proposals.isNotEmpty
            ? 'Proposal budget sudah disusun dan menunggu persetujuan Anda pada kartu di bawah.'
            : 'Tidak ada informasi tambahan yang bisa ditampilkan.';
        return (
          responseText: turn.text.isNotEmpty ? turn.text : fallbackText,
          steps: steps,
          proposals: proposals,
        );
      }

      // Preserve original raw model content parts (including thoughtSignature).
      contents.add(turn.rawModelContent);

      final responseParts = <Map<String, dynamic>>[];
      for (final call in turn.functionCalls) {
        final result = await _toolExecutor.execute(
          toolName: call.name,
          rawArgs: call.args,
          sessionId: sessionId,
        );
        steps.add(result.step);
        if (result.createdProposal != null) {
          proposals.add(result.createdProposal!);
        }

        responseParts.add(<String, dynamic>{
          'functionResponse': <String, dynamic>{
            if (call.id != null) 'id': call.id,
            'name': call.name,
            'response': result.ok
                ? (result.data ?? <String, dynamic>{'ok': true})
                : <String, dynamic>{
                    'error': result.error ?? 'Tool gagal dijalankan.',
                  },
          },
        });
      }

      contents.add(<String, dynamic>{'role': 'user', 'parts': responseParts});
    }

    return (
      responseText: proposals.isNotEmpty
          ? 'Saya telah menyiapkan proposal budget berdasarkan data Anda. '
                'Silakan tinjau kartu proposal dan tekan Setujui jika sudah sesuai.'
          : 'Batas langkah analisis tercapai. Silakan perjelas permintaan Anda '
                'atau coba pertanyaan yang lebih ringkas.',
      steps: steps,
      proposals: proposals,
    );
  }

  Future<AgentWorkflowResult> runWorkflow(String rawInstruction) async {
    final instruction = rawInstruction.trim();
    final session = await _repository.createAgentSession(instruction);
    final todayIso = getTodayIsoDate();
    final currentMonth = getCurrentMonthValue();

    // If no Gemini key (and no test provider), use deterministic local advisor.
    final LlmProvider? provider =
        _overrideProvider ??
        (_settingsStorage.isGeminiConfigured
            ? GeminiHttpLlmProvider(
                apiKey: _settingsStorage.effectiveGeminiApiKey,
              )
            : null);

    if (provider == null) {
      try {
        final localResult = await _localAdvisor.run(
          instruction: instruction,
          sessionId: session.id,
          currentMonth: currentMonth,
        );
        await _repository.updateAgentSession(
          sessionId: session.id,
          status: AgentSessionStatus.completed,
          response: localResult.responseText,
        );
        return AgentWorkflowResult(
          sessionId: session.id,
          response: localResult.responseText,
          steps: localResult.steps,
          proposals: localResult.proposals,
          usedLocalAdvisor: true,
        );
      } catch (_) {
        await _repository.updateAgentSession(
          sessionId: session.id,
          status: AgentSessionStatus.failed,
          response: AppConfig.aiUnavailableMessage,
        );
        return AgentWorkflowResult(
          sessionId: session.id,
          response: AppConfig.aiUnavailableMessage,
          steps: const <AgentStepLog>[],
          proposals: const <AgentAction>[],
          isUnavailable: true,
        );
      }
    }

    try {
      final result = await runAgentLoop(
        instruction: instruction,
        sessionId: session.id,
        provider: provider,
        todayIso: todayIso,
        currentMonth: currentMonth,
      );
      await _repository.updateAgentSession(
        sessionId: session.id,
        status: AgentSessionStatus.completed,
        response: result.responseText,
      );
      return AgentWorkflowResult(
        sessionId: session.id,
        response: result.responseText,
        steps: result.steps,
        proposals: result.proposals,
      );
    } on AiUnavailableError {
      await _repository.updateAgentSession(
        sessionId: session.id,
        status: AgentSessionStatus.failed,
        response: AppConfig.aiUnavailableMessage,
      );
      return AgentWorkflowResult(
        sessionId: session.id,
        response: AppConfig.aiUnavailableMessage,
        steps: const <AgentStepLog>[],
        proposals: const <AgentAction>[],
        isUnavailable: true,
      );
    } catch (_) {
      await _repository.updateAgentSession(
        sessionId: session.id,
        status: AgentSessionStatus.failed,
        response: 'Terjadi kegagalan saat memproses permintaan.',
      );
      return AgentWorkflowResult(
        sessionId: session.id,
        response: AppConfig.aiUnavailableMessage,
        steps: const <AgentStepLog>[],
        proposals: const <AgentAction>[],
        isUnavailable: true,
      );
    }
  }
}
