import 'package:flutter/foundation.dart';

enum GuardianChangeType {
  nuevoInforme('nuevo_informe', 'Nuevo informe'),
  nuevaCita('nueva_cita', 'Nueva cita'),
  actualizacionCita('actualizacion_cita', 'Cita actualizada'),
  avanceProtocolo('avance_protocolo', 'Avance de protocolo'),
  actualizacionCaso('actualizacion_caso', 'Actualizacion de caso');

  const GuardianChangeType(this.dbKey, this.label);

  final String dbKey;
  final String label;

  static GuardianChangeType fromDbKey(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final item in GuardianChangeType.values) {
      if (item.dbKey == normalized) {
        return item;
      }
    }
    return GuardianChangeType.actualizacionCaso;
  }
}

@immutable
class GuardianNotification {
  const GuardianNotification({
    this.id,
    required this.remoteId,
    required this.caseCode,
    this.schoolCode = '',
    required this.guardianEmail,
    required this.changeType,
    required this.title,
    required this.message,
    this.teacherName = '',
    this.referenceRemoteId = '',
    this.readAt,
    required this.createdAt,
    this.notifiedLocally = false,
    this.readPending = false,
  });

  final int? id;
  final String remoteId;
  final String caseCode;
  final String schoolCode;
  final String guardianEmail;
  final GuardianChangeType changeType;
  final String title;
  final String message;
  final String teacherName;
  final String referenceRemoteId;
  final DateTime? readAt;
  final DateTime createdAt;
  final bool notifiedLocally;
  final bool readPending;

  bool get isRead => readAt != null;

  GuardianNotification copyWith({
    int? id,
    String? remoteId,
    String? caseCode,
    String? schoolCode,
    String? guardianEmail,
    GuardianChangeType? changeType,
    String? title,
    String? message,
    String? teacherName,
    String? referenceRemoteId,
    DateTime? readAt,
    bool clearReadAt = false,
    DateTime? createdAt,
    bool? notifiedLocally,
    bool? readPending,
  }) {
    return GuardianNotification(
      id: id ?? this.id,
      remoteId: remoteId ?? this.remoteId,
      caseCode: caseCode ?? this.caseCode,
      schoolCode: schoolCode ?? this.schoolCode,
      guardianEmail: guardianEmail ?? this.guardianEmail,
      changeType: changeType ?? this.changeType,
      title: title ?? this.title,
      message: message ?? this.message,
      teacherName: teacherName ?? this.teacherName,
      referenceRemoteId: referenceRemoteId ?? this.referenceRemoteId,
      readAt: clearReadAt ? null : (readAt ?? this.readAt),
      createdAt: createdAt ?? this.createdAt,
      notifiedLocally: notifiedLocally ?? this.notifiedLocally,
      readPending: readPending ?? this.readPending,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'remote_id': remoteId,
      'case_code': caseCode,
      'school_code': schoolCode,
      'guardian_email': guardianEmail.trim().toLowerCase(),
      'change_type': changeType.dbKey,
      'title': title,
      'message': message,
      'teacher_name': teacherName,
      'reference_remote_id': referenceRemoteId,
      'read_at': readAt?.toUtc().toIso8601String(),
      'created_at': createdAt.toUtc().toIso8601String(),
      'notified_locally': notifiedLocally ? 1 : 0,
      'read_pending': readPending ? 1 : 0,
    };
  }

  factory GuardianNotification.fromMap(Map<String, Object?> map) {
    final readRaw = map['read_at']?.toString();
    final createdRaw = map['created_at']?.toString();
    return GuardianNotification(
      id: _readInt(map['id']),
      remoteId: (map['remote_id'] ?? '').toString().trim(),
      caseCode: (map['case_code'] ?? '').toString().trim(),
      schoolCode: (map['school_code'] ?? '').toString().trim(),
      guardianEmail: (map['guardian_email'] ?? '').toString().trim().toLowerCase(),
      changeType: GuardianChangeType.fromDbKey(map['change_type']?.toString()),
      title: (map['title'] ?? '').toString().trim(),
      message: (map['message'] ?? '').toString(),
      teacherName: (map['teacher_name'] ?? '').toString().trim(),
      referenceRemoteId: (map['reference_remote_id'] ?? '').toString().trim(),
      readAt: readRaw != null && readRaw.trim().isNotEmpty
          ? DateTime.tryParse(readRaw.trim())
          : null,
      createdAt: createdRaw != null && createdRaw.trim().isNotEmpty
          ? (DateTime.tryParse(createdRaw.trim()) ?? DateTime.now().toUtc())
          : DateTime.now().toUtc(),
      notifiedLocally: ((map['notified_locally'] as int?) ?? 0) != 0,
      readPending: ((map['read_pending'] as int?) ?? 0) != 0,
    );
  }

  factory GuardianNotification.fromCloudJson(Map<String, dynamic> map) {
    final readRaw = (map['read_at'] ?? map['leida_en'])?.toString();
    final createdRaw = (map['created_at'] ?? map['creado_en'])?.toString();
    return GuardianNotification(
      remoteId: (map['remote_id'] ?? map['id_remoto'] ?? '').toString().trim(),
      caseCode: (map['case_code'] ?? map['codigo_caso'] ?? '').toString().trim(),
      schoolCode: (map['school_code'] ?? '').toString().trim(),
      guardianEmail:
          (map['guardian_email'] ?? map['correo_apoderado'] ?? '')
              .toString()
              .trim()
              .toLowerCase(),
      changeType: GuardianChangeType.fromDbKey(
        (map['change_type'] ?? map['tipo_cambio'])?.toString(),
      ),
      title: (map['title'] ?? map['titulo'] ?? '').toString().trim(),
      message: (map['message'] ?? map['mensaje'] ?? '').toString(),
      teacherName:
          (map['teacher_name'] ?? map['nombre_docente'] ?? '').toString().trim(),
      referenceRemoteId: (map['reference_remote_id'] ??
              map['referencia_id_remoto'] ??
              '')
          .toString()
          .trim(),
      readAt: readRaw != null && readRaw.trim().isNotEmpty
          ? DateTime.tryParse(readRaw.trim())
          : null,
      createdAt: createdRaw != null && createdRaw.trim().isNotEmpty
          ? (DateTime.tryParse(createdRaw.trim()) ?? DateTime.now().toUtc())
          : DateTime.now().toUtc(),
    );
  }

  static int? _readInt(Object? raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw.trim());
    return null;
  }
}
