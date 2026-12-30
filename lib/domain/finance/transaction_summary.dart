import '../models/dashboard_data.dart';
import '../models/enums.dart';
import '../models/transaction.dart';
import '../utils/currency.dart';

/// Summarizes income, expense, and net cash flow in exact integer cents.
TransactionSummary summarizeTransactions(
  Iterable<TransactionModel> transactions,
) {
  var incomeCents = 0;
  var expenseCents = 0;
  var count = 0;

  for (final tx in transactions) {
    final cents = toCents(tx.amount).abs();
    if (tx.type == TransactionType.income) {
      incomeCents += cents;
    } else {
      expenseCents += cents;
    }
    count += 1;
  }

  return TransactionSummary(
    totalIncome: fromCents(incomeCents),
    totalExpense: fromCents(expenseCents),
    netCashFlow: fromCents(incomeCents - expenseCents),
    count: count,
  );
}
