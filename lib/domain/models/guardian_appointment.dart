import 'package:flutter/foundation.dart';

enum AppointmentStatus {
  programada('programada', 'Programada'),
  realizada('realizada', 'Realizada'),
  reprogramada('reprogramada', 'Reprogramada'),
  cancelada('cancelada', 'Cancelada');

  const AppointmentStatus(this.dbKey, this.label);

  final String dbKey;
  final String label;

  static AppointmentStatus fromDbKey(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final item in AppointmentStatus.values) {
      if (item.dbKey == normalized) {
        return item;
      }
    }
    return AppointmentStatus.programada;
  }
}

@immutable
class GuardianAppointment {
  const GuardianAppointment({
    this.id,
    required this.remoteId,
    required this.caseId,
    required this.caseCode,
    this.schoolCode = '',
    required this.scheduledAt,
    required this.teacherName,
    required this.sessionSummary,
    this.relevantInfo = '',
    this.status = AppointmentStatus.programada,
    this.guardianConfirmedAt,
    required this.createdAt,
    this.syncStatus = 'pending',
    this.confirmPending = false,
  });

  final int? id;
  final String remoteId;
  final int caseId;
  final String caseCode;
  final String schoolCode;
  final DateTime scheduledAt;
  final String teacherName;
  final String sessionSummary;
  final String relevantInfo;
  final AppointmentStatus status;
  final DateTime? guardianConfirmedAt;
  final DateTime createdAt;
  final String syncStatus;
  final bool confirmPending;

  bool get isConfirmedByGuardian => guardianConfirmedAt != null;

  GuardianAppointment copyWith({
    int? id,
    String? remoteId,
    int? caseId,
    String? caseCode,
    String? schoolCode,
    DateTime? scheduledAt,
    String? teacherName,
    String? sessionSummary,
    String? relevantInfo,
    AppointmentStatus? status,
    DateTime? guardianConfirmedAt,
    bool clearConfirmedAt = false,
    DateTime? createdAt,
    String? syncStatus,
    bool? confirmPending,
  }) {
    return GuardianAppointment(
      id: id ?? this.id,
      remoteId: remoteId ?? this.remoteId,
      caseId: caseId ?? this.caseId,
      caseCode: caseCode ?? this.caseCode,
      schoolCode: schoolCode ?? this.schoolCode,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      teacherName: teacherName ?? this.teacherName,
      sessionSummary: sessionSummary ?? this.sessionSummary,
      relevantInfo: relevantInfo ?? this.relevantInfo,
      status: status ?? this.status,
      guardianConfirmedAt: clearConfirmedAt
          ? null
          : (guardianConfirmedAt ?? this.guardianConfirmedAt),
      createdAt: createdAt ?? this.createdAt,
      syncStatus: syncStatus ?? this.syncStatus,
      confirmPending: confirmPending ?? this.confirmPending,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'remote_id': remoteId,
      'case_id': caseId,
      'case_code': caseCode,
      'school_code': schoolCode,
      'scheduled_at': scheduledAt.toUtc().toIso8601String(),
      'teacher_name': teacherName,
      'session_summary': sessionSummary,
      'relevant_info': relevantInfo,
      'status': status.dbKey,
      'guardian_confirmed_at': guardianConfirmedAt?.toUtc().toIso8601String(),
      'created_at': createdAt.toUtc().toIso8601String(),
      'sync_status': syncStatus,
      'confirm_pending': confirmPending ? 1 : 0,
    };
  }

  factory GuardianAppointment.fromMap(Map<String, Object?> map) {
    final confRaw = map['guardian_confirmed_at']?.toString();
    final createdRaw = map['created_at']?.toString();
    final schedRaw = map['scheduled_at']?.toString();
    return GuardianAppointment(
      id: _readInt(map['id']),
      remoteId: (map['remote_id'] ?? '').toString().trim(),
      caseId: _readInt(map['case_id']) ?? 0,
      caseCode: (map['case_code'] ?? '').toString().trim(),
      schoolCode: (map['school_code'] ?? '').toString().trim(),
      scheduledAt: schedRaw != null && schedRaw.trim().isNotEmpty
          ? (DateTime.tryParse(schedRaw.trim()) ?? DateTime.now().toUtc())
          : DateTime.now().toUtc(),
      teacherName: (map['teacher_name'] ?? '').toString().trim(),
      sessionSummary: (map['session_summary'] ?? '').toString(),
      relevantInfo: (map['relevant_info'] ?? '').toString(),
      status: AppointmentStatus.fromDbKey(map['status']?.toString()),
      guardianConfirmedAt: confRaw != null && confRaw.trim().isNotEmpty
          ? DateTime.tryParse(confRaw.trim())
          : null,
      createdAt: createdRaw != null && createdRaw.trim().isNotEmpty
          ? (DateTime.tryParse(createdRaw.trim()) ?? DateTime.now().toUtc())
          : DateTime.now().toUtc(),
      syncStatus: (map['sync_status'] ?? 'synced').toString(),
      confirmPending: ((map['confirm_pending'] as int?) ?? 0) != 0,
    );
  }

  Map<String, Object?> toCloudJson() {
    return <String, Object?>{
      'remote_id': remoteId,
      'case_code': caseCode,
      'scheduled_at': scheduledAt.toUtc().toIso8601String(),
      'teacher_name': teacherName,
      'session_summary': sessionSummary,
      'relevant_info': relevantInfo,
      'status': status.dbKey,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  factory GuardianAppointment.fromCloudJson(Map<String, dynamic> map) {
    final confRaw =
        (map['guardian_confirmed_at'] ?? map['guardianConfirmedAt'])?.toString();
    final schedRaw =
        (map['scheduled_at'] ?? map['scheduledAt'] ?? map['fecha_cita'])
            ?.toString();
    final createdRaw =
        (map['created_at'] ?? map['createdAt'] ?? map['creado_en'])?.toString();
    return GuardianAppointment(
      remoteId: (map['remote_id'] ?? map['remoteId'] ?? map['id_remoto'] ?? '')
          .toString()
          .trim(),
      caseId: 0,
      caseCode:
          (map['case_code'] ?? map['caseCode'] ?? map['codigo_caso'] ?? '')
              .toString()
              .trim(),
      schoolCode: (map['school_code'] ?? '').toString().trim(),
      scheduledAt: schedRaw != null && schedRaw.trim().isNotEmpty
          ? (DateTime.tryParse(schedRaw.trim()) ?? DateTime.now().toUtc())
          : DateTime.now().toUtc(),
      teacherName:
          (map['teacher_name'] ?? map['teacherName'] ?? map['nombre_docente'] ?? '')
              .toString()
              .trim(),
      sessionSummary: (map['session_summary'] ??
              map['sessionSummary'] ??
              map['resumen_sesion'] ??
              '')
          .toString(),
      relevantInfo: (map['relevant_info'] ??
              map['relevantInfo'] ??
              map['info_relevante'] ??
              '')
          .toString(),
      status: AppointmentStatus.fromDbKey(
        (map['status'] ?? map['estado_cita'])?.toString(),
      ),
      guardianConfirmedAt: confRaw != null && confRaw.trim().isNotEmpty
          ? DateTime.tryParse(confRaw.trim())
          : null,
      createdAt: createdRaw != null && createdRaw.trim().isNotEmpty
          ? (DateTime.tryParse(createdRaw.trim()) ?? DateTime.now().toUtc())
          : DateTime.now().toUtc(),
      syncStatus: 'synced',
    );
  }

  static int? _readInt(Object? raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw.trim());
    return null;
  }
}
