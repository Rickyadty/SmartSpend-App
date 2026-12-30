import 'enums.dart';

class BudgetModel {
  const BudgetModel({
    required this.id,
    required this.userId,
    required this.categoryId,
    required this.limitAmount,
    required this.periodStart,
    required this.periodEnd,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String userId;
  final String categoryId;
  final double limitAmount;
  final String periodStart;
  final String periodEnd;
  final String createdAt;
  final String updatedAt;

  BudgetModel copyWith({
    String? id,
    String? userId,
    String? categoryId,
    double? limitAmount,
    String? periodStart,
    String? periodEnd,
    String? createdAt,
    String? updatedAt,
  }) {
    return BudgetModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      categoryId: categoryId ?? this.categoryId,
      limitAmount: limitAmount ?? this.limitAmount,
      periodStart: periodStart ?? this.periodStart,
      periodEnd: periodEnd ?? this.periodEnd,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory BudgetModel.fromJson(Map<String, dynamic> json) {
    return BudgetModel(
      id: (json['id'] as String?) ?? '',
      userId: (json['user_id'] as String?) ?? '',
      categoryId: (json['category_id'] as String?) ?? '',
      limitAmount: parseNumeric(json['limit_amount']),
      periodStart: (json['period_start'] as String?) ?? '',
      periodEnd: (json['period_end'] as String?) ?? '',
      createdAt: (json['created_at'] as String?) ?? '',
      updatedAt: (json['updated_at'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'user_id': userId,
      'category_id': categoryId,
      'limit_amount': limitAmount,
      'period_start': periodStart,
      'period_end': periodEnd,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}

class BudgetUsageItem {
  const BudgetUsageItem({
    required this.id,
    required this.categoryId,
    required this.categoryName,
    required this.limitAmount,
    required this.spentAmount,
    required this.remainingAmount,
    required this.usagePercentage,
    required this.status,
    required this.periodStart,
    required this.periodEnd,
  });

  final String id;
  final String categoryId;
  final String categoryName;
  final double limitAmount;
  final double spentAmount;
  final double remainingAmount;
  final double usagePercentage;
  final BudgetStatus status;
  final String periodStart;
  final String periodEnd;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'category_id': categoryId,
      'category_name': categoryName,
      'limit_amount': limitAmount,
      'spent_amount': spentAmount,
      'remaining_amount': remainingAmount,
      'usage_percentage': usagePercentage,
      'status': status.name,
      'period_start': periodStart,
      'period_end': periodEnd,
    };
  }
}

class BudgetOverviewSummary {
  const BudgetOverviewSummary({
    required this.totalLimit,
    required this.totalSpent,
    required this.totalRemaining,
    required this.overallUsagePercentage,
    required this.safeCount,
    required this.warningCount,
    required this.overCount,
  });

  const BudgetOverviewSummary.empty()
    : totalLimit = 0,
      totalSpent = 0,
      totalRemaining = 0,
      overallUsagePercentage = 0,
      safeCount = 0,
      warningCount = 0,
      overCount = 0;

  final double totalLimit;
  final double totalSpent;
  final double totalRemaining;
  final double overallUsagePercentage;
  final int safeCount;
  final int warningCount;
  final int overCount;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'totalLimit': totalLimit,
      'totalSpent': totalSpent,
      'totalRemaining': totalRemaining,
      'overallUsagePercentage': overallUsagePercentage,
      'safeCount': safeCount,
      'warningCount': warningCount,
      'overCount': overCount,
    };
  }
}

class CategoryExpenseBreakdownItem {
  const CategoryExpenseBreakdownItem({
    required this.categoryId,
    required this.categoryName,
    required this.totalAmount,
    required this.percentage,
    required this.transactionCount,
  });

  final String categoryId;
  final String categoryName;
  final double totalAmount;
  final double percentage;
  final int transactionCount;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'category_id': categoryId,
      'category_name': categoryName,
      'total_amount': totalAmount,
      'percentage': percentage,
      'transaction_count': transactionCount,
    };
  }
}
