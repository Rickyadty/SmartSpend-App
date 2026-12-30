import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartspend_mobile/core/config/app_config.dart';
import 'package:smartspend_mobile/data/repositories/local_smartspend_repository.dart';
import 'package:smartspend_mobile/data/services/agent/agent_orchestrator.dart';
import 'package:smartspend_mobile/data/services/agent/gemini_llm_provider.dart';
import 'package:smartspend_mobile/data/services/settings_storage.dart';
import 'package:smartspend_mobile/domain/models/agent_models.dart';
import 'package:smartspend_mobile/domain/models/enums.dart';

class _FakeLlmProvider implements LlmProvider {
  _FakeLlmProvider(this._turns);

  final List<Future<LlmTurnResult> Function(List<Map<String, dynamic>>)> _turns;
  int _index = 0;

  @override
  Future<LlmTurnResult> generateTurn({
    required String systemInstruction,
    required List<Map<String, dynamic>> contents,
  }) async {
    final fn = _turns[_index];
    _index += 1;
    return fn(contents);
  }
}

void main() {
  late LocalSmartSpendRepository repo;
  late SettingsStorage settings;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    repo = LocalSmartSpendRepository(prefs: prefs);
    settings = SettingsStorage(prefs: prefs);
    await repo.signInDemo();
  });

  group('SmartSpendAgentOrchestrator', () {
    test('runs tool loop, blocks apply_budget and unknown tool, creates pending proposal', () async {
      final expenseCats = await repo.listCategories(
        type: TransactionType.expense,
      );
      final targetCat = expenseCats.first;

      final fakeProvider = _FakeLlmProvider(
        <Future<LlmTurnResult> Function(List<Map<String, dynamic>>)>[
          (_) async => const LlmTurnResult(
            text: '',
            functionCalls: <GeminiFunctionCall>[
              GeminiFunctionCall(
                name: 'analyze_expenses',
                args: <String, dynamic>{'period': '2026-12'},
              ),
              GeminiFunctionCall(
                name: 'apply_budget',
                args: <String, dynamic>{'action_id': 'x'},
              ),
              GeminiFunctionCall(
                name: 'hack_database',
                args: <String, dynamic>{},
              ),
            ],
            rawModelContent: <String, dynamic>{
              'role': 'model',
              'parts': <Map<String, dynamic>>[
                <String, dynamic>{'text': 'calling tools'},
              ],
            },
          ),
          (_) async => LlmTurnResult(
            text: '',
            functionCalls: <GeminiFunctionCall>[
              GeminiFunctionCall(
                name: 'propose_budget',
                args: <String, dynamic>{
                  'period_start': '2027-01-01',
                  'period_end': '2027-01-31',
                  'summary':
                      'Rencana budget bulan Januari untuk menghemat biaya.',
                  'items': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'category_id': targetCat.id,
                      'proposed_limit': 500000,
                      'reason': 'Menjaga arus kas tetap sehat.',
                    },
                  ],
                },
              ),
            ],
            rawModelContent: const <String, dynamic>{
              'role': 'model',
              'parts': <Map<String, dynamic>>[
                <String, dynamic>{'text': 'proposing'},
              ],
            },
          ),
          (_) async => const LlmTurnResult(
            text: 'Proposal sudah disimpan. Silakan tekan tombol Setujui.',
            functionCalls: <GeminiFunctionCall>[],
            rawModelContent: <String, dynamic>{
              'role': 'model',
              'parts': <Map<String, dynamic>>[
                <String, dynamic>{'text': 'done'},
              ],
            },
          ),
        ],
      );

      final orchestrator = SmartSpendAgentOrchestrator(
        repository: repo,
        settingsStorage: settings,
        overrideProvider: fakeProvider,
      );

      final result = await orchestrator.runWorkflow(
        'Susun rencana anggaran Januari',
      );
      expect(result.isUnavailable, isFalse);
      expect(result.proposals.length, 1);
      expect(result.proposals.first.status, ActionStatus.pending);
      expect(
        result.steps.any(
          (s) =>
              s.tool == 'apply_budget' && s.status == AgentStepStatus.blocked,
        ),
        isTrue,
      );
      expect(
        result.steps.any(
          (s) =>
              s.tool == 'hack_database' && s.status == AgentStepStatus.blocked,
        ),
        isTrue,
      );
    });

    test(
      'returns unavailable fallback message when LLM throws AiUnavailableError',
      () async {
        final failingProvider = _FakeLlmProvider(
          <Future<LlmTurnResult> Function(List<Map<String, dynamic>>)>[
            (_) async => throw const AiUnavailableError('timeout'),
          ],
        );

        final orchestrator = SmartSpendAgentOrchestrator(
          repository: repo,
          settingsStorage: settings,
          overrideProvider: failingProvider,
        );

        final result = await orchestrator.runWorkflow('Evaluasi pengeluaran');
        expect(result.isUnavailable, isTrue);
        expect(result.response, AppConfig.aiUnavailableMessage);
      },
    );

    test(
      'local deterministic advisor generates real pending proposal offline',
      () async {
        final orchestrator = SmartSpendAgentOrchestrator(
          repository: repo,
          settingsStorage: settings,
        );

        final result = await orchestrator.runWorkflow(
          'Analisis pengeluaran saya bulan ini dan buatkan rencana anggaran bulan depan agar bisa menabung 500rb.',
        );
        expect(result.usedLocalAdvisor, isTrue);
        expect(result.isUnavailable, isFalse);
        expect(result.proposals.length, 1);
        expect(result.proposals.first.status, ActionStatus.pending);
        expect(result.proposals.first.payload.items, isNotEmpty);
        expect(
          result.steps.any((s) => s.tool == 'calculate_savings_capacity'),
          isTrue,
        );
      },
    );
  });
}
