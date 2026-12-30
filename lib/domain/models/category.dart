import 'enums.dart';

class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.type,
    required this.isDefault,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String name;
  final TransactionType type;
  final bool isDefault;
  final String createdAt;

  CategoryModel copyWith({
    String? id,
    String? userId,
    String? name,
    TransactionType? type,
    bool? isDefault,
    String? createdAt,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      type: type ?? this.type,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: (json['id'] as String?) ?? '',
      userId: (json['user_id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      type: TransactionType.fromValue((json['type'] as String?) ?? 'expense'),
      isDefault: (json['is_default'] as bool?) ?? false,
      createdAt: (json['created_at'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'user_id': userId,
      'name': name,
      'type': type.value,
      'is_default': isDefault,
      'created_at': createdAt,
    };
  }
}
