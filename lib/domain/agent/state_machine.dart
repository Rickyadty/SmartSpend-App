import '../models/agent_models.dart';
import '../models/enums.dart';
import '../utils/currency.dart';

/// Explicit approval state machine matching SmartSpend backend rules.
const Map<ActionStatus, List<ActionStatus>> validActionTransitions =
    <ActionStatus, List<ActionStatus>>{
      ActionStatus.pending: <ActionStatus>[
        ActionStatus.approved,
        ActionStatus.rejected,
        ActionStatus.cancelled,
      ],
      ActionStatus.approved: <ActionStatus>[
        ActionStatus.executed,
        ActionStatus.failed,
      ],
      ActionStatus.failed: <ActionStatus>[ActionStatus.approved],
      ActionStatus.executed: <ActionStatus>[],
      ActionStatus.rejected: <ActionStatus>[],
      ActionStatus.cancelled: <ActionStatus>[],
    };

bool canTransitionActionStatus(ActionStatus from, ActionStatus to) {
  return validActionTransitions[from]?.contains(to) ?? false;
}

const Duration staleProposalMaxAge = Duration(days: 7);

class StaleCheckResult {
  const StaleCheckResult({required this.stale, this.reason});

  final bool stale;
  final String? reason;
}

/// Checks whether a proposal is stale before executing:
/// 1. Older than 7 days.
/// 2. Any proposed category was deleted or is no longer an expense category.
/// 3. Current budget limit in storage differs from proposal's `currentLimit`.
StaleCheckResult isProposalStale({
  required BudgetProposalPayload payload,
  required String createdAt,
  required Map<String, double> currentBudgetsByCategory,
  required Set<String> validExpenseCategoryIds,
  DateTime? now,
}) {
  final currentTime = now ?? DateTime.now();
  final createdDate = DateTime.tryParse(createdAt);

  if (createdDate != null &&
      currentTime.difference(createdDate) > staleProposalMaxAge) {
    return const StaleCheckResult(
      stale: true,
      reason:
          'Proposal sudah berusia lebih dari 7 hari dan dianggap usang. '
          'Silakan susun ulang proposal agar sesuai data terbaru.',
    );
  }

  for (final item in payload.items) {
    if (!validExpenseCategoryIds.contains(item.categoryId)) {
      return StaleCheckResult(
        stale: true,
        reason:
            'Kategori "${item.categoryName}" sudah tidak tersedia atau bukan '
            'kategori pengeluaran. Silakan susun ulang proposal.',
      );
    }

    final dbCurrentLimit = currentBudgetsByCategory[item.categoryId] ?? 0;
    if (toCents(dbCurrentLimit) != toCents(item.currentLimit)) {
      return StaleCheckResult(
        stale: true,
        reason:
            'Batas budget "${item.categoryName}" sudah berubah sejak proposal '
            'dibuat. Silakan susun ulang proposal berdasarkan data terbaru.',
      );
    }
  }

  return const StaleCheckResult(stale: false);
}
