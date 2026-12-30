import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartspend_mobile/data/repositories/local_smartspend_repository.dart';
import 'package:smartspend_mobile/data/repositories/service_exception.dart';
import 'package:smartspend_mobile/domain/models/agent_models.dart';
import 'package:smartspend_mobile/domain/models/enums.dart';
import 'package:smartspend_mobile/domain/models/transaction.dart';
import 'package:smartspend_mobile/domain/utils/date_utils.dart';

void main() {
  late LocalSmartSpendRepository repo;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    repo = LocalSmartSpendRepository(prefs: prefs);
  });

  group('LocalSmartSpendRepository', () {
    test(
      'signUp seeds 11 default categories and enforces constraints',
      () async {
        final profile = await repo.signUp(
          fullName: 'Rina Mahasiswa',
          email: 'rina@kampus.ac.id',
          password: 'password123',
        );
        expect(profile.onboardingCompleted, isFalse);

        final cats = await repo.listCategories();
        expect(cats.length, 11);
        expect(cats.where((c) => c.type == TransactionType.income).length, 4);
        expect(cats.where((c) => c.type == TransactionType.expense).length, 7);

        // Cannot delete default category
        await expectLater(
          () => repo.deleteCategory(cats.first.id),
          throwsA(
            isA<ServiceException>().having((e) => e.statusCode, 'status', 409),
          ),
        );

        // Custom category can be created, then blocked from delete when used
        final custom = await repo.createCategory(
          name: 'Langganan Jurnal',
          type: TransactionType.expense,
        );
        final today = getTodayIsoDate();
        final tx = await repo.createTransaction(
          type: TransactionType.expense,
          categoryId: custom.id,
          amount: 35000,
          description: 'Akses jurnal',
          transactionDate: today,
        );

        await expectLater(
          () => repo.deleteCategory(custom.id),
          throwsA(
            isA<ServiceException>().having((e) => e.statusCode, 'status', 409),
          ),
        );

        // After removing transaction, custom category can be deleted
        await repo.deleteTransaction(tx.id);
        await repo.deleteCategory(custom.id);
        final after = await repo.listCategories();
        expect(after.any((c) => c.id == custom.id), isFalse);
      },
    );

    test('enforces duplicate budget 409 conflict', () async {
      await repo.signUp(
        fullName: 'Doni',
        email: 'doni@kampus.ac.id',
        password: 'password123',
      );
      final expenseCats = await repo.listCategories(
        type: TransactionType.expense,
      );
      final cat = expenseCats.first;

      await repo.createBudget(
        categoryId: cat.id,
        limitAmount: 500000,
        periodStart: '2026-12-01',
        periodEnd: '2026-12-31',
      );

      await expectLater(
        () => repo.createBudget(
          categoryId: cat.id,
          limitAmount: 600000,
          periodStart: '2026-12-01',
          periodEnd: '2026-12-31',
        ),
        throwsA(
          isA<ServiceException>().having((e) => e.statusCode, 'status', 409),
        ),
      );
    });

    test(
      'demo seed includes all statuses, atomic approval, and idempotency',
      () async {
        final demo = await repo.signInDemo();
        expect(demo.fullName, 'Budi Santoso');
        expect(demo.onboardingCompleted, isTrue);

        final month = getCurrentMonthValue();
        final budgets = await repo.listBudgetsWithUsage(month);
        expect(budgets.summary.overCount, greaterThanOrEqualTo(1));
        expect(budgets.summary.warningCount, greaterThanOrEqualTo(1));
        expect(budgets.summary.safeCount, greaterThanOrEqualTo(1));

        final txs = await repo.listTransactions(const TransactionFilter());
        expect(txs.transactions.isNotEmpty, isTrue);

        final pending = await repo.listAgentActions(
          status: ActionStatus.pending,
        );
        expect(pending.length, 1);

        final actionId = pending.first.id;
        final approved = await repo.approveAgentBudgetAction(actionId);
        expect(approved.action.status, ActionStatus.executed);
        expect(approved.appliedCount, 3);

        // Double-approve fails with 409 ALREADY_PROCESSED
        await expectLater(
          () => repo.approveAgentBudgetAction(actionId),
          throwsA(
            isA<ServiceException>()
                .having((e) => e.statusCode, 'status', 409)
                .having((e) => e.code, 'code', 'ALREADY_PROCESSED'),
          ),
        );
      },
    );

    test('rejects stale proposal when budget limit changed', () async {
      await repo.signUp(
        fullName: 'Sari',
        email: 'sari@kampus.ac.id',
        password: 'password123',
      );
      final expenseCats = await repo.listCategories(
        type: TransactionType.expense,
      );
      final cat = expenseCats.first;

      final budget = await repo.createBudget(
        categoryId: cat.id,
        limitAmount: 500000,
        periodStart: '2026-12-01',
        periodEnd: '2026-12-31',
      );

      final session = await repo.createAgentSession('Atur ulang budget');
      final action = await repo.createPendingBudgetProposal(
        sessionId: session.id,
        payload: BudgetProposalPayload(
          periodStart: '2026-12-01',
          periodEnd: '2026-12-31',
          summary: 'Usulan perubahan budget',
          items: <BudgetProposalItem>[
            BudgetProposalItem(
              categoryId: cat.id,
              categoryName: cat.name,
              currentLimit: 500000,
              proposedLimit: 450000,
              difference: -50000,
            ),
          ],
        ),
      );

      // Mutate budget before approval -> proposal becomes stale
      await repo.updateBudget(
        id: budget.id,
        limitAmount: 650000,
        periodStart: '2026-12-01',
        periodEnd: '2026-12-31',
      );

      await expectLater(
        () => repo.approveAgentBudgetAction(action.id),
        throwsA(
          isA<ServiceException>().having(
            (e) => e.code,
            'code',
            'STALE_PROPOSAL',
          ),
        ),
      );

      final rejected = await repo.rejectAgentBudgetAction(action.id);
      expect(rejected.status, ActionStatus.rejected);
    });
  });
}
