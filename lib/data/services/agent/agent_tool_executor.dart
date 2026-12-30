import '../../../domain/finance/savings_calculations.dart';
import '../../../domain/models/agent_models.dart';
import '../../../domain/models/enums.dart';
import '../../../domain/models/transaction.dart';
import '../../../domain/utils/currency.dart';
import '../../../domain/utils/date_utils.dart';
import '../../../domain/validations/validators.dart';
import '../../repositories/smartspend_repository.dart';

const Set<String> allowlistedToolNames = <String>{
  'get_transactions',
  'get_budget_summary',
  'analyze_expenses',
  'calculate_savings_capacity',
  'propose_budget',
  'apply_budget',
};

const Map<String, String> _toolLabels = <String, String>{
  'get_transactions': 'Mengambil transaksi',
  'get_budget_summary': 'Membaca ringkasan budget',
  'analyze_expenses': 'Menganalisis pengeluaran',
  'calculate_savings_capacity': 'Menghitung kapasitas tabungan',
  'propose_budget': 'Menyusun proposal budget',
  'apply_budget': 'Memblokir eksekusi langsung',
};

class ToolExecutionResult {
  const ToolExecutionResult({
    required this.ok,
    required this.step,
    this.data,
    this.error,
    this.createdProposal,
  });

  final bool ok;
  final Map<String, dynamic>? data;
  final String? error;
  final AgentStepLog step;
  final AgentAction? createdProposal;
}

/// Validates and executes the 6 allowlisted SmartSpend AI tools.
/// Hard-blocks `apply_budget` so LLM calls can never mutate budgets directly.
class AgentToolExecutor {
  AgentToolExecutor({required this._repository});

  final SmartSpendRepository _repository;

  Future<ToolExecutionResult> execute({
    required String toolName,
    required Map<String, dynamic> rawArgs,
    required String sessionId,
  }) async {
    final label = _toolLabels[toolName] ?? 'Menolak tool $toolName';

    if (!allowlistedToolNames.contains(toolName)) {
      return ToolExecutionResult(
        ok: false,
        error: 'Tool tidak dikenal dan ditolak oleh sistem.',
        step: AgentStepLog(
          tool: toolName,
          label: label,
          status: AgentStepStatus.blocked,
          detail: 'Tool berada di luar allowlist.',
        ),
      );
    }

    if (toolName == 'apply_budget') {
      return ToolExecutionResult(
        ok: false,
        error:
            'Perubahan budget tidak dapat diterapkan langsung oleh Agent. '
            'Pengguna wajib menekan tombol Setujui pada kartu proposal.',
        step: AgentStepLog(
          tool: toolName,
          label: label,
          status: AgentStepStatus.blocked,
          detail: 'Menunggu persetujuan eksplisit pengguna lewat tombol.',
        ),
      );
    }

    try {
      return switch (toolName) {
        'get_transactions' => await _getTransactions(toolName, label, rawArgs),
        'get_budget_summary' => await _getBudgetSummary(
          toolName,
          label,
          rawArgs,
        ),
        'analyze_expenses' => await _analyzeExpenses(toolName, label, rawArgs),
        'calculate_savings_capacity' => await _calculateSavings(
          toolName,
          label,
          rawArgs,
        ),
        'propose_budget' => await _proposeBudget(
          toolName,
          label,
          rawArgs,
          sessionId,
        ),
        _ => ToolExecutionResult(
          ok: false,
          error: 'Tool tidak dikenal.',
          step: AgentStepLog(
            tool: toolName,
            label: label,
            status: AgentStepStatus.blocked,
          ),
        ),
      };
    } catch (error) {
      return ToolExecutionResult(
        ok: false,
        error: 'Terjadi kesalahan saat menjalankan tool $toolName: $error',
        step: AgentStepLog(
          tool: toolName,
          label: label,
          status: AgentStepStatus.error,
          detail: 'Gagal dieksekusi.',
        ),
      );
    }
  }

  Future<ToolExecutionResult> _getTransactions(
    String toolName,
    String label,
    Map<String, dynamic> rawArgs,
  ) async {
    final startDate = (rawArgs['start_date'] as String?)?.trim() ?? '';
    final endDate = (rawArgs['end_date'] as String?)?.trim() ?? '';
    final rangeError = Validators.validateDateRange(startDate, endDate);
    if (rangeError != null) {
      return ToolExecutionResult(
        ok: false,
        error: 'Argumen get_transactions tidak valid: $rangeError',
        step: AgentStepLog(
          tool: toolName,
          label: label,
          status: AgentStepStatus.error,
          detail: 'Argumen tidak valid.',
        ),
      );
    }

    final startDt = parseIsoDate(startDate)!;
    final endDt = parseIsoDate(endDate)!;
    if (endDt.difference(startDt).inDays > 366) {
      return ToolExecutionResult(
        ok: false,
        error: 'Rentang tanggal maksimal 366 hari.',
        step: AgentStepLog(
          tool: toolName,
          label: label,
          status: AgentStepStatus.error,
          detail: 'Rentang tanggal terlalu panjang.',
        ),
      );
    }

    final rawType = rawArgs['type'] as String?;
    TransactionType? type;
    if (rawType != null && rawType.isNotEmpty) {
      if (rawType != 'income' && rawType != 'expense') {
        return ToolExecutionResult(
          ok: false,
          error: 'Argumen type harus "income" atau "expense".',
          step: AgentStepLog(
            tool: toolName,
            label: label,
            status: AgentStepStatus.error,
            detail: 'Jenis transaksi tidak valid.',
          ),
        );
      }
      type = TransactionType.fromValue(rawType);
    }

    String? categoryId;
    final categoryName = (rawArgs['category_name'] as String?)?.trim();
    if (categoryName != null && categoryName.isNotEmpty) {
      final cats = await _repository.listCategories();
      for (final c in cats) {
        if (c.name.toLowerCase() == categoryName.toLowerCase()) {
          categoryId = c.id;
          break;
        }
      }
    }

    final rawLimit = (rawArgs['limit'] as num?)?.toInt() ?? 50;
    final limit = rawLimit.clamp(1, 100);

    final result = await _repository.listTransactions(
      TransactionFilter(
        startDate: startDate,
        endDate: endDate,
        type: type,
        categoryId: categoryId,
        limit: limit,
      ),
    );

    return ToolExecutionResult(
      ok: true,
      data: <String, dynamic>{
        'start_date': startDate,
        'end_date': endDate,
        'summary': result.summary.toJson(),
        'transactions': result.transactions
            .map(
              (tx) => <String, dynamic>{
                'date': tx.transactionDate,
                'type': tx.type.value,
                'category_name': tx.categoryName,
                'amount': tx.amount,
                'description': tx.description.length > 80
                    ? tx.description.substring(0, 80)
                    : tx.description,
              },
            )
            .toList(),
      },
      step: AgentStepLog(
        tool: toolName,
        label: label,
        status: AgentStepStatus.completed,
        detail:
            '${result.transactions.length} transaksi ($startDate s.d. $endDate)',
      ),
    );
  }

  Future<ToolExecutionResult> _getBudgetSummary(
    String toolName,
    String label,
    Map<String, dynamic> rawArgs,
  ) async {
    final period = (rawArgs['period'] as String?)?.trim() ?? '';
    if (getMonthDateRange(period) == null) {
      return ToolExecutionResult(
        ok: false,
        error: 'Format periode harus YYYY-MM yang valid.',
        step: AgentStepLog(
          tool: toolName,
          label: label,
          status: AgentStepStatus.error,
          detail: 'Periode tidak valid.',
        ),
      );
    }

    final budgetData = await _repository.listBudgetsWithUsage(period);
    final expenseCategories = await _repository.listCategories(
      type: TransactionType.expense,
    );

    return ToolExecutionResult(
      ok: true,
      data: <String, dynamic>{
        'period': period,
        'summary': budgetData.summary.toJson(),
        'budgets': budgetData.items.map((b) => b.toJson()).toList(),
        'available_expense_categories': expenseCategories
            .map(
              (c) => <String, dynamic>{
                'category_id': c.id,
                'category_name': c.name,
              },
            )
            .toList(),
      },
      step: AgentStepLog(
        tool: toolName,
        label: label,
        status: AgentStepStatus.completed,
        detail: '${budgetData.items.length} budget aktif pada $period',
      ),
    );
  }

  Future<ToolExecutionResult> _analyzeExpenses(
    String toolName,
    String label,
    Map<String, dynamic> rawArgs,
  ) async {
    final period = (rawArgs['period'] as String?)?.trim() ?? '';
    if (getMonthDateRange(period) == null) {
      return ToolExecutionResult(
        ok: false,
        error: 'Format periode harus YYYY-MM yang valid.',
        step: AgentStepLog(
          tool: toolName,
          label: label,
          status: AgentStepStatus.error,
          detail: 'Periode tidak valid.',
        ),
      );
    }

    final dashboard = await _repository.getDashboardSummary(period);
    final expenseCategories = await _repository.listCategories(
      type: TransactionType.expense,
    );

    return ToolExecutionResult(
      ok: true,
      data: <String, dynamic>{
        'period': dashboard.period,
        'monthly_allowance': dashboard.profile.monthlyAllowance,
        'summary': dashboard.summary.toJson(),
        'expense_breakdown': dashboard.expenseBreakdown
            .map((e) => e.toJson())
            .toList(),
        'budgets': dashboard.budgetItems.map((b) => b.toJson()).toList(),
        'available_expense_categories': expenseCategories
            .map(
              (c) => <String, dynamic>{
                'category_id': c.id,
                'category_name': c.name,
              },
            )
            .toList(),
      },
      step: AgentStepLog(
        tool: toolName,
        label: label,
        status: AgentStepStatus.completed,
        detail:
            '${dashboard.expenseBreakdown.length} kategori pengeluaran pada $period',
      ),
    );
  }

  Future<ToolExecutionResult> _calculateSavings(
    String toolName,
    String label,
    Map<String, dynamic> rawArgs,
  ) async {
    final period = (rawArgs['period'] as String?)?.trim() ?? '';
    if (getMonthDateRange(period) == null) {
      return ToolExecutionResult(
        ok: false,
        error: 'Format periode harus YYYY-MM yang valid.',
        step: AgentStepLog(
          tool: toolName,
          label: label,
          status: AgentStepStatus.error,
          detail: 'Periode tidak valid.',
        ),
      );
    }

    num? targetSavings;
    final rawTarget = rawArgs['target_savings'];
    if (rawTarget != null) {
      final parsed = parseNumeric(rawTarget, fallback: -1);
      if (parsed <= 0 || parsed > maxTransactionAmount) {
        return ToolExecutionResult(
          ok: false,
          error: 'target_savings harus berupa angka positif yang valid.',
          step: AgentStepLog(
            tool: toolName,
            label: label,
            status: AgentStepStatus.error,
            detail: 'Target tidak valid.',
          ),
        );
      }
      targetSavings = parsed;
    }

    final dashboard = await _repository.getDashboardSummary(period);
    final result = calculateSavingsCapacity(
      monthlyAllowance: dashboard.profile.monthlyAllowance,
      totalIncome: dashboard.summary.totalIncome,
      totalExpense: dashboard.summary.totalExpense,
      targetSavings: targetSavings,
    );

    return ToolExecutionResult(
      ok: true,
      data: <String, dynamic>{'period': period, ...result.toJson()},
      step: AgentStepLog(
        tool: toolName,
        label: label,
        status: AgentStepStatus.completed,
        detail: 'Kapasitas aman ${formatRupiah(result.recommendedSafeSavings)}',
      ),
    );
  }

  Future<ToolExecutionResult> _proposeBudget(
    String toolName,
    String label,
    Map<String, dynamic> rawArgs,
    String sessionId,
  ) async {
    final periodStart = (rawArgs['period_start'] as String?)?.trim() ?? '';
    final periodEnd = (rawArgs['period_end'] as String?)?.trim() ?? '';
    final rangeError = Validators.validateDateRange(periodStart, periodEnd);
    if (rangeError != null) {
      return ToolExecutionResult(
        ok: false,
        error: rangeError,
        step: AgentStepLog(
          tool: toolName,
          label: label,
          status: AgentStepStatus.error,
          detail: 'Periode tidak valid.',
        ),
      );
    }

    final summary = (rawArgs['summary'] as String?)?.trim() ?? '';
    if (summary.length < 5 || summary.length > 600) {
      return ToolExecutionResult(
        ok: false,
        error: 'Ringkasan proposal harus antara 5 hingga 600 karakter.',
        step: AgentStepLog(
          tool: toolName,
          label: label,
          status: AgentStepStatus.error,
          detail: 'Ringkasan tidak valid.',
        ),
      );
    }

    final rawItems = rawArgs['items'];
    if (rawItems is! List<dynamic> ||
        rawItems.isEmpty ||
        rawItems.length > 20) {
      return ToolExecutionResult(
        ok: false,
        error: 'Proposal harus memiliki 1 hingga 20 kategori budget.',
        step: AgentStepLog(
          tool: toolName,
          label: label,
          status: AgentStepStatus.error,
          detail: 'Daftar item tidak valid.',
        ),
      );
    }

    final expenseCategories = await _repository.listCategories(
      type: TransactionType.expense,
    );
    final categoryMap = <String, String>{
      for (final c in expenseCategories) c.id: c.name,
    };

    // Read current budgets matching the exact period window.
    final periodMonth = periodStart.substring(0, 7);
    final existingBudgets = await _repository.listBudgetsWithUsage(periodMonth);
    final currentLimitByCat = <String, double>{};
    for (final b in existingBudgets.items) {
      if (b.periodStart == periodStart && b.periodEnd == periodEnd) {
        currentLimitByCat[b.categoryId] = b.limitAmount;
      }
    }

    final seenIds = <String>{};
    final enrichedItems = <BudgetProposalItem>[];

    for (final entry in rawItems) {
      if (entry is! Map<String, dynamic>) {
        return ToolExecutionResult(
          ok: false,
          error: 'Format item proposal tidak valid.',
          step: AgentStepLog(
            tool: toolName,
            label: label,
            status: AgentStepStatus.error,
          ),
        );
      }

      final catId = (entry['category_id'] as String?)?.trim() ?? '';
      if (!categoryMap.containsKey(catId)) {
        return ToolExecutionResult(
          ok: false,
          error:
              'category_id "$catId" bukan kategori pengeluaran milik pengguna.',
          step: AgentStepLog(
            tool: toolName,
            label: label,
            status: AgentStepStatus.error,
            detail: 'Kategori tidak valid.',
          ),
        );
      }
      if (!seenIds.add(catId)) {
        return ToolExecutionResult(
          ok: false,
          error: 'Tidak boleh ada category_id duplikat dalam satu proposal.',
          step: AgentStepLog(
            tool: toolName,
            label: label,
            status: AgentStepStatus.error,
            detail: 'Duplikat kategori.',
          ),
        );
      }

      final proposedLimit = parseNumeric(entry['proposed_limit'], fallback: -1);
      if (proposedLimit <= 0 || proposedLimit > maxTransactionAmount) {
        return ToolExecutionResult(
          ok: false,
          error: 'proposed_limit harus lebih besar dari 0.',
          step: AgentStepLog(
            tool: toolName,
            label: label,
            status: AgentStepStatus.error,
            detail: 'Nominal usulan tidak valid.',
          ),
        );
      }

      final currentLimit = currentLimitByCat[catId] ?? 0;
      final diffCents = toCents(proposedLimit) - toCents(currentLimit);
      final rawReason = (entry['reason'] as String?)?.trim();
      final reason = rawReason != null && rawReason.isNotEmpty
          ? (rawReason.length > 200 ? rawReason.substring(0, 200) : rawReason)
          : null;

      enrichedItems.add(
        BudgetProposalItem(
          categoryId: catId,
          categoryName: categoryMap[catId]!,
          currentLimit: currentLimit,
          proposedLimit: proposedLimit,
          difference: fromCents(diffCents),
          reason: reason,
        ),
      );
    }

    final rawAssumptions = rawArgs['assumptions'];
    final assumptions = rawAssumptions is List<dynamic>
        ? rawAssumptions
              .whereType<String>()
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty)
              .take(8)
              .toList()
        : const <String>[];

    final payload = BudgetProposalPayload(
      periodStart: periodStart,
      periodEnd: periodEnd,
      summary: summary,
      assumptions: assumptions,
      items: enrichedItems,
    );

    final action = await _repository.createPendingBudgetProposal(
      sessionId: sessionId,
      payload: payload,
    );

    return ToolExecutionResult(
      ok: true,
      data: <String, dynamic>{
        'status': 'pending',
        'action_id': action.id,
        'period_start': periodStart,
        'period_end': periodEnd,
        'items_count': enrichedItems.length,
        'message':
            'Proposal berhasil disimpan berstatus pending. '
            'Minta pengguna meninjau dan menekan tombol Setujui.',
      },
      step: AgentStepLog(
        tool: toolName,
        label: label,
        status: AgentStepStatus.completed,
        detail: '${enrichedItems.length} kategori (menunggu persetujuan)',
      ),
      createdProposal: action,
    );
  }
}
