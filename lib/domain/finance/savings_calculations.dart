import 'dart:math' as math;

import '../utils/currency.dart';

enum IncomeSource { recordedIncome, monthlyAllowance, none }

class SavingsCapacityResult {
  const SavingsCapacityResult({
    required this.effectiveIncome,
    required this.incomeSource,
    required this.actualNetCashFlow,
    required this.projectedSurplus,
    required this.recommendedSafeSavings,
    required this.assumptions,
    this.targetSavings,
    this.isTargetFeasible,
    this.gapToTarget,
  });

  final double effectiveIncome;
  final IncomeSource incomeSource;
  final double actualNetCashFlow;
  final double projectedSurplus;
  final double recommendedSafeSavings;
  final double? targetSavings;
  final bool? isTargetFeasible;
  final double? gapToTarget;
  final List<String> assumptions;

  String get incomeSourceValue => switch (incomeSource) {
    IncomeSource.recordedIncome => 'recorded_income',
    IncomeSource.monthlyAllowance => 'monthly_allowance',
    IncomeSource.none => 'none',
  };

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'effectiveIncome': effectiveIncome,
      'incomeSource': incomeSourceValue,
      'actualNetCashFlow': actualNetCashFlow,
      'projectedSurplus': projectedSurplus,
      'recommendedSafeSavings': recommendedSafeSavings,
      'targetSavings': targetSavings,
      'isTargetFeasible': isTargetFeasible,
      'gapToTarget': gapToTarget,
      'assumptions': assumptions,
    };
  }
}

/// Calculates safe savings capacity deterministically using integer cents
/// and the conservative 70% savings / 30% buffer rule.
SavingsCapacityResult calculateSavingsCapacity({
  required num monthlyAllowance,
  required num totalIncome,
  required num totalExpense,
  num? targetSavings,
}) {
  final allowanceCents = math.max(0, toCents(monthlyAllowance));
  final incomeCents = math.max(0, toCents(totalIncome));
  final expenseCents = math.max(0, toCents(totalExpense));

  final incomeSource = incomeCents > 0
      ? IncomeSource.recordedIncome
      : allowanceCents > 0
      ? IncomeSource.monthlyAllowance
      : IncomeSource.none;

  final effectiveIncomeCents = switch (incomeSource) {
    IncomeSource.recordedIncome => incomeCents,
    IncomeSource.monthlyAllowance => allowanceCents,
    IncomeSource.none => 0,
  };

  final actualNetCashFlowCents = incomeCents - expenseCents;
  final projectedSurplusCents = effectiveIncomeCents - expenseCents;

  final recommendedSafeSavingsCents = projectedSurplusCents > 0
      ? (projectedSurplusCents * 70) ~/ 100
      : 0;

  final assumptions = <String>[];
  switch (incomeSource) {
    case IncomeSource.recordedIncome:
      assumptions.add(
        'Perhitungan memakai total pemasukan tercatat sebesar '
        '${formatRupiah(fromCents(incomeCents))}.',
      );
    case IncomeSource.monthlyAllowance:
      assumptions.add(
        'Belum ada pemasukan tercatat, sehingga memakai patokan uang saku '
        'profil sebesar ${formatRupiah(fromCents(allowanceCents))}.',
      );
    case IncomeSource.none:
      assumptions.add(
        'Belum ada pemasukan tercatat maupun patokan uang saku pada profil.',
      );
  }

  assumptions.add(
    'Rekomendasi tabungan aman dihitung 70% dari surplus, menyisakan 30% '
    'sebagai cadangan darurat.',
  );

  double? resolvedTarget;
  bool? isTargetFeasible;
  double? gapToTarget;

  if (targetSavings != null) {
    final targetCents = math.max(0, toCents(targetSavings));
    resolvedTarget = fromCents(targetCents);
    isTargetFeasible = recommendedSafeSavingsCents >= targetCents;
    gapToTarget = fromCents(
      isTargetFeasible ? 0 : targetCents - recommendedSafeSavingsCents,
    );

    if (isTargetFeasible) {
      assumptions.add(
        'Target tabungan ${formatRupiah(resolvedTarget)} realistis dicapai '
        'berdasarkan kapasitas aman '
        '${formatRupiah(fromCents(recommendedSafeSavingsCents))}.',
      );
    } else {
      assumptions.add(
        'Target tabungan ${formatRupiah(resolvedTarget)} masih kekurangan '
        '${formatRupiah(gapToTarget)} dari kapasitas aman saat ini.',
      );
    }
  }

  return SavingsCapacityResult(
    effectiveIncome: fromCents(effectiveIncomeCents),
    incomeSource: incomeSource,
    actualNetCashFlow: fromCents(actualNetCashFlowCents),
    projectedSurplus: fromCents(projectedSurplusCents),
    recommendedSafeSavings: fromCents(recommendedSafeSavingsCents),
    targetSavings: resolvedTarget,
    isTargetFeasible: isTargetFeasible,
    gapToTarget: gapToTarget,
    assumptions: assumptions,
  );
}
