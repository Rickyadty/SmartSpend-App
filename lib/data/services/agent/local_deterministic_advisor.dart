import 'dart:math' as math;

import '../../../domain/models/agent_models.dart';
import '../../../domain/models/enums.dart';
import '../../../domain/utils/currency.dart';
import '../../../domain/utils/date_utils.dart';
import '../../repositories/smartspend_repository.dart';
import 'agent_tool_executor.dart';

/// Deterministic offline advisor used when no Gemini API key is configured.
/// Executes the exact same allowlisted tools and generates real pending
/// `propose_budget` actions for human-in-the-loop approval.
class LocalDeterministicAdvisor {
  LocalDeterministicAdvisor({
    required this._repository,
    required this._toolExecutor,
  });

  final SmartSpendRepository _repository;
  final AgentToolExecutor _toolExecutor;

  /// Parses Indonesian Rupiah shorthand inside user text (`500rb`, `1,5jt`, `500.000`).
  static double? parseTargetSavingsFromText(String text) {
    final lower = text.toLowerCase();

    final jtMatch = RegExp(r'(\d+(?:[.,]\d+)?)\s*(?:jt|juta)\b')
        .firstMatch(lower);
    if (jtMatch != null) {
      final numPart = double.tryParse(jtMatch.group(1)!.replaceAll(',', '.'));
      if (numPart != null && numPart > 0) {
        return numPart * 1000000;
      }
    }

    final rbMatch = RegExp(r'(\d+(?:[.,]\d+)?)\s*(?:rb|ribu|k)\b')
        .firstMatch(lower);
    if (rbMatch != null) {
      final numPart = double.tryParse(rbMatch.group(1)!.replaceAll(',', '.'));
      if (numPart != null && numPart > 0) {
        return numPart * 1000;
      }
    }

    final rpMatch = RegExp(r'rp\s*([\d.,]+)').firstMatch(lower);
    if (rpMatch != null) {
      final parsed = parseRupiahInput(rpMatch.group(1)!);
      if (parsed != null && parsed >= 1000) {
        return parsed;
      }
    }

    return null;
  }

  Future<
    ({
      String responseText,
      List<AgentStepLog> steps,
      List<AgentAction> proposals,
    })
  >
  run({
    required String instruction,
    required String sessionId,
    required String currentMonth,
  }) async {
    final lower = instruction.toLowerCase();
    final wantsPlan =
        lower.contains('rencana') ||
        lower.contains('proposal') ||
        lower.contains('susun') ||
        lower.contains('atur') ||
        lower.contains('revisi') ||
        lower.contains('buatkan') ||
        lower.contains('budget baru') ||
        lower.contains('anggaran');
    final wantsNextMonth =
        lower.contains('bulan depan') || lower.contains('berikutnya');
    final wantsSavings =
        lower.contains('tabung') ||
        lower.contains('nabung') ||
        lower.contains('simpan');
    final wantsBudgetEval =
        lower.contains('evaluasi') ||
        lower.contains('pemakaian') ||
        lower.contains('budget');

    final steps = <AgentStepLog>[];
    final proposals = <AgentAction>[];

    // Step 1: Analyze current month expenses.
    final analyzeRes = await _toolExecutor.execute(
      toolName: 'analyze_expenses',
      rawArgs: <String, dynamic>{'period': currentMonth},
      sessionId: sessionId,
    );
    steps.add(analyzeRes.step);

    // Step 2: Evaluate budget summary if relevant.
    ToolExecutionResult? budgetRes;
    if (wantsBudgetEval || wantsPlan) {
      budgetRes = await _toolExecutor.execute(
        toolName: 'get_budget_summary',
        rawArgs: <String, dynamic>{'period': currentMonth},
        sessionId: sessionId,
      );
      steps.add(budgetRes.step);
    }

    // Step 3: Calculate savings capacity.
    final parsedTarget = wantsSavings
        ? parseTargetSavingsFromText(instruction)
        : null;
    final savingsRes = await _toolExecutor.execute(
      toolName: 'calculate_savings_capacity',
      rawArgs: <String, dynamic>{
        'period': currentMonth,
        'target_savings': ?parsedTarget,
      },
      sessionId: sessionId,
    );
    steps.add(savingsRes.step);

    final dashboard = await _repository.getDashboardSummary(currentMonth);
    final savingsData = savingsRes.data ?? const <String, dynamic>{};
    final safeSavings = parseNumeric(savingsData['recommendedSafeSavings']);
    final projectedSurplus = parseNumeric(savingsData['projectedSurplus']);
    final isFeasible = savingsData['isTargetFeasible'] as bool?;
    final gapToTarget = parseNumeric(savingsData['gapToTarget']);

    final buf = StringBuffer();
    final periodLabel = formatBulanIndonesia(currentMonth);

    buf.writeln(
      'Ringkasan $periodLabel: pemasukan ${formatRupiah(dashboard.summary.totalIncome)}, '
      'pengeluaran ${formatRupiah(dashboard.summary.totalExpense)}, dan arus kas bersih '
      '${formatRupiah(dashboard.summary.netCashFlow)}.',
    );

    if (dashboard.expenseBreakdown.isNotEmpty) {
      final top = dashboard.expenseBreakdown.first;
      buf.writeln(
        'Pengeluaran terbesar ada pada kategori ${top.categoryName} sebesar '
        '${formatRupiah(top.totalAmount)} (${formatPercentId(top.percentage)}).',
      );
    }

    if (wantsBudgetEval && dashboard.budgetItems.isNotEmpty) {
      final overCount = dashboard.budgetSummary.overCount;
      final warningCount = dashboard.budgetSummary.warningCount;
      final safeCount = dashboard.budgetSummary.safeCount;
      buf.writeln(
        'Status budget saat ini: $overCount terlewat, $warningCount hampir habis, '
        'dan $safeCount aman (total pemakaian '
        '${formatPercentId(dashboard.budgetSummary.overallUsagePercentage)}).',
      );
      for (final item in dashboard.budgetItems.take(3)) {
        final statusText = switch (item.status) {
          BudgetStatus.over => 'Terlewat',
          BudgetStatus.warning => 'Hampir habis',
          BudgetStatus.safe => 'Aman',
        };
        buf.writeln(
          '- ${item.categoryName}: ${formatRupiah(item.spentAmount)} / '
          '${formatRupiah(item.limitAmount)} ($statusText).',
        );
      }
    }

    buf.writeln(
      'Kapasitas tabungan aman bulan ini adalah ${formatRupiah(safeSavings)} '
      '(70% dari proyeksi surplus ${formatRupiah(projectedSurplus)}, dengan 30% '
      'cadangan darurat).',
    );

    if (parsedTarget != null && isFeasible != null) {
      if (isFeasible) {
        buf.writeln(
          'Target tabungan ${formatRupiah(parsedTarget)} realistis dicapai.',
        );
      } else {
        buf.writeln(
          'Target tabungan ${formatRupiah(parsedTarget)} masih kurang '
          '${formatRupiah(gapToTarget)} dari kapasitas aman saat ini.',
        );
      }
    }

    // Step 4: If user asks for a budget plan/revision, generate a pending proposal.
    if (wantsPlan) {
      final targetMonth = wantsNextMonth
          ? shiftMonth(currentMonth, 1)
          : currentMonth;
      final targetRange = getMonthDateRange(targetMonth)!;
      final expenseCats = await _repository.listCategories(
        type: TransactionType.expense,
      );
      final targetBudgets = await _repository.listBudgetsWithUsage(targetMonth);
      final existingByCat = <String, double>{
        for (final b in targetBudgets.items) b.categoryId: b.limitAmount,
      };
      final spentByCat = <String, double>{
        for (final e in dashboard.expenseBreakdown) e.categoryId: e.totalAmount,
      };

      final items = <Map<String, dynamic>>[];

      // Prioritize categories that have spending or an existing budget.
      final candidateCats = expenseCats.where((c) {
        return (spentByCat[c.id] ?? 0) > 0 || (existingByCat[c.id] ?? 0) > 0;
      }).toList();
      final selectedCats = candidateCats.isNotEmpty
          ? candidateCats.take(5).toList()
          : expenseCats.take(4).toList();

      for (final cat in selectedCats) {
        final spent = spentByCat[cat.id] ?? 0;
        final currentLimit = existingByCat[cat.id] ?? 0;
        double proposed;
        String reason;

        if (spent > 0) {
          if (currentLimit > 0 && spent > currentLimit) {
            // Bring over-budget category slightly closer to reality while trimming 10%.
            proposed = _roundTo10k(math.max(currentLimit * 1.1, spent * 0.9));
            reason =
                'Realisasi melewati batas (${formatRupiah(spent)}); '
                'disesuaikan agar lebih realistis namun tetap terkendali.';
          } else if (currentLimit > 0 && spent >= currentLimit * 0.8) {
            proposed = _roundTo10k(currentLimit * 1.05);
            reason =
                'Pemakaian mendekati batas (${formatRupiah(spent)}); '
                'diberi sedikit ruang aman.';
          } else if (currentLimit > 0 && spent < currentLimit * 0.55) {
            proposed = _roundTo10k(math.max(spent * 1.25, 100000));
            reason =
                'Pemakaian masih rendah (${formatRupiah(spent)}); '
                'ruang sisa bisa dialihkan ke tabungan.';
          } else {
            proposed = _roundTo10k(math.max(spent * 1.05, 100000));
            reason =
                'Disesuaikan dari pola pengeluaran aktual sebesar '
                '${formatRupiah(spent)}.';
          }
        } else if (currentLimit > 0) {
          proposed = currentLimit;
          reason = 'Mempertahankan batas budget saat ini.';
        } else {
          final baseAllowance = dashboard.profile.monthlyAllowance > 0
              ? dashboard.profile.monthlyAllowance
              : 1500000.0;
          proposed = _roundTo10k(baseAllowance * 0.15);
          reason = 'Alokasi awal konservatif dari patokan uang saku.';
        }

        // Avoid proposing identical numbers when revising an existing month.
        if (currentLimit > 0 && toCents(proposed) == toCents(currentLimit)) {
          proposed = _roundTo10k(math.max(50000, currentLimit * 0.9));
          reason = 'Penghematan 10% untuk memperbesar kapasitas tabungan.';
        }

        items.add(<String, dynamic>{
          'category_id': cat.id,
          'proposed_limit': proposed,
          'reason': reason,
        });
      }

      if (items.isNotEmpty) {
        final targetMonthLabel = formatBulanIndonesia(targetMonth);
        final proposeRes = await _toolExecutor.execute(
          toolName: 'propose_budget',
          rawArgs: <String, dynamic>{
            'period_start': targetRange.startDate,
            'period_end': targetRange.endDate,
            'summary':
                'Rencana anggaran $targetMonthLabel berdasarkan analisis '
                'pengeluaran $periodLabel agar arus kas tetap sehat dan '
                'mendukung tabungan rutin.',
            'assumptions': <String>[
              'Memakai data transaksi tercatat pada $periodLabel.',
              'Disusun dalam mode Analisis Lokal (tanpa kunci Gemini API).',
              'Menyisakan 30% surplus sebagai cadangan darurat.',
            ],
            'items': items,
          },
          sessionId: sessionId,
        );
        steps.add(proposeRes.step);
        if (proposeRes.createdProposal != null) {
          proposals.add(proposeRes.createdProposal!);
          buf.writeln();
          buf.writeln(
            'Proposal budget untuk $targetMonthLabel telah disimpan dengan status '
            'menunggu persetujuan (belum diterapkan). Silakan tinjau kartu proposal '
            'di bawah dan tekan tombol Setujui & Terapkan jika sudah sesuai.',
          );
        }
      }
    }

    return (
      responseText: buf.toString().trim(),
      steps: steps,
      proposals: proposals,
    );
  }

  double _roundTo10k(double value) {
    final rounded = ((value / 10000).round()) * 10000;
    return math.max(10000, rounded).toDouble();
  }
}
