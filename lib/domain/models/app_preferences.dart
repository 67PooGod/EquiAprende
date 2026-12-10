import 'package:flutter/material.dart';

@immutable
class AppPreferences {
  const AppPreferences({
    this.enableAnimations = true,
    this.compactMode = false,
    this.textScaleFactor = 1.0,
    this.defaultSchoolName = 'Colegio Parroquial de Andacollo',
    this.defaultTeacherName = 'Equipo de Aula / PIE',
  });

  factory AppPreferences.fromJson(Map<String, Object?> map) {
    final rawScale = _readDouble(
      map['textScaleFactor'] ?? map['text_scale_factor'],
      fallback: 1.0,
    ).clamp(0.85, 1.35);

    final school = _readString(
      map['defaultSchoolName'] ?? map['default_school_name'],
      fallback: 'Colegio Parroquial de Andacollo',
    ).trim();
    final teacher = _readString(
      map['defaultTeacherName'] ?? map['default_teacher_name'],
      fallback: 'Equipo de Aula / PIE',
    ).trim();

    return AppPreferences(
      enableAnimations: _readBool(
        map['enableAnimations'] ?? map['enable_animations'],
        fallback: true,
      ),
      compactMode: _readBool(
        map['compactMode'] ?? map['compact_mode'],
        fallback: false,
      ),
      textScaleFactor: rawScale,
      defaultSchoolName:
          school.isEmpty ? 'Colegio Parroquial de Andacollo' : school,
      defaultTeacherName: teacher.isEmpty ? 'Equipo de Aula / PIE' : teacher,
    );
  }

  final bool enableAnimations;
  final bool compactMode;
  final double textScaleFactor;
  final String defaultSchoolName;
  final String defaultTeacherName;

  ThemeMode get themeMode => ThemeMode.light;

  AppPreferences copyWith({
    bool? enableAnimations,
    bool? compactMode,
    double? textScaleFactor,
    String? defaultSchoolName,
    String? defaultTeacherName,
  }) {
    return AppPreferences(
      enableAnimations: enableAnimations ?? this.enableAnimations,
      compactMode: compactMode ?? this.compactMode,
      textScaleFactor:
          (textScaleFactor ?? this.textScaleFactor).clamp(0.85, 1.35),
      defaultSchoolName: defaultSchoolName ?? this.defaultSchoolName,
      defaultTeacherName: defaultTeacherName ?? this.defaultTeacherName,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'themeMode': 'light',
      'enableAnimations': enableAnimations,
      'compactMode': compactMode,
      'textScaleFactor': textScaleFactor,
      'defaultSchoolName': defaultSchoolName.trim(),
      'defaultTeacherName': defaultTeacherName.trim(),
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppPreferences &&
        other.enableAnimations == enableAnimations &&
        other.compactMode == compactMode &&
        other.textScaleFactor == textScaleFactor &&
        other.defaultSchoolName == defaultSchoolName &&
        other.defaultTeacherName == defaultTeacherName;
  }

  @override
  int get hashCode => Object.hash(
        enableAnimations,
        compactMode,
        textScaleFactor,
        defaultSchoolName,
        defaultTeacherName,
      );

  static String _readString(Object? value, {required String fallback}) {
    if (value is String) return value;
    if (value == null) return fallback;
    return value.toString();
  }

  static bool _readBool(Object? value, {required bool fallback}) {
    if (value is bool) return value;
    if (value is int) return value != 0;
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      if (normalized == 'true' || normalized == '1') return true;
      if (normalized == 'false' || normalized == '0') return false;
    }
    return fallback;
  }

  static double _readDouble(Object? value, {required double fallback}) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    if (value is String) {
      return double.tryParse(value.trim()) ?? fallback;
    }
    return fallback;
  }
}
