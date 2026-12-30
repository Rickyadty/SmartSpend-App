import 'package:flutter_test/flutter_test.dart';
import 'package:smartspend_mobile/domain/finance/budget_calculations.dart';
import 'package:smartspend_mobile/domain/finance/savings_calculations.dart';
import 'package:smartspend_mobile/domain/finance/transaction_summary.dart';
import 'package:smartspend_mobile/domain/models/budget.dart';
import 'package:smartspend_mobile/domain/models/category.dart';
import 'package:smartspend_mobile/domain/models/enums.dart';
import 'package:smartspend_mobile/domain/models/transaction.dart';

void main() {
  final catMakan = const CategoryModel(
    id: 'cat-makan',
    userId: 'u1',
    name: 'Makan',
    type: TransactionType.expense,
    isDefault: true,
    createdAt: '',
  );
  final catTransport = const CategoryModel(
    id: 'cat-transport',
    userId: 'u1',
    name: 'Transportasi',
    type: TransactionType.expense,
    isDefault: true,
    createdAt: '',
  );
  final catHiburan = const CategoryModel(
    id: 'cat-hiburan',
    userId: 'u1',
    name: 'Hiburan',
    type: TransactionType.expense,
    isDefault: true,
    createdAt: '',
  );
  final catSaku = const CategoryModel(
    id: 'cat-saku',
    userId: 'u1',
    name: 'Uang Saku',
    type: TransactionType.income,
    isDefault: true,
    createdAt: '',
  );

  TransactionModel makeTx({
    required String id,
    required CategoryModel cat,
    required double amount,
    required String date,
  }) {
    return TransactionModel(
      id: id,
      userId: 'u1',
      categoryId: cat.id,
      amount: amount,
      type: cat.type,
      description: '',
      transactionDate: date,
      createdAt: '',
      updatedAt: '',
      categoryName: cat.name,
    );
  }

  group('finance calculations', () {
    test('summarizeTransactions avoids floating-point drift', () {
      final summary = summarizeTransactions(<TransactionModel>[
        makeTx(id: '1', cat: catSaku, amount: 0.1, date: '2026-12-01'),
        makeTx(id: '2', cat: catSaku, amount: 0.2, date: '2026-12-02'),
        makeTx(id: '3', cat: catMakan, amount: 0.1, date: '2026-12-03'),
      ]);
      expect(summary.totalIncome, 0.3);
      expect(summary.totalExpense, 0.1);
      expect(summary.netCashFlow, 0.2);
      expect(summary.count, 3);
    });

    test('getBudgetStatus enforces exact 80% and 100% boundaries', () {
      expect(getBudgetStatus(7990, 10000), BudgetStatus.safe);
      expect(getBudgetStatus(8000, 10000), BudgetStatus.warning);
      expect(getBudgetStatus(10000, 10000), BudgetStatus.warning);
      expect(getBudgetStatus(10001, 10000), BudgetStatus.over);
    });

    test('calculateBudgetUsage filters dates and sorts by severity', () {
      final budgets = <BudgetModel>[
        const BudgetModel(
          id: 'b-makan',
          userId: 'u1',
          categoryId: 'cat-makan',
          limitAmount: 100000,
          periodStart: '2026-12-01',
          periodEnd: '2026-12-31',
          createdAt: '',
          updatedAt: '',
        ),
        const BudgetModel(
          id: 'b-transport',
          userId: 'u1',
          categoryId: 'cat-transport',
          limitAmount: 100000,
          periodStart: '2026-12-01',
          periodEnd: '2026-12-31',
          createdAt: '',
          updatedAt: '',
        ),
        const BudgetModel(
          id: 'b-hiburan',
          userId: 'u1',
          categoryId: 'cat-hiburan',
          limitAmount: 100000,
          periodStart: '2026-12-01',
          periodEnd: '2026-12-31',
          createdAt: '',
          updatedAt: '',
        ),
      ];
      final txs = <TransactionModel>[
        makeTx(id: '1', cat: catMakan, amount: 50000, date: '2026-12-10'),
        // Outside date range -> ignored
        makeTx(id: '2', cat: catMakan, amount: 90000, date: '2026-11-30'),
        // Warning: 85%
        makeTx(id: '3', cat: catTransport, amount: 85000, date: '2026-12-12'),
        // Over: 120%
        makeTx(id: '4', cat: catHiburan, amount: 120000, date: '2026-12-15'),
      ];
      final result = calculateBudgetUsage(budgets, txs, <CategoryModel>[
        catMakan,
        catTransport,
        catHiburan,
      ]);

      expect(result.items.map((e) => e.categoryName).toList(), <String>[
        'Hiburan',
        'Transportasi',
        'Makan',
      ]);
      expect(result.summary.overCount, 1);
      expect(result.summary.warningCount, 1);
      expect(result.summary.safeCount, 1);
      expect(result.summary.totalSpent, 255000);
    });

    test('calculateExpenseBreakdown aggregates and sorts descending', () {
      final breakdown = calculateExpenseBreakdown(
        <TransactionModel>[
          makeTx(id: '1', cat: catMakan, amount: 300000, date: '2026-12-01'),
          makeTx(
            id: '2',
            cat: catTransport,
            amount: 100000,
            date: '2026-12-02',
          ),
          makeTx(id: '3', cat: catSaku, amount: 1000000, date: '2026-12-03'),
        ],
        <CategoryModel>[catMakan, catTransport, catSaku],
      );
      expect(breakdown.length, 2);
      expect(breakdown.first.categoryName, 'Makan');
      expect(breakdown.first.percentage, 75.0);
      expect(breakdown.last.percentage, 25.0);
    });

    test('calculateSavingsCapacity applies 70/30 rule and fallbacks', () {
      final fromAllowance = calculateSavingsCapacity(
        monthlyAllowance: 2000000,
        totalIncome: 0,
        totalExpense: 1000000,
        targetSavings: 600000,
      );
      expect(fromAllowance.incomeSource, IncomeSource.monthlyAllowance);
      expect(fromAllowance.projectedSurplus, 1000000);
      expect(fromAllowance.recommendedSafeSavings, 700000);
      expect(fromAllowance.isTargetFeasible, isTrue);
      expect(fromAllowance.gapToTarget, 0);

      final infeasible = calculateSavingsCapacity(
        monthlyAllowance: 0,
        totalIncome: 1500000,
        totalExpense: 1000000,
        targetSavings: 500000,
      );
      expect(infeasible.incomeSource, IncomeSource.recordedIncome);
      expect(infeasible.recommendedSafeSavings, 350000);
      expect(infeasible.isTargetFeasible, isFalse);
      expect(infeasible.gapToTarget, 150000);

      final none = calculateSavingsCapacity(
        monthlyAllowance: 0,
        totalIncome: 0,
        totalExpense: 200000,
      );
      expect(none.incomeSource, IncomeSource.none);
      expect(none.recommendedSafeSavings, 0);
    });
  });
}
