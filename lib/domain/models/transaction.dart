import 'enums.dart';

class TransactionModel {
  const TransactionModel({
    required this.id,
    required this.userId,
    required this.categoryId,
    required this.amount,
    required this.type,
    required this.description,
    required this.transactionDate,
    required this.createdAt,
    required this.updatedAt,
    this.categoryName = 'Tanpa Kategori',
    this.categoryType,
  });

  final String id;
  final String userId;
  final String categoryId;
  final double amount;
  final TransactionType type;
  final String description;
  final String transactionDate;
  final String createdAt;
  final String updatedAt;
  final String categoryName;
  final TransactionType? categoryType;

  TransactionModel copyWith({
    String? id,
    String? userId,
    String? categoryId,
    double? amount,
    TransactionType? type,
    String? description,
    String? transactionDate,
    String? createdAt,
    String? updatedAt,
    String? categoryName,
    TransactionType? categoryType,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      categoryId: categoryId ?? this.categoryId,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      description: description ?? this.description,
      transactionDate: transactionDate ?? this.transactionDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      categoryName: categoryName ?? this.categoryName,
      categoryType: categoryType ?? this.categoryType,
    );
  }

  factory TransactionModel.fromJson(
    Map<String, dynamic> json, {
    String? categoryName,
    TransactionType? categoryType,
  }) {
    final type = TransactionType.fromValue(
      (json['type'] as String?) ?? 'expense',
    );
    final rawCategoryType = json['category_type'] as String?;
    return TransactionModel(
      id: (json['id'] as String?) ?? '',
      userId: (json['user_id'] as String?) ?? '',
      categoryId: (json['category_id'] as String?) ?? '',
      amount: parseNumeric(json['amount']),
      type: type,
      description: (json['description'] as String?) ?? '',
      transactionDate: (json['transaction_date'] as String?) ?? '',
      createdAt: (json['created_at'] as String?) ?? '',
      updatedAt: (json['updated_at'] as String?) ?? '',
      categoryName:
          categoryName ??
          (json['category_name'] as String?) ??
          'Tanpa Kategori',
      categoryType:
          categoryType ??
          (rawCategoryType != null
              ? TransactionType.fromValue(rawCategoryType)
              : type),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'user_id': userId,
      'category_id': categoryId,
      'amount': amount,
      'type': type.value,
      'description': description,
      'transaction_date': transactionDate,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'category_name': categoryName,
      if (categoryType != null) 'category_type': categoryType!.value,
    };
  }
}

class TransactionFilter {
  const TransactionFilter({
    this.type,
    this.categoryId,
    this.startDate,
    this.endDate,
    this.query,
    this.limit,
  });

  final TransactionType? type;
  final String? categoryId;
  final String? startDate;
  final String? endDate;
  final String? query;
  final int? limit;
}
