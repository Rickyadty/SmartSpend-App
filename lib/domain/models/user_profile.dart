import 'enums.dart';

class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.monthlyAllowance,
    required this.onboardingCompleted,
    required this.createdAt,
    required this.updatedAt,
    this.email,
  });

  final String id;
  final String fullName;
  final double monthlyAllowance;
  final bool onboardingCompleted;
  final String? email;
  final String createdAt;
  final String updatedAt;

  String get displayName =>
      fullName.trim().isEmpty ? 'Mahasiswa' : fullName.trim();

  UserProfile copyWith({
    String? id,
    String? fullName,
    double? monthlyAllowance,
    bool? onboardingCompleted,
    String? email,
    String? createdAt,
    String? updatedAt,
  }) {
    return UserProfile(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      monthlyAllowance: monthlyAllowance ?? this.monthlyAllowance,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      email: email ?? this.email,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory UserProfile.fromJson(Map<String, dynamic> json, {String? email}) {
    return UserProfile(
      id: (json['id'] as String?) ?? '',
      fullName: (json['full_name'] as String?) ?? '',
      monthlyAllowance: parseNumeric(json['monthly_allowance']),
      onboardingCompleted: (json['onboarding_completed'] as bool?) ?? false,
      email: email ?? (json['email'] as String?),
      createdAt: (json['created_at'] as String?) ?? '',
      updatedAt: (json['updated_at'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'full_name': fullName,
      'monthly_allowance': monthlyAllowance,
      'onboarding_completed': onboardingCompleted,
      if (email != null) 'email': email,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}
