import 'package:flutter/foundation.dart';
import 'package:equiaprende/domain/models/student_case.dart';

@immutable
class GuardianReport {
  const GuardianReport({
    this.id,
    required this.remoteId,
    required this.caseId,
    required this.caseCode,
    required this.schoolCode,
    required this.title,
    required this.summary,
    this.homeRecommendations = '',
    required this.teacherName,
    required this.caseStatus,
    required this.publishedAt,
    this.guardianReadAt,
    this.syncStatus = 'pending',
    this.ackPending = false,
  });

  final int? id;
  final String remoteId;
  final int caseId;
  final String caseCode;
  final String schoolCode;
  final String title;
  final String summary;
  final String homeRecommendations;
  final String teacherName;
  final CaseStatus caseStatus;
  final DateTime publishedAt;
  final DateTime? guardianReadAt;
  final String syncStatus;
  final bool ackPending;

  bool get isReadByGuardian => guardianReadAt != null;

  GuardianReport copyWith({
    int? id,
    String? remoteId,
    int? caseId,
    String? caseCode,
    String? schoolCode,
    String? title,
    String? summary,
    String? homeRecommendations,
    String? teacherName,
    CaseStatus? caseStatus,
    DateTime? publishedAt,
    DateTime? guardianReadAt,
    String? syncStatus,
    bool? ackPending,
  }) {
    return GuardianReport(
      id: id ?? this.id,
      remoteId: remoteId ?? this.remoteId,
      caseId: caseId ?? this.caseId,
      caseCode: caseCode ?? this.caseCode,
      schoolCode: schoolCode ?? this.schoolCode,
      title: title ?? this.title,
      summary: summary ?? this.summary,
      homeRecommendations: homeRecommendations ?? this.homeRecommendations,
      teacherName: teacherName ?? this.teacherName,
      caseStatus: caseStatus ?? this.caseStatus,
      publishedAt: publishedAt ?? this.publishedAt,
      guardianReadAt: guardianReadAt ?? this.guardianReadAt,
      syncStatus: syncStatus ?? this.syncStatus,
      ackPending: ackPending ?? this.ackPending,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'remote_id': remoteId,
      'case_id': caseId,
      'case_code': caseCode,
      'school_code': schoolCode,
      'title': title,
      'summary': summary,
      'home_recommendations': homeRecommendations,
      'teacher_name': teacherName,
      'case_status': caseStatus.dbKey,
      'published_at': publishedAt.toUtc().toIso8601String(),
      'guardian_read_at': guardianReadAt?.toUtc().toIso8601String(),
      'sync_status': syncStatus,
      'ack_pending': ackPending ? 1 : 0,
    };
  }

  factory GuardianReport.fromMap(Map<String, Object?> map) {
    final readRaw = map['guardian_read_at'] as String?;
    return GuardianReport(
      id: map['id'] as int?,
      remoteId: (map['remote_id'] as String?) ?? '',
      caseId: (map['case_id'] as int?) ?? 0,
      caseCode: (map['case_code'] as String?) ?? '',
      schoolCode: (map['school_code'] as String?) ?? 'AND-PARROQUIAL',
      title: (map['title'] as String?) ?? '',
      summary: (map['summary'] as String?) ?? '',
      homeRecommendations: (map['home_recommendations'] as String?) ?? '',
      teacherName: (map['teacher_name'] as String?) ?? '',
      caseStatus: CaseStatus.fromDbKey(
        (map['case_status'] as String?) ?? 'en_seguimiento',
      ),
      publishedAt: DateTime.tryParse((map['published_at'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      guardianReadAt:
          readRaw != null && readRaw.isNotEmpty ? DateTime.tryParse(readRaw) : null,
      syncStatus: (map['sync_status'] as String?) ?? 'pending',
      ackPending: ((map['ack_pending'] as int?) ?? 0) != 0,
    );
  }

  Map<String, Object?> toCloudJson() {
    return <String, Object?>{
      'remote_id': remoteId,
      'case_code': caseCode,
      'title': title,
      'summary': summary,
      'home_recommendations': homeRecommendations,
      'teacher_name': teacherName,
      'case_status': caseStatus.dbKey,
      'published_at': publishedAt.toUtc().toIso8601String(),
      if (guardianReadAt != null)
        'guardian_read_at': guardianReadAt!.toUtc().toIso8601String(),
    };
  }

  factory GuardianReport.fromCloudJson(Map<String, dynamic> map) {
    final readRaw = (map['guardian_read_at'] ?? map['guardianReadAt'])?.toString();
    final pubRaw = (map['published_at'] ?? map['publishedAt'])?.toString() ?? '';
    return GuardianReport(
      remoteId: (map['remote_id'] ?? map['remoteId'] ?? '').toString().trim(),
      caseId: 0,
      caseCode: (map['case_code'] ?? map['caseCode'] ?? '').toString().trim(),
      schoolCode: (map['school_code'] ?? map['schoolCode'] ?? '').toString().trim(),
      title: (map['title'] ?? '').toString().trim(),
      summary: (map['summary'] ?? '').toString().trim(),
      homeRecommendations:
          (map['home_recommendations'] ?? map['homeRecommendations'] ?? '')
              .toString()
              .trim(),
      teacherName: (map['teacher_name'] ?? map['teacherName'] ?? '').toString().trim(),
      caseStatus: CaseStatus.fromDbKey(
        (map['case_status'] ?? map['caseStatus'] ?? 'en_seguimiento').toString(),
      ),
      publishedAt: DateTime.tryParse(pubRaw) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      guardianReadAt:
          readRaw != null && readRaw.trim().isNotEmpty ? DateTime.tryParse(readRaw.trim()) : null,
      syncStatus: 'synced',
      ackPending: false,
    );
  }
}
