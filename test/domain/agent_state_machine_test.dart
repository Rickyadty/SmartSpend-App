import 'package:flutter_test/flutter_test.dart';
import 'package:smartspend_mobile/domain/agent/state_machine.dart';
import 'package:smartspend_mobile/domain/models/agent_models.dart';
import 'package:smartspend_mobile/domain/models/enums.dart';

void main() {
  const payload = BudgetProposalPayload(
    periodStart: '2026-12-01',
    periodEnd: '2026-12-31',
    summary: 'Penyesuaian budget makan',
    items: <BudgetProposalItem>[
      BudgetProposalItem(
        categoryId: 'cat-1',
        categoryName: 'Makan & Minum',
        currentLimit: 600000,
        proposedLimit: 550000,
        difference: -50000,
      ),
    ],
  );

  group('agent state machine', () {
    test('enforces valid and terminal transitions', () {
      expect(
        canTransitionActionStatus(ActionStatus.pending, ActionStatus.approved),
        isTrue,
      );
      expect(
        canTransitionActionStatus(ActionStatus.pending, ActionStatus.rejected),
        isTrue,
      );
      expect(
        canTransitionActionStatus(ActionStatus.pending, ActionStatus.executed),
        isFalse,
      );
      expect(
        canTransitionActionStatus(ActionStatus.executed, ActionStatus.approved),
        isFalse,
      );
      expect(
        canTransitionActionStatus(ActionStatus.rejected, ActionStatus.approved),
        isFalse,
      );
    });

    test('detects fresh vs stale proposals accurately', () {
      final now = DateTime.utc(2026, 12, 29);

      expect(
        isProposalStale(
          payload: payload,
          createdAt: now.subtract(const Duration(days: 2)).toIso8601String(),
          currentBudgetsByCategory: <String, double>{'cat-1': 600000},
          validExpenseCategoryIds: <String>{'cat-1'},
          now: now,
        ).stale,
        isFalse,
      );

      // Older than 7 days
      expect(
        isProposalStale(
          payload: payload,
          createdAt: now.subtract(const Duration(days: 8)).toIso8601String(),
          currentBudgetsByCategory: <String, double>{'cat-1': 600000},
          validExpenseCategoryIds: <String>{'cat-1'},
          now: now,
        ).stale,
        isTrue,
      );

      // Category removed
      expect(
        isProposalStale(
          payload: payload,
          createdAt: now.subtract(const Duration(hours: 1)).toIso8601String(),
          currentBudgetsByCategory: <String, double>{'cat-1': 600000},
          validExpenseCategoryIds: <String>{},
          now: now,
        ).stale,
        isTrue,
      );

      // Budget limit changed in DB
      expect(
        isProposalStale(
          payload: payload,
          createdAt: now.subtract(const Duration(hours: 1)).toIso8601String(),
          currentBudgetsByCategory: <String, double>{'cat-1': 700000},
          validExpenseCategoryIds: <String>{'cat-1'},
          now: now,
        ).stale,
        isTrue,
      );
    });
  });
}
