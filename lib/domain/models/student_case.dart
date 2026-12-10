import 'package:flutter/material.dart';
import 'package:equiaprende/domain/models/inclusion_profile.dart';

enum CaseStatus {
  abierto,
  enSeguimiento,
  resuelto;

  String get dbKey {
    switch (this) {
      case CaseStatus.abierto:
        return 'abierto';
      case CaseStatus.enSeguimiento:
        return 'en_seguimiento';
      case CaseStatus.resuelto:
        return 'resuelto';
    }
  }

  String get label {
    switch (this) {
      case CaseStatus.abierto:
        return 'Abierto';
      case CaseStatus.enSeguimiento:
        return 'En seguimiento';
      case CaseStatus.resuelto:
        return 'Resuelto';
    }
  }

  IconData get icon {
    switch (this) {
      case CaseStatus.abierto:
        return Icons.radio_button_checked;
      case CaseStatus.enSeguimiento:
        return Icons.timelapse;
      case CaseStatus.resuelto:
        return Icons.check_circle_outline;
    }
  }

  static CaseStatus fromDbKey(String value) {
    final normalized = value.trim().toLowerCase();
    if (normalized.contains('resuel') || normalized.contains('cerrad')) {
      return CaseStatus.resuelto;
    }
    if (normalized.contains('seguim') || normalized.contains('proce')) {
      return CaseStatus.enSeguimiento;
    }
    return CaseStatus.abierto;
  }
}

@immutable
class StudentCase {
  const StudentCase({
    this.id,
    required this.caseCode,
    required this.studentInitials,
    required this.gradeLevel,
    this.schoolCode = 'AND-PARROQUIAL',
    required this.schoolName,
    required this.profileType,
    required this.status,
    required this.initialSituation,
    required this.teacherName,
    this.guardianEmail = '',
    this.guardianName = '',
    required this.createdAt,
    required this.updatedAt,
    this.isDemoData = false,
    this.completedStepsCount = 0,
    this.totalStepsCount = 5,
    this.publishedReportsCount = 0,
    this.latestReportAt,
    this.remoteId,
    this.syncStatus = 'pending',
    this.lastSyncedAt,
  });

  final int? id;
  final String caseCode;
  final String studentInitials;
  final String gradeLevel;
  final String schoolCode;
  final String schoolName;
  final InclusionProfileType profileType;
  final CaseStatus status;
  final String initialSituation;
  final String teacherName;
  final String guardianEmail;
  final String guardianName;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDemoData;
  final int completedStepsCount;
  final int totalStepsCount;
  final int publishedReportsCount;
  final DateTime? latestReportAt;
  final String? remoteId;
  final String syncStatus;
  final DateTime? lastSyncedAt;

  bool get hasPublishedReport => publishedReportsCount > 0;
  bool get hasLinkedGuardian => guardianEmail.trim().isNotEmpty;

  double get protocolProgressRatio {
    if (totalStepsCount <= 0) return 0.0;
    return (completedStepsCount / totalStepsCount).clamp(0.0, 1.0);
  }

  StudentCase copyWith({
    int? id,
    String? caseCode,
    String? studentInitials,
    String? gradeLevel,
    String? schoolCode,
    String? schoolName,
    InclusionProfileType? profileType,
    CaseStatus? status,
    String? initialSituation,
    String? teacherName,
    String? guardianEmail,
    String? guardianName,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isDemoData,
    int? completedStepsCount,
    int? totalStepsCount,
    int? publishedReportsCount,
    DateTime? latestReportAt,
    String? remoteId,
    String? syncStatus,
    DateTime? lastSyncedAt,
  }) {
    return StudentCase(
      id: id ?? this.id,
      caseCode: caseCode ?? this.caseCode,
      studentInitials: studentInitials ?? this.studentInitials,
      gradeLevel: gradeLevel ?? this.gradeLevel,
      schoolCode: schoolCode ?? this.schoolCode,
      schoolName: schoolName ?? this.schoolName,
      profileType: profileType ?? this.profileType,
      status: status ?? this.status,
      initialSituation: initialSituation ?? this.initialSituation,
      teacherName: teacherName ?? this.teacherName,
      guardianEmail: guardianEmail ?? this.guardianEmail,
      guardianName: guardianName ?? this.guardianName,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDemoData: isDemoData ?? this.isDemoData,
      completedStepsCount: completedStepsCount ?? this.completedStepsCount,
      totalStepsCount: totalStepsCount ?? this.totalStepsCount,
      publishedReportsCount:
          publishedReportsCount ?? this.publishedReportsCount,
      latestReportAt: latestReportAt ?? this.latestReportAt,
      remoteId: remoteId ?? this.remoteId,
      syncStatus: syncStatus ?? this.syncStatus,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'case_code': caseCode,
      'student_initials': studentInitials,
      'grade_level': gradeLevel,
      'school_code': schoolCode,
      'school_name': schoolName,
      'profile_type': profileType.dbKey,
      'status': status.dbKey,
      'initial_situation': initialSituation,
      'teacher_name': teacherName,
      'guardian_email': guardianEmail.trim().toLowerCase(),
      'guardian_name': guardianName.trim(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'is_demo_data': isDemoData ? 1 : 0,
      'remote_id': remoteId,
      'sync_status': syncStatus,
      'last_synced_at': lastSyncedAt?.toIso8601String(),
    };
  }

  factory StudentCase.fromMap(Map<String, Object?> map) {
    final lastSyncedRaw = map['last_synced_at'] as String?;
    final latestReportRaw = map['latest_report_at'] as String?;
    final rawSchoolCode = ((map['school_code'] as String?) ?? '').trim();
    return StudentCase(
      id: map['id'] as int?,
      caseCode: (map['case_code'] as String?) ?? '',
      studentInitials: (map['student_initials'] as String?) ?? '',
      gradeLevel: (map['grade_level'] as String?) ?? '',
      schoolCode: rawSchoolCode.isEmpty ? 'AND-PARROQUIAL' : rawSchoolCode,
      schoolName: (map['school_name'] as String?) ?? '',
      profileType: InclusionProfileType.fromDbKey(
        (map['profile_type'] as String?) ?? 'mixto',
      ),
      status: CaseStatus.fromDbKey((map['status'] as String?) ?? 'abierto'),
      initialSituation: (map['initial_situation'] as String?) ?? '',
      teacherName: (map['teacher_name'] as String?) ?? '',
      guardianEmail: ((map['guardian_email'] as String?) ?? '').trim().toLowerCase(),
      guardianName: ((map['guardian_name'] as String?) ?? '').trim(),
      createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt: DateTime.tryParse((map['updated_at'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      isDemoData: ((map['is_demo_data'] as int?) ?? 0) == 1,
      completedStepsCount: (map['completed_steps_count'] as int?) ?? 0,
      totalStepsCount: (map['total_steps_count'] as int?) ?? 5,
      publishedReportsCount: (map['published_reports_count'] as int?) ?? 0,
      latestReportAt: latestReportRaw != null && latestReportRaw.isNotEmpty
          ? DateTime.tryParse(latestReportRaw)
          : null,
      remoteId: map['remote_id'] as String?,
      syncStatus: _normalizeSyncStatus(
        map['sync_status'] as String?,
        fallback: 'pending',
      ),
      lastSyncedAt: lastSyncedRaw != null && lastSyncedRaw.isNotEmpty
          ? DateTime.tryParse(lastSyncedRaw)
          : null,
    );
  }

  Map<String, Object?> toCloudJson() {
    return <String, Object?>{
      if (remoteId != null && remoteId!.isNotEmpty) 'remote_id': remoteId,
      'case_code': caseCode,
      'student_initials': studentInitials,
      'grade_level': gradeLevel,
      'school_code': schoolCode,
      'school_name': schoolName,
      'profile_type': profileType.dbKey,
      'status': status.dbKey,
      'initial_situation': initialSituation,
      'teacher_name': teacherName,
      'guardian_email': guardianEmail.trim().toLowerCase(),
      'guardian_name': guardianName.trim(),
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
      'is_demo_data': isDemoData,
      'completed_steps_count': completedStepsCount,
      'total_steps_count': totalStepsCount,
    };
  }

  factory StudentCase.fromCloudJson(Map<String, dynamic> map) {
    final rawRemoteId = map['remote_id'] ?? map['remoteId'] ?? map['id'];
    final remoteIdStr = rawRemoteId?.toString().trim();
    final createdAtStr =
        _readCloudString(map['created_at'] ?? map['createdAt']);
    final updatedAtStr =
        _readCloudString(map['updated_at'] ?? map['updatedAt']);
    final lastSyncedStr =
        _readCloudString(map['last_synced_at'] ?? map['lastSyncedAt']);
    final latestReportStr =
        _readCloudString(map['latest_report_at'] ?? map['latestReportAt']);
    final rawSchoolCode =
        _readCloudString(map['school_code'] ?? map['schoolCode']).trim();

    return StudentCase(
      caseCode: _readCloudString(map['case_code'] ?? map['caseCode']),
      studentInitials:
          _readCloudString(map['student_initials'] ?? map['studentInitials']),
      gradeLevel: _readCloudString(map['grade_level'] ?? map['gradeLevel']),
      schoolCode: rawSchoolCode.isEmpty ? 'AND-PARROQUIAL' : rawSchoolCode,
      schoolName: _readCloudString(map['school_name'] ?? map['schoolName']),
      profileType: InclusionProfileType.fromDbKey(
        _readCloudString(
          map['profile_type'] ?? map['profileType'],
          fallback: 'mixto',
        ),
      ),
      status: CaseStatus.fromDbKey(
        _readCloudString(map['status'], fallback: 'abierto'),
      ),
      initialSituation:
          _readCloudString(map['initial_situation'] ?? map['initialSituation']),
      teacherName:
          _readCloudString(map['teacher_name'] ?? map['teacherName']),
      guardianEmail: _readCloudString(
        map['guardian_email'] ?? map['guardianEmail'],
      ).trim().toLowerCase(),
      guardianName: _readCloudString(
        map['guardian_name'] ?? map['guardianName'],
      ).trim(),
      createdAt: DateTime.tryParse(createdAtStr) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      updatedAt: DateTime.tryParse(updatedAtStr) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      isDemoData: _readCloudBool(map['is_demo_data'] ?? map['isDemoData']),
      completedStepsCount: _readCloudInt(
            map['completed_steps_count'] ?? map['completedStepsCount'],
          ) ??
          0,
      totalStepsCount: _readCloudInt(
            map['total_steps_count'] ?? map['totalStepsCount'],
          ) ??
          5,
      publishedReportsCount: _readCloudInt(
            map['published_reports_count'] ?? map['publishedReportsCount'],
          ) ??
          0,
      latestReportAt: latestReportStr.isNotEmpty
          ? DateTime.tryParse(latestReportStr)
          : null,
      remoteId:
          remoteIdStr != null && remoteIdStr.isNotEmpty ? remoteIdStr : null,
      syncStatus: _normalizeSyncStatus(
        (map['sync_status'] ?? map['syncStatus'])?.toString(),
        fallback: 'synced',
      ),
      lastSyncedAt:
          lastSyncedStr.isNotEmpty ? DateTime.tryParse(lastSyncedStr) : null,
    );
  }

  static String _normalizeSyncStatus(
    String? raw, {
    required String fallback,
  }) {
    final normalized = (raw ?? '').trim().toLowerCase();
    if (normalized == 'synced' ||
        normalized == 'pending' ||
        normalized == 'error') {
      return normalized;
    }
    return fallback;
  }

  static String _readCloudString(Object? value, {String fallback = ''}) {
    if (value is String) return value;
    if (value == null) return fallback;
    return value.toString();
  }

  static int? _readCloudInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

  static bool _readCloudBool(Object? value) {
    if (value is bool) return value;
    if (value is int) return value != 0;
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      return normalized == 'true' || normalized == '1';
    }
    return false;
  }
}
