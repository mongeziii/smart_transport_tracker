import 'package:equatable/equatable.dart';

class AppUser extends Equatable {
  const AppUser({
    required this.id,
    required this.email,
    this.fullName,
    this.phoneNumber,
    this.avatarUrl,
    this.loyaltyPoints = 0,
    this.preferredLanguage = 'en',
    this.createdAt,
    this.role = 'user',
  });

  final String id;
  final String email;
  /// `'admin'` or `'user'` (from `public.users.role`).
  final String role;
  final String? fullName;
  final String? phoneNumber;
  final String? avatarUrl;
  final int loyaltyPoints;
  final String preferredLanguage;
  final DateTime? createdAt;

  String get initials {
    final source = (fullName?.trim().isNotEmpty ?? false) ? fullName! : email;
    final parts = source.split(RegExp(r'[\s@]+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.elementAt(1)[0]).toUpperCase();
  }

  String get displayName =>
      fullName?.trim().isNotEmpty == true ? fullName! : email.split('@').first;

  /// True when [role] is admin (case- and whitespace-insensitive).
  bool get isAdmin {
    final r = role.trim().toLowerCase();
    return r == 'admin' || r == 'administrator';
  }

  /// Local guest session (no Supabase auth); must not be restored from Hive on cold start.
  bool get isGuest =>
      id.startsWith('guest-') || email.trim().toLowerCase() == 'guest@local';

  AppUser copyWith({
    String? id,
    String? email,
    String? fullName,
    String? phoneNumber,
    String? avatarUrl,
    int? loyaltyPoints,
    String? preferredLanguage,
    DateTime? createdAt,
    String? role,
  }) {
    return AppUser(
      id: id ?? this.id,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      loyaltyPoints: loyaltyPoints ?? this.loyaltyPoints,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      createdAt: createdAt ?? this.createdAt,
      role: role != null ? normalizeAppRole(role) : this.role,
    );
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] as String,
      email: json['email'] as String? ?? '',
      fullName: json['full_name'] as String?,
      phoneNumber: json['phone_number'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      loyaltyPoints: (json['loyalty_points'] as int?) ?? 0,
      preferredLanguage: json['preferred_language'] as String? ?? 'en',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      role: normalizeAppRole(json['role']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'full_name': fullName,
        'phone_number': phoneNumber,
        'avatar_url': avatarUrl,
        'loyalty_points': loyaltyPoints,
        'preferred_language': preferredLanguage,
        'created_at': createdAt?.toIso8601String(),
        'role': role,
      };

  @override
  List<Object?> get props => [
        id,
        email,
        fullName,
        phoneNumber,
        avatarUrl,
        loyaltyPoints,
        preferredLanguage,
        createdAt,
        role,
      ];
}

/// Normalizes `public.users.role` for app logic and JSON cache.
String normalizeAppRole(Object? raw) {
  final s = raw?.toString().trim().toLowerCase() ?? '';
  if (s.isEmpty) return 'user';
  if (s == 'admin' || s == 'administrator' || s == 'superadmin') {
    return 'admin';
  }
  return s;
}
