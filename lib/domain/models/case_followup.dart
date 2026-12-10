import 'package:flutter/foundation.dart';
import 'package:equiaprende/domain/models/student_case.dart';

@immutable
class CaseFollowup {
  const CaseFollowup({
    this.id,
    required this.caseId,
    this.caseCode,
    required this.actionTaken,
    required this.responsibleAuthor,
    required this.resultingStatus,
    required this.loggedAt,
    this.remoteId,
    this.syncStatus = 'pending',
  });

  final int? id;
  final int caseId;
  final String? caseCode;
  final String actionTaken;
  final String responsibleAuthor;
  final CaseStatus resultingStatus;
  final DateTime loggedAt;
  final String? remoteId;
  final String syncStatus;

  CaseFollowup copyWith({
    int? id,
    int? caseId,
    String? caseCode,
    String? actionTaken,
    String? responsibleAuthor,
    CaseStatus? resultingStatus,
    DateTime? loggedAt,
    String? remoteId,
    String? syncStatus,
  }) {
    return CaseFollowup(
      id: id ?? this.id,
      caseId: caseId ?? this.caseId,
      caseCode: caseCode ?? this.caseCode,
      actionTaken: actionTaken ?? this.actionTaken,
      responsibleAuthor: responsibleAuthor ?? this.responsibleAuthor,
      resultingStatus: resultingStatus ?? this.resultingStatus,
      loggedAt: loggedAt ?? this.loggedAt,
      remoteId: remoteId ?? this.remoteId,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'case_id': caseId,
      'action_taken': actionTaken,
      'responsible_author': responsibleAuthor,
      'resulting_status': resultingStatus.dbKey,
      'logged_at': loggedAt.toIso8601String(),
      'remote_id': remoteId,
      'sync_status': syncStatus,
    };
  }

  factory CaseFollowup.fromMap(Map<String, Object?> map) {
    return CaseFollowup(
      id: map['id'] as int?,
      caseId: (map['case_id'] as int?) ?? 0,
      caseCode: map['case_code'] as String?,
      actionTaken: (map['action_taken'] as String?) ?? '',
      responsibleAuthor: (map['responsible_author'] as String?) ?? '',
      resultingStatus: CaseStatus.fromDbKey(
        (map['resulting_status'] as String?) ?? 'en_seguimiento',
      ),
      loggedAt: DateTime.tryParse((map['logged_at'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      remoteId: map['remote_id'] as String?,
      syncStatus: _normalizeSyncStatus(
        map['sync_status'] as String?,
        fallback: 'pending',
      ),
    );
  }

  Map<String, Object?> toCloudJson() {
    return <String, Object?>{
      if (remoteId != null && remoteId!.isNotEmpty) 'remote_id': remoteId,
      if (caseCode != null && caseCode!.isNotEmpty) 'case_code': caseCode,
      'action_taken': actionTaken,
      'responsible_author': responsibleAuthor,
      'resulting_status': resultingStatus.dbKey,
      'logged_at': loggedAt.toUtc().toIso8601String(),
    };
  }

  factory CaseFollowup.fromCloudJson(Map<String, dynamic> map) {
    final rawRemoteId = map['remote_id'] ?? map['remoteId'] ?? map['id'];
    final remoteIdStr = rawRemoteId?.toString().trim();
    final rawCaseCode = map['case_code'] ?? map['caseCode'];
    final caseCodeStr = rawCaseCode?.toString().trim();
    final loggedAtStr =
        _readCloudString(map['logged_at'] ?? map['loggedAt']);

    return CaseFollowup(
      caseId: _readCloudInt(map['case_id'] ?? map['caseId']) ?? 0,
      caseCode:
          caseCodeStr != null && caseCodeStr.isNotEmpty ? caseCodeStr : null,
      actionTaken:
          _readCloudString(map['action_taken'] ?? map['actionTaken']),
      responsibleAuthor: _readCloudString(
        map['responsible_author'] ?? map['responsibleAuthor'],
      ),
      resultingStatus: CaseStatus.fromDbKey(
        _readCloudString(
          map['resulting_status'] ?? map['resultingStatus'],
          fallback: 'en_seguimiento',
        ),
      ),
      loggedAt: DateTime.tryParse(loggedAtStr) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      remoteId:
          remoteIdStr != null && remoteIdStr.isNotEmpty ? remoteIdStr : null,
      syncStatus: _normalizeSyncStatus(
        (map['sync_status'] ?? map['syncStatus'])?.toString(),
        fallback: 'synced',
      ),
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
}
