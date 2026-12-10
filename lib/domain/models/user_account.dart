import 'package:flutter/foundation.dart';

enum UserRole {
  docente,
  apoderado;

  String get dbKey {
    switch (this) {
      case UserRole.docente:
        return 'docente';
      case UserRole.apoderado:
        return 'apoderado';
    }
  }

  String get label {
    switch (this) {
      case UserRole.docente:
        return 'Docente / PIE';
      case UserRole.apoderado:
        return 'Apoderado';
    }
  }

  String get badgeLabel {
    switch (this) {
      case UserRole.docente:
        return 'Docente';
      case UserRole.apoderado:
        return 'Apoderado';
    }
  }

  bool get isDocente => this == UserRole.docente;
  bool get isApoderado => this == UserRole.apoderado;

  static UserRole fromDbKey(String raw) {
    final normalized = raw.trim().toLowerCase();
    if (normalized == 'apoderado' ||
        normalized.contains('apoderad') ||
        normalized.contains('familia') ||
        normalized.contains('padre') ||
        normalized.contains('madre')) {
      return UserRole.apoderado;
    }
    return UserRole.docente;
  }
}

@immutable
class UserAccount {
  const UserAccount({
    this.id,
    required this.username,
    required this.displayName,
    required this.role,
    this.schoolId = '',
    this.schoolCode = 'AND-PARROQUIAL',
    this.schoolName = 'Colegio Parroquial de Andacollo',
    this.isActive = true,
    this.isDefaultPassword = false,
    required this.createdAt,
    required this.updatedAt,
  });

  factory UserAccount.fromMap(Map<String, Object?> map) {
    final code = ((map['school_code'] as String?) ?? '').trim();
    final name = ((map['school_name'] as String?) ?? '').trim();
    return UserAccount(
      id: map['id'] as int?,
      username: (map['username'] as String?) ?? '',
      displayName: (map['display_name'] as String?) ?? '',
      role: UserRole.fromDbKey((map['role'] as String?) ?? 'docente'),
      schoolId: ((map['school_id'] as String?) ?? '').trim(),
      schoolCode: code.isEmpty ? 'AND-PARROQUIAL' : code,
      schoolName: name.isEmpty ? 'Colegio Parroquial de Andacollo' : name,
      isActive: _readFlag(map['is_active'], fallback: true),
      isDefaultPassword: _readFlag(map['is_default_password'], fallback: false),
      createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      updatedAt: DateTime.tryParse((map['updated_at'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }

  factory UserAccount.fromCloudJson(Map<String, dynamic> map) {
    final now = DateTime.now().toUtc();
    final code = (map['school_code'] ?? map['schoolCode'] ?? '').toString().trim();
    final name = (map['school_name'] ?? map['schoolName'] ?? '').toString().trim();
    return UserAccount(
      username: (map['email'] ?? map['username'] ?? '').toString().trim().toLowerCase(),
      displayName: (map['display_name'] ?? map['displayName'] ?? '').toString().trim(),
      role: UserRole.fromDbKey((map['role'] ?? 'docente').toString()),
      schoolId: (map['school_id'] ?? map['schoolId'] ?? '').toString().trim(),
      schoolCode: code.isEmpty ? 'AND-PARROQUIAL' : code,
      schoolName: name.isEmpty ? 'Colegio Parroquial de Andacollo' : name,
      isActive: true,
      isDefaultPassword: _readFlag(
        map['is_default_password'] ?? map['isDefaultPassword'],
        fallback: false,
      ),
      createdAt: now,
      updatedAt: now,
    );
  }

  final int? id;
  final String username;
  final String displayName;
  final UserRole role;
  final String schoolId;
  final String schoolCode;
  final String schoolName;
  final bool isActive;
  final bool isDefaultPassword;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isDocente => role == UserRole.docente;
  bool get isApoderado => role == UserRole.apoderado;

  UserAccount copyWith({
    int? id,
    String? username,
    String? displayName,
    UserRole? role,
    String? schoolId,
    String? schoolCode,
    String? schoolName,
    bool? isActive,
    bool? isDefaultPassword,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserAccount(
      id: id ?? this.id,
      username: username ?? this.username,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      schoolId: schoolId ?? this.schoolId,
      schoolCode: schoolCode ?? this.schoolCode,
      schoolName: schoolName ?? this.schoolName,
      isActive: isActive ?? this.isActive,
      isDefaultPassword: isDefaultPassword ?? this.isDefaultPassword,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'username': username,
      'display_name': displayName,
      'role': role.dbKey,
      'school_id': schoolId,
      'school_code': schoolCode,
      'school_name': schoolName,
      'is_active': isActive ? 1 : 0,
      'is_default_password': isDefaultPassword ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  static bool _readFlag(Object? value, {required bool fallback}) {
    if (value is bool) return value;
    if (value is int) return value != 0;
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      if (normalized == '1' || normalized == 'true') return true;
      if (normalized == '0' || normalized == 'false') return false;
    }
    return fallback;
  }
}

@immutable
class AuthResult {
  const AuthResult({
    required this.ok,
    this.user,
    required this.message,
    this.lockedRemainingSeconds = 0,
    this.sessionToken,
  });

  final bool ok;
  final UserAccount? user;
  final String message;
  final int lockedRemainingSeconds;
  final String? sessionToken;
}
