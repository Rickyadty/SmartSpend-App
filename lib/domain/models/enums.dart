/// Core domain enumerations matching SmartSpend database constraints.
enum TransactionType {
  income('income'),
  expense('expense');

  const TransactionType(this.value);
  final String value;

  static TransactionType fromValue(String raw) {
    return switch (raw) {
      'income' => TransactionType.income,
      'expense' => TransactionType.expense,
      _ => throw FormatException('Jenis transaksi tidak dikenal: $raw'),
    };
  }
}

enum ActionStatus {
  pending('pending'),
  approved('approved'),
  rejected('rejected'),
  cancelled('cancelled'),
  executed('executed'),
  failed('failed');

  const ActionStatus(this.value);
  final String value;

  static ActionStatus fromValue(String raw) {
    return switch (raw) {
      'pending' => ActionStatus.pending,
      'approved' => ActionStatus.approved,
      'rejected' => ActionStatus.rejected,
      'cancelled' => ActionStatus.cancelled,
      'executed' => ActionStatus.executed,
      'failed' => ActionStatus.failed,
      _ => throw FormatException('Status aksi tidak dikenal: $raw'),
    };
  }
}

enum AgentSessionStatus {
  running('running'),
  completed('completed'),
  failed('failed');

  const AgentSessionStatus(this.value);
  final String value;

  static AgentSessionStatus fromValue(String raw) {
    return switch (raw) {
      'running' => AgentSessionStatus.running,
      'completed' => AgentSessionStatus.completed,
      'failed' => AgentSessionStatus.failed,
      _ => throw FormatException('Status sesi AI tidak dikenal: $raw'),
    };
  }
}

enum BudgetStatus { safe, warning, over }

/// Safely parses numeric values returned by PostgREST (`num` or numeric `String`).
double parseNumeric(Object? raw, {double fallback = 0}) {
  if (raw == null) {
    return fallback;
  }
  if (raw is num) {
    return raw.isFinite ? raw.toDouble() : fallback;
  }
  if (raw is String) {
    final parsed = double.tryParse(raw.trim());
    if (parsed != null && parsed.isFinite) {
      return parsed;
    }
  }
  return fallback;
}
