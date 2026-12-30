import 'budget.dart';
import 'transaction.dart';

class TransactionSummary {
  const TransactionSummary({
    required this.totalIncome,
    required this.totalExpense,
    required this.netCashFlow,
    required this.count,
  });

  const TransactionSummary.empty()
    : totalIncome = 0,
      totalExpense = 0,
      netCashFlow = 0,
      count = 0;

  final double totalIncome;
  final double totalExpense;
  final double netCashFlow;
  final int count;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'totalIncome': totalIncome,
      'totalExpense': totalExpense,
      'netCashFlow': netCashFlow,
      'count': count,
    };
  }
}

class DashboardProfileSummary {
  const DashboardProfileSummary({
    required this.fullName,
    required this.monthlyAllowance,
  });

  final String fullName;
  final double monthlyAllowance;

  String get displayName =>
      fullName.trim().isEmpty ? 'Mahasiswa' : fullName.trim();
}

class DashboardData {
  const DashboardData({
    required this.period,
    required this.periodStart,
    required this.periodEnd,
    required this.profile,
    required this.summary,
    required this.budgetItems,
    required this.budgetSummary,
    required this.expenseBreakdown,
    required this.recentTransactions,
  });

  final String period;
  final String periodStart;
  final String periodEnd;
  final DashboardProfileSummary profile;
  final TransactionSummary summary;
  final List<BudgetUsageItem> budgetItems;
  final BudgetOverviewSummary budgetSummary;
  final List<CategoryExpenseBreakdownItem> expenseBreakdown;
  final List<TransactionModel> recentTransactions;
}
