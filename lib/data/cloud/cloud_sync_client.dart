import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:equiaprende/domain/models/case_followup.dart';
import 'package:equiaprende/domain/models/guardian_appointment.dart';
import 'package:equiaprende/domain/models/guardian_notification.dart';
import 'package:equiaprende/domain/models/guardian_report.dart';
import 'package:equiaprende/domain/models/student_case.dart';
import 'package:equiaprende/domain/models/user_account.dart';

class CloudOfflineException implements Exception {
  const CloudOfflineException(this.message);

  final String message;

  @override
  String toString() => message;
}

class CloudSyncException implements Exception {
  const CloudSyncException(this.message, {this.unauthorized = false});

  final String message;
  final bool unauthorized;

  @override
  String toString() => message;
}

class CloudStepPayload {
  const CloudStepPayload({
    required this.caseCode,
    required this.stepNumber,
    required this.isCompleted,
    this.notes = '',
    this.completedAt,
  });

  final String caseCode;
  final int stepNumber;
  final bool isCompleted;
  final String notes;
  final DateTime? completedAt;

  Map<String, Object?> toCloudJson() {
    return <String, Object?>{
      'case_code': caseCode,
      'step_number': stepNumber,
      'is_completed': isCompleted,
      'notes': notes,
      if (completedAt != null)
        'completed_at': completedAt!.toUtc().toIso8601String(),
    };
  }

  factory CloudStepPayload.fromCloudJson(Map<String, dynamic> map) {
    final compRaw = (map['completed_at'] ?? map['completedAt'])?.toString();
    return CloudStepPayload(
      caseCode: (map['case_code'] ?? map['caseCode'] ?? '').toString().trim(),
      stepNumber: _readInt(map['step_number'] ?? map['stepNumber']) ?? 1,
      isCompleted: _readBool(map['is_completed'] ?? map['isCompleted']),
      notes: (map['notes'] ?? '').toString(),
      completedAt: compRaw != null && compRaw.trim().isNotEmpty
          ? DateTime.tryParse(compRaw.trim())
          : null,
    );
  }

  static int? _readInt(Object? raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw.trim());
    return null;
  }

  static bool _readBool(Object? raw) {
    if (raw is bool) return raw;
    if (raw is int) return raw != 0;
    if (raw is String) {
      final s = raw.trim().toLowerCase();
      return s == 'true' || s == '1';
    }
    return false;
  }
}

class CloudSyncResult {
  const CloudSyncResult({
    required this.pushedCount,
    required this.pulledCount,
    required this.syncedAt,
    required this.message,
    this.schoolCode = '',
    this.schoolName = '',
    this.remoteCases = const <StudentCase>[],
    this.remoteSteps = const <CloudStepPayload>[],
    this.remoteFollowups = const <CaseFollowup>[],
    this.remoteReports = const <GuardianReport>[],
    this.remoteAppointments = const <GuardianAppointment>[],
    this.remoteNotifications = const <GuardianNotification>[],
    this.syncedCaseCodes = const <String>[],
    this.syncedReportIds = const <String>[],
    this.syncedAppointmentIds = const <String>[],
    this.deletedAppointmentIds = const <String>[],
    this.acknowledgedReportIds = const <String>[],
    this.confirmedAppointmentIds = const <String>[],
    this.readNotificationIds = const <String>[],
  });

  final int pushedCount;
  final int pulledCount;
  final DateTime syncedAt;
  final String message;
  final String schoolCode;
  final String schoolName;
  final List<StudentCase> remoteCases;
  final List<CloudStepPayload> remoteSteps;
  final List<CaseFollowup> remoteFollowups;
  final List<GuardianReport> remoteReports;
  final List<GuardianAppointment> remoteAppointments;
  final List<GuardianNotification> remoteNotifications;
  final List<String> syncedCaseCodes;
  final List<String> syncedReportIds;
  final List<String> syncedAppointmentIds;
  final List<String> deletedAppointmentIds;
  final List<String> acknowledgedReportIds;
  final List<String> confirmedAppointmentIds;
  final List<String> readNotificationIds;
}

class CloudSyncClient {
  CloudSyncClient({
    http.Client? httpClient,
    Uri? serviceUri,
    this.isEnabled = true,
  })  : _httpClient = httpClient ?? http.Client(),
        _ownsClient = httpClient == null,
        _serviceUri = serviceUri ?? _defaultServiceUri;

  factory CloudSyncClient.live() => CloudSyncClient(isEnabled: true);

  factory CloudSyncClient.disabled() => CloudSyncClient(isEnabled: false);

  static final Uri _defaultServiceUri = Uri.parse(
    const String.fromEnvironment(
      'EQUIAPRENDE_CLOUD_GATEWAY',
      defaultValue:
          'https://nnylhqmfpdoghslgxdwz.supabase.co/functions/v1/equiaprende-cloud',
    ),
  );

  static const Duration requestTimeout = Duration(seconds: 15);

  final http.Client _httpClient;
  final bool _ownsClient;
  final Uri _serviceUri;
  final bool isEnabled;

  void close() {
    if (_ownsClient) {
      _httpClient.close();
    }
  }

  Future<AuthResult> authenticate({
    required String identifier,
    required String password,
    required UserRole role,
  }) async {
    if (!isEnabled) {
      throw const CloudOfflineException(
        'Sincronizacion en linea deshabilitada en este entorno.',
      );
    }

    final response = await _postJson(
      body: <String, Object?>{
        'action': 'login',
        'identifier': identifier.trim(),
        'password': password,
        'role': role.dbKey,
      },
    );

    final map = _decodeJsonMap(response.bodyBytes);
    final ok = map['ok'] == true;
    final locked = _readInt(map['locked_remaining_seconds']) ?? 0;
    final msg = (map['message'] ?? '').toString().trim();

    if (!ok) {
      return AuthResult(
        ok: false,
        message: msg.isNotEmpty
            ? msg
            : 'No fue posible validar tus credenciales en el establecimiento.',
        lockedRemainingSeconds: locked,
      );
    }

    final userRaw = _asDynamicMap(map['user']);
    final token = (map['session_token'] ?? '').toString().trim();
    if (userRaw == null || token.isEmpty) {
      throw const CloudSyncException(
        'Respuesta de sesion incompleta desde el servidor.',
      );
    }

    final user = UserAccount.fromCloudJson(userRaw);
    return AuthResult(
      ok: true,
      user: user,
      sessionToken: token,
      message:
          msg.isNotEmpty ? msg : 'Sesion iniciada como ${user.displayName}.',
    );
  }

  Future<void> logout(String sessionToken) async {
    if (!isEnabled || sessionToken.trim().isEmpty) return;
    try {
      await _postJson(
        sessionToken: sessionToken,
        body: const <String, Object?>{'action': 'logout'},
      );
    } catch (_) {
      // El cierre local se completa aunque no haya red en ese instante.
    }
  }

  Future<String?> changePassword({
    required String sessionToken,
    required String currentPassword,
    required String newPassword,
  }) async {
    if (!isEnabled || sessionToken.trim().isEmpty) {
      throw const CloudOfflineException(
        'Se requiere conexion para actualizar tu contrasena en la nube.',
      );
    }

    final response = await _postJson(
      sessionToken: sessionToken,
      body: <String, Object?>{
        'action': 'change_password',
        'current_password': currentPassword,
        'new_password': newPassword,
      },
    );

    final map = _decodeJsonMap(response.bodyBytes);
    if (map['ok'] == true) {
      return null;
    }
    final msg = (map['message'] ?? '').toString().trim();
    return msg.isNotEmpty ? msg : 'No se pudo actualizar la contrasena.';
  }

  Future<CloudSyncResult> pushAndPull({
    required String sessionToken,
    required String schoolCode,
    List<StudentCase> localPendingCases = const <StudentCase>[],
    List<CloudStepPayload> localPendingSteps = const <CloudStepPayload>[],
    List<CaseFollowup> localPendingFollowups = const <CaseFollowup>[],
    List<GuardianReport> localPendingReports = const <GuardianReport>[],
    List<GuardianAppointment> localPendingAppointments =
        const <GuardianAppointment>[],
    List<String> deletedCaseCodes = const <String>[],
    List<String> deletedAppointmentIds = const <String>[],
    List<String> acknowledgedReportIds = const <String>[],
    List<String> confirmedAppointmentIds = const <String>[],
    List<String> readNotificationIds = const <String>[],
  }) async {
    if (!isEnabled) {
      throw const CloudOfflineException(
        'Sincronizacion en la nube no disponible en modo local.',
      );
    }
    if (sessionToken.trim().isEmpty) {
      throw const CloudSyncException(
        'Inicia sesion nuevamente para sincronizar con tu establecimiento.',
        unauthorized: true,
      );
    }

    final cleanedDeletes = _cleanList(deletedCaseCodes);
    final cleanedDeletedAppointments = _cleanList(deletedAppointmentIds);
    final cleanedAcks = _cleanList(acknowledgedReportIds);
    final cleanedConfirms = _cleanList(confirmedAppointmentIds);
    final cleanedReadNotifs = _cleanList(readNotificationIds);

    final encodedCases = localPendingCases.map((StudentCase item) {
      final json = Map<String, Object?>.from(item.toCloudJson());
      json.remove('remote_id');
      if (schoolCode.trim().isNotEmpty) {
        json['school_code'] = schoolCode.trim();
      }
      return json;
    }).toList();

    final encodedSteps = localPendingSteps
        .where((CloudStepPayload s) => s.caseCode.trim().isNotEmpty)
        .map((CloudStepPayload s) => s.toCloudJson())
        .toList();

    final caseCodeByLocalId = <int, String>{
      for (final c in localPendingCases)
        if (c.id != null && c.caseCode.trim().isNotEmpty)
          c.id!: c.caseCode.trim(),
    };

    final encodedFollowups = localPendingFollowups
        .map((CaseFollowup item) {
          final json = Map<String, Object?>.from(item.toCloudJson());
          final resolvedCode =
              ((json['case_code'] as String?) ?? '').trim().isNotEmpty
                  ? (json['case_code'] as String).trim()
                  : (caseCodeByLocalId[item.caseId] ?? '');
          if (resolvedCode.isNotEmpty) {
            json['case_code'] = resolvedCode;
          }
          final existingRemote = (json['remote_id'] as String?)?.trim() ?? '';
          if (existingRemote.isEmpty) {
            final codePart =
                resolvedCode.isNotEmpty ? resolvedCode : 'CASE-${item.caseId}';
            json['remote_id'] =
                'fu-$codePart-${item.loggedAt.toUtc().microsecondsSinceEpoch}';
          }
          return json;
        })
        .where(
          (Map<String, Object?> m) =>
              ((m['case_code'] as String?) ?? '').trim().isNotEmpty,
        )
        .toList();

    final encodedReports = localPendingReports
        .where(
          (GuardianReport r) =>
              r.caseCode.trim().isNotEmpty && r.remoteId.trim().isNotEmpty,
        )
        .map((GuardianReport r) => r.toCloudJson())
        .toList();

    final encodedAppointments = localPendingAppointments
        .where(
          (GuardianAppointment a) =>
              a.caseCode.trim().isNotEmpty && a.remoteId.trim().isNotEmpty,
        )
        .map((GuardianAppointment a) => a.toCloudJson())
        .toList();

    final response = await _postJson(
      sessionToken: sessionToken,
      body: <String, Object?>{
        'action': 'sync',
        'deletions': cleanedDeletes,
        'deleted_appointment_ids': cleanedDeletedAppointments,
        'cases': encodedCases,
        'steps': encodedSteps,
        'followups': encodedFollowups,
        'reports': encodedReports,
        'appointments': encodedAppointments,
        'acknowledged_report_ids': cleanedAcks,
        'confirmed_appointment_ids': cleanedConfirms,
        'read_notification_ids': cleanedReadNotifs,
      },
    );

    final decoded = _decodeJsonMap(response.bodyBytes);
    if (decoded['ok'] != true) {
      final serverMsg = _extractServerMessage(decoded);
      final isUnauth = response.statusCode == 401 || response.statusCode == 403;
      throw CloudSyncException(
        serverMsg ?? 'No fue posible sincronizar con el establecimiento.',
        unauthorized: isUnauth,
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw CloudSyncException(
        _extractServerMessage(decoded) ??
            'El servidor respondio con codigo ${response.statusCode}.',
        unauthorized: response.statusCode == 401 || response.statusCode == 403,
      );
    }

    final schoolMap = _asDynamicMap(decoded['school']);
    final remoteSchoolCode =
        (schoolMap?['code'] ?? schoolCode).toString().trim();
    final remoteSchoolName = (schoolMap?['name'] ?? '').toString().trim();

    final remoteCases = _decodeCases(decoded['cases']);
    final remoteSteps = _decodeSteps(decoded['steps']);
    final remoteFollowups = _decodeFollowups(decoded['followups']);
    final remoteReports = _decodeReports(
      decoded['reports'],
      fallbackSchoolCode: remoteSchoolCode,
    );
    final remoteAppointments = _decodeAppointments(
      decoded['appointments'],
      fallbackSchoolCode: remoteSchoolCode,
    );
    final remoteNotifications = _decodeNotifications(
      decoded['notifications'],
      fallbackSchoolCode: remoteSchoolCode,
    );

    final rawTime = (decoded['server_time'] ?? decoded['serverTime'])?.toString();
    final syncedAt = rawTime != null && rawTime.trim().isNotEmpty
        ? (DateTime.tryParse(rawTime.trim())?.toUtc() ?? DateTime.now().toUtc())
        : DateTime.now().toUtc();

    final pushedCount = encodedCases.length +
        encodedFollowups.length +
        encodedReports.length +
        encodedAppointments.length +
        cleanedDeletes.length +
        cleanedDeletedAppointments.length +
        cleanedAcks.length +
        cleanedConfirms.length +
        cleanedReadNotifs.length;
    final pulledCount = remoteCases.length +
        remoteReports.length +
        remoteAppointments.length +
        remoteNotifications.length;

    final syncedCodes = <String>{
      for (final c in localPendingCases)
        if (c.caseCode.trim().isNotEmpty) c.caseCode.trim(),
      for (final f in localPendingFollowups)
        if ((f.caseCode ?? '').trim().isNotEmpty) f.caseCode!.trim(),
      for (final r in localPendingReports)
        if (r.caseCode.trim().isNotEmpty) r.caseCode.trim(),
      for (final a in localPendingAppointments)
        if (a.caseCode.trim().isNotEmpty) a.caseCode.trim(),
      ...cleanedDeletes,
    }.toList();

    final syncedReportIds = <String>[
      for (final r in localPendingReports)
        if (r.remoteId.trim().isNotEmpty) r.remoteId.trim(),
    ];

    final syncedAppointmentIds = <String>[
      for (final a in localPendingAppointments)
        if (a.remoteId.trim().isNotEmpty) a.remoteId.trim(),
    ];

    return CloudSyncResult(
      pushedCount: pushedCount,
      pulledCount: pulledCount,
      syncedAt: syncedAt,
      message: pushedCount == 0
          ? 'Datos actualizados desde la nube del establecimiento.'
          : 'Nube sincronizada: $pushedCount cambio(s) enviado(s).',
      schoolCode: remoteSchoolCode,
      schoolName: remoteSchoolName,
      remoteCases: remoteCases,
      remoteSteps: remoteSteps,
      remoteFollowups: remoteFollowups,
      remoteReports: remoteReports,
      remoteAppointments: remoteAppointments,
      remoteNotifications: remoteNotifications,
      syncedCaseCodes: syncedCodes,
      syncedReportIds: syncedReportIds,
      syncedAppointmentIds: syncedAppointmentIds,
      deletedAppointmentIds: cleanedDeletedAppointments,
      acknowledgedReportIds: cleanedAcks,
      confirmedAppointmentIds: cleanedConfirms,
      readNotificationIds: cleanedReadNotifs,
    );
  }

  Future<http.Response> _postJson({
    required Map<String, Object?> body,
    String? sessionToken,
  }) async {
    if (_serviceUri.scheme.toLowerCase() != 'https' ||
        _serviceUri.host.trim().isEmpty) {
      throw const CloudSyncException(
        'El canal seguro del servicio institucional no es valido.',
      );
    }

    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json; charset=utf-8',
      if (sessionToken != null && sessionToken.trim().isNotEmpty)
        'Authorization': 'Bearer ${sessionToken.trim()}',
    };

    try {
      return await _httpClient
          .post(
            _serviceUri,
            headers: headers,
            body: jsonEncode(body),
          )
          .timeout(requestTimeout);
    } on SocketException {
      throw const CloudOfflineException(
        'Sin conexion a internet. Tus registros quedan resguardados en este dispositivo.',
      );
    } on TimeoutException {
      throw const CloudOfflineException(
        'Tiempo de espera agotado al conectar con la nube.',
      );
    } on HandshakeException {
      throw const CloudSyncException(
        'No se pudo establecer una conexion cifrada segura.',
      );
    } catch (e) {
      if (e is CloudOfflineException || e is CloudSyncException) {
        rethrow;
      }
      throw const CloudOfflineException(
        'No fue posible conectar con el servidor en este momento.',
      );
    }
  }

  List<StudentCase> _decodeCases(Object? raw) {
    if (raw is! List) return const <StudentCase>[];
    final out = <StudentCase>[];
    for (final item in raw) {
      final map = _asDynamicMap(item);
      if (map == null) continue;
      final parsed = StudentCase.fromCloudJson(map);
      if (parsed.caseCode.trim().isNotEmpty) {
        out.add(parsed);
      }
    }
    return out;
  }

  List<CloudStepPayload> _decodeSteps(Object? raw) {
    if (raw is! List) return const <CloudStepPayload>[];
    final out = <CloudStepPayload>[];
    for (final item in raw) {
      final map = _asDynamicMap(item);
      if (map == null) continue;
      final parsed = CloudStepPayload.fromCloudJson(map);
      if (parsed.caseCode.trim().isNotEmpty) {
        out.add(parsed);
      }
    }
    return out;
  }

  List<CaseFollowup> _decodeFollowups(Object? raw) {
    if (raw is! List) return const <CaseFollowup>[];
    final out = <CaseFollowup>[];
    for (final item in raw) {
      final map = _asDynamicMap(item);
      if (map == null) continue;
      final parsed = CaseFollowup.fromCloudJson(map);
      if (parsed.actionTaken.trim().isNotEmpty) {
        out.add(parsed);
      }
    }
    return out;
  }

  List<GuardianReport> _decodeReports(
    Object? raw, {
    required String fallbackSchoolCode,
  }) {
    if (raw is! List) return const <GuardianReport>[];
    final out = <GuardianReport>[];
    for (final item in raw) {
      final map = _asDynamicMap(item);
      if (map == null) continue;
      final parsed = GuardianReport.fromCloudJson(map);
      if (parsed.remoteId.trim().isNotEmpty &&
          parsed.caseCode.trim().isNotEmpty) {
        out.add(
          parsed.schoolCode.isEmpty
              ? parsed.copyWith(schoolCode: fallbackSchoolCode)
              : parsed,
        );
      }
    }
    return out;
  }

  List<GuardianAppointment> _decodeAppointments(
    Object? raw, {
    required String fallbackSchoolCode,
  }) {
    if (raw is! List) return const <GuardianAppointment>[];
    final out = <GuardianAppointment>[];
    for (final item in raw) {
      final map = _asDynamicMap(item);
      if (map == null) continue;
      final parsed = GuardianAppointment.fromCloudJson(map);
      if (parsed.remoteId.trim().isNotEmpty &&
          parsed.caseCode.trim().isNotEmpty) {
        out.add(
          parsed.schoolCode.isEmpty
              ? parsed.copyWith(schoolCode: fallbackSchoolCode)
              : parsed,
        );
      }
    }
    return out;
  }

  List<GuardianNotification> _decodeNotifications(
    Object? raw, {
    required String fallbackSchoolCode,
  }) {
    if (raw is! List) return const <GuardianNotification>[];
    final out = <GuardianNotification>[];
    for (final item in raw) {
      final map = _asDynamicMap(item);
      if (map == null) continue;
      final parsed = GuardianNotification.fromCloudJson(map);
      if (parsed.remoteId.trim().isNotEmpty && parsed.title.isNotEmpty) {
        out.add(
          parsed.schoolCode.isEmpty
              ? parsed.copyWith(schoolCode: fallbackSchoolCode)
              : parsed,
        );
      }
    }
    return out;
  }

  Map<String, dynamic> _decodeJsonMap(List<int> bodyBytes) {
    if (bodyBytes.isEmpty) {
      throw const CloudSyncException('Respuesta vacia del servidor.');
    }
    final text = utf8.decode(bodyBytes, allowMalformed: true).trim();
    if (text.isEmpty) {
      throw const CloudSyncException('Respuesta vacia del servidor.');
    }
    try {
      final decoded = jsonDecode(text);
      final map = _asDynamicMap(decoded);
      if (map != null) return map;
    } on FormatException {
      throw const CloudSyncException('Respuesta inesperada del servidor.');
    }
    throw const CloudSyncException('Formato de respuesta no compatible.');
  }

  Map<String, dynamic>? _asDynamicMap(Object? raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) {
      final result = <String, dynamic>{};
      raw.forEach((Object? k, Object? v) {
        if (k != null) result[k.toString()] = v;
      });
      return result;
    }
    return null;
  }

  String? _extractServerMessage(Map<String, dynamic> map) {
    final raw = map['message'] ?? map['error'] ?? map['detail'];
    if (raw is String && raw.trim().isNotEmpty) return raw.trim();
    return null;
  }

  int? _readInt(Object? raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw.trim());
    return null;
  }

  List<String> _cleanList(List<String> items) {
    return items
        .map((String s) => s.trim())
        .where((String s) => s.isNotEmpty)
        .toSet()
        .toList();
  }
}
