import '../models/budget.dart';
import '../models/category.dart';
import '../models/enums.dart';
import '../models/transaction.dart';
import '../utils/currency.dart';

double _roundOneDecimal(double value) => (value * 10).round() / 10.0;

/// Determines budget status using integer cents.
/// Aman (< 80%), Hampir habis (>= 80% and <= 100%), Terlewat (> 100%).
BudgetStatus getBudgetStatus(int spentCents, int limitCents) {
  if (spentCents > limitCents) {
    return BudgetStatus.over;
  }
  if (limitCents > 0 && spentCents * 100 >= limitCents * 80) {
    return BudgetStatus.warning;
  }
  return BudgetStatus.safe;
}

int _statusOrder(BudgetStatus status) {
  return switch (status) {
    BudgetStatus.over => 0,
    BudgetStatus.warning => 1,
    BudgetStatus.safe => 2,
  };
}

/// Calculates usage, remaining amount, percentage, and status for each budget.
({List<BudgetUsageItem> items, BudgetOverviewSummary summary})
calculateBudgetUsage(
  List<BudgetModel> budgets,
  List<TransactionModel> transactions,
  List<CategoryModel> categories,
) {
  final categoryNameMap = <String, String>{
    for (final cat in categories) cat.id: cat.name,
  };

  var totalLimitCents = 0;
  var totalSpentCents = 0;
  var safeCount = 0;
  var warningCount = 0;
  var overCount = 0;

  final items = budgets.map((budget) {
    final limitCents = toCents(budget.limitAmount).abs();
    var spentCents = 0;

    for (final tx in transactions) {
      if (tx.type != TransactionType.expense) {
        continue;
      }
      if (tx.categoryId != budget.categoryId) {
        continue;
      }
      if (tx.transactionDate.compareTo(budget.periodStart) < 0 ||
          tx.transactionDate.compareTo(budget.periodEnd) > 0) {
        continue;
      }
      spentCents += toCents(tx.amount).abs();
    }

    final remainingCents = limitCents - spentCents;
    final usagePercentage = limitCents > 0
        ? _roundOneDecimal((spentCents * 100) / limitCents)
        : 0.0;
    final status = getBudgetStatus(spentCents, limitCents);

    totalLimitCents += limitCents;
    totalSpentCents += spentCents;
    switch (status) {
      case BudgetStatus.safe:
        safeCount += 1;
      case BudgetStatus.warning:
        warningCount += 1;
      case BudgetStatus.over:
        overCount += 1;
    }

    return BudgetUsageItem(
      id: budget.id,
      categoryId: budget.categoryId,
      categoryName: categoryNameMap[budget.categoryId] ?? 'Tanpa Kategori',
      limitAmount: fromCents(limitCents),
      spentAmount: fromCents(spentCents),
      remainingAmount: fromCents(remainingCents),
      usagePercentage: usagePercentage,
      status: status,
      periodStart: budget.periodStart,
      periodEnd: budget.periodEnd,
    );
  }).toList();

  items.sort((a, b) {
    final orderDiff = _statusOrder(a.status).compareTo(_statusOrder(b.status));
    if (orderDiff != 0) {
      return orderDiff;
    }
    final pctDiff = b.usagePercentage.compareTo(a.usagePercentage);
    if (pctDiff != 0) {
      return pctDiff;
    }
    return a.categoryName.toLowerCase().compareTo(b.categoryName.toLowerCase());
  });

  final overallUsagePercentage = totalLimitCents > 0
      ? _roundOneDecimal((totalSpentCents * 100) / totalLimitCents)
      : 0.0;

  return (
    items: items,
    summary: BudgetOverviewSummary(
      totalLimit: fromCents(totalLimitCents),
      totalSpent: fromCents(totalSpentCents),
      totalRemaining: fromCents(totalLimitCents - totalSpentCents),
      overallUsagePercentage: overallUsagePercentage,
      safeCount: safeCount,
      warningCount: warningCount,
      overCount: overCount,
    ),
  );
}

/// Aggregates expense transactions by category with 1-decimal share percentages.
List<CategoryExpenseBreakdownItem> calculateExpenseBreakdown(
  List<TransactionModel> transactions,
  List<CategoryModel> categories,
) {
  final categoryNameMap = <String, String>{
    for (final cat in categories) cat.id: cat.name,
  };

  var totalExpenseCents = 0;
  final grouped = <String, ({int cents, int count})>{};

  for (final tx in transactions) {
    if (tx.type != TransactionType.expense) {
      continue;
    }
    final cents = toCents(tx.amount).abs();
    totalExpenseCents += cents;
    final prev = grouped[tx.categoryId] ?? (cents: 0, count: 0);
    grouped[tx.categoryId] = (cents: prev.cents + cents, count: prev.count + 1);
  }

  final items = <CategoryExpenseBreakdownItem>[];
  for (final entry in grouped.entries) {
    final percentage = totalExpenseCents > 0
        ? _roundOneDecimal((entry.value.cents * 100) / totalExpenseCents)
        : 0.0;
    items.add(
      CategoryExpenseBreakdownItem(
        categoryId: entry.key,
        categoryName: categoryNameMap[entry.key] ?? 'Tanpa Kategori',
        totalAmount: fromCents(entry.value.cents),
        percentage: percentage,
        transactionCount: entry.value.count,
      ),
    );
  }

  items.sort((a, b) {
    final diff = b.totalAmount.compareTo(a.totalAmount);
    if (diff != 0) {
      return diff;
    }
    return a.categoryName.toLowerCase().compareTo(b.categoryName.toLowerCase());
  });

  return items;
}
