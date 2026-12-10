import 'dart:async';

import 'package:flutter/material.dart';
import 'package:equiaprende/core/notifications/local_notification_service.dart';
import 'package:equiaprende/core/security/auth_security.dart';
import 'package:equiaprende/data/cloud/cloud_sync_client.dart';
import 'package:equiaprende/data/database/app_database.dart';
import 'package:equiaprende/data/database/csv_sync_service.dart';
import 'package:equiaprende/domain/models/action_step_progress.dart';
import 'package:equiaprende/domain/models/app_preferences.dart';
import 'package:equiaprende/domain/models/case_followup.dart';
import 'package:equiaprende/domain/models/guardian_appointment.dart';
import 'package:equiaprende/domain/models/guardian_notification.dart';
import 'package:equiaprende/domain/models/guardian_report.dart';
import 'package:equiaprende/domain/models/inclusion_profile.dart';
import 'package:equiaprende/domain/models/kpi_summary.dart';
import 'package:equiaprende/domain/models/student_case.dart';
import 'package:equiaprende/domain/models/user_account.dart';

enum DataViewState {
  loading,
  empty,
  loaded,
  error,
}

enum CloudSyncPhase {
  localOnly,
  syncing,
  synced,
  offlineError,
}

class EquiAprendeController extends ChangeNotifier {
  EquiAprendeController({
    AppDatabase? database,
    CloudSyncClient? cloudClient,
    LocalNotificationService? notificationService,
    UserAccount? initialUser,
    bool requireAuthentication = false,
    bool enableAutoPolling = false,
  })  : _database = database ?? AppDatabase.instance,
        _cloudClient = cloudClient ?? CloudSyncClient.disabled(),
        _notificationService =
            notificationService ?? LocalNotificationService(),
        _initialUser = initialUser,
        _requireAuthentication = requireAuthentication,
        _enableAutoPolling = enableAutoPolling,
        _currentUser = initialUser ??
            (requireAuthentication ? null : _buildFallbackDefaultDocente()) {
    _csvSyncService = CsvSyncService(_database);
  }

  static UserAccount _buildFallbackDefaultDocente() {
    final epoch = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    return UserAccount(
      id: 1,
      username: 'coordinacion.pie@colegioparroquialandacollo.cl',
      displayName: 'Equipo Docente PIE',
      role: UserRole.docente,
      schoolCode: AppDatabase.defaultSchoolCode,
      schoolName: AppDatabase.defaultSchoolName,
      isActive: true,
      isDefaultPassword: false,
      createdAt: epoch,
      updatedAt: epoch,
    );
  }

  final AppDatabase _database;
  final CloudSyncClient _cloudClient;
  final LocalNotificationService _notificationService;
  final UserAccount? _initialUser;
  final bool _requireAuthentication;
  final bool _enableAutoPolling;
  late final CsvSyncService _csvSyncService;

  LocalNotificationService get notificationService => _notificationService;

  DataViewState _viewState = DataViewState.loading;
  DataViewState get viewState => _viewState;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  ThemeMode get themeMode => ThemeMode.light;

  AppPreferences _preferences = const AppPreferences();
  AppPreferences get preferences => _preferences;

  bool get enableAnimations => _preferences.enableAnimations;
  double get textScaleFactor => _preferences.textScaleFactor;

  UserAccount? _currentUser;
  UserAccount? get currentUser => _currentUser;

  bool get isAuthenticated => _currentUser != null;
  bool get isDocente => _currentUser?.isDocente ?? false;
  bool get isApoderado => _currentUser?.isApoderado ?? false;

  String get activeSchoolCode =>
      _currentUser?.schoolCode ?? AppDatabase.defaultSchoolCode;
  String get activeSchoolName =>
      _currentUser?.schoolName ?? AppDatabase.defaultSchoolName;

  List<StudentCase> _cases = const <StudentCase>[];
  List<StudentCase> get cases => _cases;

  List<GuardianReport> _guardianReports = const <GuardianReport>[];
  List<GuardianReport> get guardianReports => _guardianReports;

  List<GuardianAppointment> _guardianAppointments =
      const <GuardianAppointment>[];
  List<GuardianAppointment> get guardianAppointments => _guardianAppointments;

  List<GuardianNotification> _guardianNotifications =
      const <GuardianNotification>[];
  List<GuardianNotification> get guardianNotifications =>
      _guardianNotifications;

  int get unreadNotificationsCount =>
      _guardianNotifications.where((GuardianNotification n) => !n.isRead).length;

  int get unconfirmedAppointmentsCount => _guardianAppointments
      .where(
        (GuardianAppointment a) =>
            !a.isConfirmedByGuardian &&
            a.status != AppointmentStatus.cancelada &&
            a.status != AppointmentStatus.realizada,
      )
      .length;

  GuardianNotification? _activeInAppAlert;
  GuardianNotification? get activeInAppAlert => _activeInAppAlert;

  void dismissInAppAlert() {
    if (_activeInAppAlert != null) {
      _activeInAppAlert = null;
      _safeNotifyListeners();
    }
  }

  KpiSummary _kpiSummary = KpiSummary.empty();
  KpiSummary get kpiSummary => _kpiSummary;

  List<Map<String, Object?>> _auditLogs = const <Map<String, Object?>>[];
  List<Map<String, Object?>> get auditLogs => _auditLogs;

  InclusionProfileType? _profileFilter;
  InclusionProfileType? get profileFilter => _profileFilter;

  CaseStatus? _statusFilter;
  CaseStatus? get statusFilter => _statusFilter;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  String _sessionToken = '';
  bool get hasCloudSession => _cloudClient.isEnabled && _sessionToken.isNotEmpty;

  CloudSyncPhase _syncPhase = CloudSyncPhase.localOnly;
  CloudSyncPhase get syncPhase => _syncPhase;

  String? _syncStatusMessage;
  String? get syncStatusMessage => _syncStatusMessage;

  DateTime? _lastSyncedAt;
  DateTime? get lastSyncedAt => _lastSyncedAt;

  int _pendingSyncCount = 0;
  int get pendingSyncCount => _pendingSyncCount;

  Future<bool>? _syncInFlight;
  Timer? _pollingTimer;
  bool _resyncRequested = false;
  bool _explicitlyLoggedOut = false;
  bool _disposed = false;

  Future<void> initialize() async {
    _viewState = DataViewState.loading;
    _errorMessage = null;
    _safeNotifyListeners();

    try {
      _preferences = await _database.getAppPreferences();
      _sessionToken = await _database.getSessionToken();

      final users = await _database.getAllUsers();

      if (_explicitlyLoggedOut) {
        _currentUser = null;
      } else if (_initialUser != null) {
        UserAccount? matched;
        for (final user in users) {
          final sameId =
              _initialUser.id != null && user.id == _initialUser.id;
          final sameUsername = user.username.toLowerCase() ==
              _initialUser.username.toLowerCase();
          if ((sameId || sameUsername) && user.role == _initialUser.role) {
            matched = user;
            break;
          }
        }
        _currentUser = matched ?? _initialUser;
      } else {
        final restored = await _database.getRestoredSessionUser();
        if (restored != null) {
          _currentUser = restored;
        } else if (!_requireAuthentication) {
          UserAccount? seededDocente;
          for (final user in users) {
            if (user.isDocente && user.isActive) {
              seededDocente = user;
              break;
            }
          }
          _currentUser = seededDocente ??
              (users.isNotEmpty ? users.first : _buildFallbackDefaultDocente());
        } else {
          _currentUser = null;
        }
      }

      _lastSyncedAt = await _database.getLastSuccessfulSyncAt();
      _syncPhase = hasCloudSession
          ? CloudSyncPhase.synced
          : CloudSyncPhase.localOnly;

      if (isApoderado) {
        unawaited(_notificationService.requestPermissionIfNeeded());
      }

      await refreshAll();
      _configurePollingTimer();

      if (!_disposed && isAuthenticated && hasCloudSession) {
        unawaited(syncWithCloud());
      }
    } catch (e) {
      _viewState = DataViewState.error;
      _errorMessage =
          'No se pudo inicializar el almacenamiento del dispositivo: $e';
      _safeNotifyListeners();
    }
  }

  void _configurePollingTimer() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
    if (!_enableAutoPolling ||
        _disposed ||
        !isAuthenticated ||
        !hasCloudSession) {
      return;
    }
    // shortcut: 6s polling keeps live notifications near-instant without FCM service keys; switch to Realtime/FCM if >500 concurrent guardians.
    _pollingTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (!_disposed &&
          isAuthenticated &&
          hasCloudSession &&
          _syncInFlight == null) {
        unawaited(syncWithCloud());
      }
    });
  }

  Future<void> refreshAll() async {
    try {
      _errorMessage = null;
      final user = _currentUser;

      if (user == null) {
        _cases = const <StudentCase>[];
        _guardianReports = const <GuardianReport>[];
        _guardianAppointments = const <GuardianAppointment>[];
        _guardianNotifications = const <GuardianNotification>[];
        _activeInAppAlert = null;
        _kpiSummary = KpiSummary.empty();
        _pendingSyncCount = 0;
        _viewState = DataViewState.empty;
        _safeNotifyListeners();
        return;
      }

      if (user.isApoderado) {
        final guardianCases = await _database.getCases(
          schoolCode: user.schoolCode,
          guardianEmail: user.username,
          profileFilter: _profileFilter,
          statusFilter: _statusFilter,
          searchQuery: _searchQuery,
        );
        final reports = await _database.getReportsForGuardian(
          schoolCode: user.schoolCode,
          guardianEmail: user.username,
        );
        final appointments = await _database.getAppointmentsForGuardian(
          schoolCode: user.schoolCode,
          guardianEmail: user.username,
        );
        final unalerted = await _database.getUnalertedNotificationsForGuardian(
          schoolCode: user.schoolCode,
          guardianEmail: user.username,
        );
        if (unalerted.isNotEmpty) {
          await _database.markNotificationsAlertedLocally(
            unalerted.map((GuardianNotification n) => n.remoteId).toList(),
          );
          _activeInAppAlert = unalerted.first;
          for (final item in unalerted.take(3)) {
            await _notificationService.showGuardianNotification(item);
          }
        }
        final notifications = await _database.getNotificationsForGuardian(
          schoolCode: user.schoolCode,
          guardianEmail: user.username,
        );
        final ackCount =
            (await _database.getPendingAcknowledgedReportIds()).length;
        final confCount =
            (await _database.getPendingConfirmedAppointmentIds()).length;
        final readNotifCount =
            (await _database.getPendingReadNotificationIds()).length;
        if (_disposed) return;

        _cases = guardianCases;
        _guardianReports = reports;
        _guardianAppointments = appointments;
        _guardianNotifications = notifications;
        _kpiSummary = KpiSummary.empty();
        _pendingSyncCount = ackCount + confCount + readNotifCount;
        _auditLogs = const <Map<String, Object?>>[];
        _viewState = _cases.isEmpty ? DataViewState.empty : DataViewState.loaded;
        _safeNotifyListeners();
        return;
      }

      final fetchedCases = await _database.getCases(
        schoolCode: user.schoolCode,
        profileFilter: _profileFilter,
        statusFilter: _statusFilter,
        searchQuery: _searchQuery,
      );
      final summary = await _database.computeKpiSummary(
        schoolCode: user.schoolCode,
      );
      final schoolReports =
          await _database.getReportsForSchool(user.schoolCode);
      final schoolAppointments =
          await _database.getAppointmentsForSchool(user.schoolCode);
      final logs = await _database.getRecentAuditLogs();

      if (_disposed) return;

      _cases = fetchedCases;
      _guardianReports = schoolReports;
      _guardianAppointments = schoolAppointments;
      _guardianNotifications = const <GuardianNotification>[];
      _activeInAppAlert = null;
      _kpiSummary = summary;
      _pendingSyncCount = summary.pendingSyncCount;
      _auditLogs = logs;

      _viewState = _cases.isEmpty ? DataViewState.empty : DataViewState.loaded;
      _safeNotifyListeners();
    } catch (e) {
      _viewState = DataViewState.error;
      _errorMessage =
          'Error al consultar los registros en el dispositivo: $e';
      _safeNotifyListeners();
    }
  }

  Future<AuthResult> login({
    required String identifier,
    required String password,
    UserRole role = UserRole.docente,
  }) async {
    if (_cloudClient.isEnabled) {
      try {
        final cloudRes = await _cloudClient.authenticate(
          identifier: identifier,
          password: password,
          role: role,
        );
        if (!cloudRes.ok || cloudRes.user == null) {
          _safeNotifyListeners();
          return cloudRes;
        }

        final storedUser = await _database.upsertVerifiedCloudUser(
          cloudRes.user!,
          passwordForOfflineCache: password,
          sessionToken: cloudRes.sessionToken,
        );
        _explicitlyLoggedOut = false;
        _currentUser = storedUser;
        _sessionToken = cloudRes.sessionToken ?? '';
        _syncPhase = _sessionToken.isNotEmpty
            ? CloudSyncPhase.synced
            : CloudSyncPhase.localOnly;
        _errorMessage = null;

        if (storedUser.isApoderado) {
          unawaited(_notificationService.requestPermissionIfNeeded());
        }

        await refreshAll();
        _configurePollingTimer();
        if (_sessionToken.isNotEmpty) {
          await syncWithCloud();
        }
        return cloudRes.copyWithUser(storedUser);
      } on CloudOfflineException {
        // Sin red disponible: verifica respaldo local cifrado con PBKDF2.
      } on CloudSyncException catch (e) {
        return AuthResult(ok: false, message: e.message);
      }
    }

    final localResult = await _database.authenticateUser(
      identifier: identifier,
      password: password,
      expectedRole: role,
    );
    if (localResult.ok && localResult.user != null) {
      _explicitlyLoggedOut = false;
      _currentUser = localResult.user;
      _sessionToken = '';
      _syncPhase = CloudSyncPhase.localOnly;
      _errorMessage = null;
      if (localResult.user!.isApoderado) {
        unawaited(_notificationService.requestPermissionIfNeeded());
      }
      await refreshAll();
      _configurePollingTimer();
    } else {
      _safeNotifyListeners();
    }
    return localResult;
  }

  Future<void> logout() async {
    _pollingTimer?.cancel();
    _pollingTimer = null;
    final tokenToRevoke = _sessionToken;
    _explicitlyLoggedOut = true;
    _currentUser = null;
    _sessionToken = '';
    _cases = const <StudentCase>[];
    _guardianReports = const <GuardianReport>[];
    _guardianAppointments = const <GuardianAppointment>[];
    _guardianNotifications = const <GuardianNotification>[];
    _activeInAppAlert = null;
    _errorMessage = null;
    _safeNotifyListeners();

    await _database.clearSessionUser();
    if (tokenToRevoke.isNotEmpty) {
      await _cloudClient.logout(tokenToRevoke);
    }
  }

  Future<String?> changeOwnPassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final activeUser = _currentUser;
    if (activeUser == null || activeUser.id == null) {
      return 'No hay una sesion activa para actualizar la contrasena.';
    }

    final strengthError = AuthSecurity.validatePasswordStrength(newPassword);
    if (strengthError != null) {
      return strengthError;
    }

    if (hasCloudSession) {
      try {
        final cloudErr = await _cloudClient.changePassword(
          sessionToken: _sessionToken,
          currentPassword: currentPassword,
          newPassword: newPassword,
        );
        if (cloudErr != null) {
          return cloudErr;
        }
        await _database.changeUserPassword(
          userId: activeUser.id!,
          currentPassword: currentPassword,
          newPassword: newPassword,
          skipCurrentVerification: true,
        );
        _currentUser = activeUser.copyWith(isDefaultPassword: false);
        await refreshAll();
        return null;
      } on CloudOfflineException catch (e) {
        return e.message;
      } on CloudSyncException catch (e) {
        return e.message;
      }
    }

    final error = await _database.changeUserPassword(
      userId: activeUser.id!,
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    if (error == null) {
      _currentUser = activeUser.copyWith(isDefaultPassword: false);
      await refreshAll();
    }
    return error;
  }

  Future<void> updatePreferences(AppPreferences newPreferences) async {
    final normalizedScale =
        newPreferences.textScaleFactor.clamp(0.9, 1.35).toDouble();
    final sanitized =
        newPreferences.copyWith(textScaleFactor: normalizedScale);
    _preferences = sanitized;
    _safeNotifyListeners();
    await _database.saveAppPreferences(sanitized);
  }

  Future<void> setFilters({
    InclusionProfileType? profile,
    bool clearProfile = false,
    CaseStatus? status,
    bool clearStatus = false,
    String? search,
  }) async {
    if (clearProfile) {
      _profileFilter = null;
    } else if (profile != null) {
      _profileFilter = profile;
    }

    if (clearStatus) {
      _statusFilter = null;
    } else if (status != null) {
      _statusFilter = status;
    }

    if (search != null) {
      _searchQuery = search;
    }

    await _refreshFilteredCasesOnly();
  }

  Future<void> clearAllFilters() async {
    _profileFilter = null;
    _statusFilter = null;
    _searchQuery = '';
    await _refreshFilteredCasesOnly();
  }

  Future<void> _refreshFilteredCasesOnly() async {
    final user = _currentUser;
    if (user == null) return;
    try {
      _cases = await _database.getCases(
        schoolCode: user.schoolCode,
        guardianEmail: user.isApoderado ? user.username : null,
        profileFilter: _profileFilter,
        statusFilter: _statusFilter,
        searchQuery: _searchQuery,
      );
      if (_disposed) return;
      _viewState = _cases.isEmpty ? DataViewState.empty : DataViewState.loaded;
      _safeNotifyListeners();
    } catch (e) {
      _viewState = DataViewState.error;
      _errorMessage = 'Error al filtrar expedientes: $e';
      _safeNotifyListeners();
    }
  }

  String _denyIfApoderado() {
    const msg =
        'Permiso denegado: el perfil Apoderado es de consulta de informes y calendario.';
    _errorMessage = msg;
    _safeNotifyListeners();
    return msg;
  }

  Future<int> createCase(StudentCase studentCase) async {
    if (isApoderado) {
      throw StateError(_denyIfApoderado());
    }
    final scoped = studentCase.copyWith(
      schoolCode: activeSchoolCode,
      schoolName: activeSchoolName,
    );
    final newId = await _database.createCase(scoped);
    await refreshAll();
    _scheduleAutoSyncIfEnabled();
    return newId;
  }

  Future<void> updateCase(StudentCase studentCase) async {
    if (isApoderado) {
      _denyIfApoderado();
      return;
    }
    final scoped = studentCase.copyWith(
      schoolCode: activeSchoolCode,
      schoolName: activeSchoolName,
    );
    await _database.updateCase(scoped);
    await refreshAll();
    _scheduleAutoSyncIfEnabled();
  }

  Future<void> deleteCase(int caseId, String caseCode) async {
    if (!isDocente) {
      _denyIfApoderado();
      return;
    }
    await _database.deleteCase(caseId, caseCode);
    await refreshAll();
    _scheduleAutoSyncIfEnabled();
  }

  Future<StudentCase?> getCaseById(int caseId) =>
      _database.getCaseById(caseId);

  Future<List<ActionStepProgress>> getStepsForCase(int caseId) =>
      _database.getStepsForCase(caseId);

  Future<List<CaseFollowup>> getFollowupsForCase(int caseId) {
    if (isApoderado) {
      return Future<List<CaseFollowup>>.value(const <CaseFollowup>[]);
    }
    return _database.getFollowupsForCase(caseId);
  }

  Future<List<GuardianReport>> getReportsForCase(int caseId) =>
      _database.getReportsForCase(caseId);

  Future<List<GuardianAppointment>> getAppointmentsForCase(int caseId) =>
      _database.getAppointmentsForCase(caseId);

  Future<void> toggleProtocolStep({
    required int caseId,
    required int stepNumber,
    required bool isCompleted,
    required String responsibleAuthor,
    required String stepTitle,
  }) async {
    if (!isDocente) {
      _denyIfApoderado();
      return;
    }
    await _database.toggleProtocolStep(
      caseId: caseId,
      stepNumber: stepNumber,
      isCompleted: isCompleted,
      responsibleAuthor: responsibleAuthor,
      stepTitle: stepTitle,
    );
    await refreshAll();
    _scheduleAutoSyncIfEnabled();
  }

  Future<void> addFollowupEntry({
    required int caseId,
    required String actionTaken,
    required String responsibleAuthor,
    required CaseStatus newStatus,
  }) async {
    if (!isDocente) {
      _denyIfApoderado();
      return;
    }
    await _database.addFollowupEntry(
      caseId: caseId,
      actionTaken: actionTaken,
      responsibleAuthor: responsibleAuthor,
      newStatus: newStatus,
    );
    await refreshAll();
    _scheduleAutoSyncIfEnabled();
  }

  Future<GuardianReport?> publishGuardianReport({
    required int caseId,
    required String title,
    required String summary,
    String homeRecommendations = '',
    required String teacherName,
    required CaseStatus caseStatus,
  }) async {
    if (!isDocente) {
      _denyIfApoderado();
      return null;
    }
    final report = await _database.publishGuardianReport(
      caseId: caseId,
      title: title,
      summary: summary,
      homeRecommendations: homeRecommendations,
      teacherName: teacherName,
      caseStatus: caseStatus,
    );
    await refreshAll();
    if (hasCloudSession) {
      await syncWithCloud();
    }
    return report;
  }

  Future<void> acknowledgeGuardianReport(String remoteId) async {
    await _database.acknowledgeGuardianReport(remoteId);
    await refreshAll();
    if (hasCloudSession) {
      await syncWithCloud();
    }
  }

  Future<GuardianAppointment?> scheduleGuardianAppointment({
    required int caseId,
    required DateTime scheduledAt,
    required String teacherName,
    required String sessionSummary,
    String relevantInfo = '',
  }) async {
    if (!isDocente) {
      _denyIfApoderado();
      return null;
    }
    final appt = await _database.scheduleGuardianAppointment(
      caseId: caseId,
      scheduledAt: scheduledAt,
      teacherName: teacherName,
      sessionSummary: sessionSummary,
      relevantInfo: relevantInfo,
    );
    await refreshAll();
    if (hasCloudSession) {
      await syncWithCloud();
    }
    return appt;
  }

  Future<void> updateGuardianAppointmentStatus({
    required String remoteId,
    required AppointmentStatus status,
  }) async {
    if (!isDocente) {
      _denyIfApoderado();
      return;
    }
    await _database.updateGuardianAppointmentStatus(
      remoteId: remoteId,
      status: status,
    );
    await refreshAll();
    if (hasCloudSession) {
      await syncWithCloud();
    }
  }

  Future<void> deleteGuardianAppointment({
    required String remoteId,
    required String caseCode,
  }) async {
    if (!isDocente) {
      _denyIfApoderado();
      return;
    }
    await _database.deleteGuardianAppointment(
      remoteId: remoteId,
      caseCode: caseCode,
    );
    await refreshAll();
    if (hasCloudSession) {
      await syncWithCloud();
    }
  }

  Future<void> confirmGuardianAppointment(String remoteId) async {
    await _database.confirmGuardianAppointment(remoteId);
    await refreshAll();
    if (hasCloudSession) {
      await syncWithCloud();
    }
  }

  Future<void> markNotificationRead(String remoteId) async {
    await _database.markNotificationRead(remoteId);
    if (_activeInAppAlert?.remoteId == remoteId) {
      _activeInAppAlert = null;
    }
    await refreshAll();
    _scheduleAutoSyncIfEnabled();
  }

  Future<void> markAllNotificationsRead() async {
    final user = _currentUser;
    if (user == null) return;
    await _database.markAllNotificationsRead(
      schoolCode: user.schoolCode,
      guardianEmail: user.username,
    );
    _activeInAppAlert = null;
    await refreshAll();
    _scheduleAutoSyncIfEnabled();
  }

  Future<bool> syncWithCloud() async {
    if (_disposed) return false;
    if (_syncInFlight != null) {
      _resyncRequested = true;
      await _syncInFlight;
      if (_disposed || !hasCloudSession) return false;
      if (_syncInFlight != null) {
        return _syncInFlight!;
      }
      if (!_resyncRequested) {
        return _syncPhase == CloudSyncPhase.synced;
      }
      _resyncRequested = false;
    }

    final future = _performSyncWithCloud();
    _syncInFlight = future;
    bool syncSucceeded = false;
    try {
      syncSucceeded = await future;
      return syncSucceeded;
    } finally {
      if (identical(_syncInFlight, future)) {
        _syncInFlight = null;
      }
      if (_resyncRequested &&
          syncSucceeded &&
          !_disposed &&
          hasCloudSession) {
        _resyncRequested = false;
        unawaited(syncWithCloud());
      } else {
        _resyncRequested = false;
      }
    }
  }

  Future<bool> _performSyncWithCloud() async {
    if (!hasCloudSession) {
      _syncPhase = CloudSyncPhase.localOnly;
      _syncStatusMessage = null;
      _safeNotifyListeners();
      return false;
    }

    _syncPhase = CloudSyncPhase.syncing;
    _syncStatusMessage = 'Sincronizando con tu establecimiento...';
    _safeNotifyListeners();

    try {
      final schoolCode = activeSchoolCode;
      final maxOutboxId = await _database.getMaxSyncOutboxId();
      final pendingCases = isDocente
          ? await _database.getPendingCasesForSync(schoolCode: schoolCode)
          : const <StudentCase>[];
      final pendingSteps = isDocente
          ? await _database.getPendingStepsForSync(schoolCode: schoolCode)
          : const <CloudStepPayload>[];
      final pendingFollowups = isDocente
          ? await _database.getPendingFollowupsForSync(schoolCode: schoolCode)
          : const <CaseFollowup>[];
      final pendingReports = isDocente
          ? await _database.getPendingReportsForSync(schoolCode: schoolCode)
          : const <GuardianReport>[];
      final pendingAppointments = isDocente
          ? await _database.getPendingAppointmentsForSync(
              schoolCode: schoolCode,
            )
          : const <GuardianAppointment>[];
      final deletedCodes = isDocente
          ? await _database.getPendingDeletedCaseCodes()
          : const <String>[];
      final deletedAppointmentIds = isDocente
          ? await _database.getPendingDeletedAppointmentIds()
          : const <String>[];
      final ackIds = await _database.getPendingAcknowledgedReportIds();
      final confirmedApptIds =
          await _database.getPendingConfirmedAppointmentIds();
      final readNotifIds = await _database.getPendingReadNotificationIds();

      if (_disposed) return false;

      final result = await _cloudClient.pushAndPull(
        sessionToken: _sessionToken,
        schoolCode: schoolCode,
        localPendingCases: pendingCases,
        localPendingSteps: pendingSteps,
        localPendingFollowups: pendingFollowups,
        localPendingReports: pendingReports,
        localPendingAppointments: pendingAppointments,
        deletedCaseCodes: deletedCodes,
        deletedAppointmentIds: deletedAppointmentIds,
        acknowledgedReportIds: ackIds,
        confirmedAppointmentIds: confirmedApptIds,
        readNotificationIds: readNotifIds,
      );

      if (_disposed) return false;

      await _database.markSyncCompleted(
        result.syncedCaseCodes,
        result.syncedAt,
        maxOutboxId: maxOutboxId,
        syncedReportIds: result.syncedReportIds,
        syncedAppointmentIds: result.syncedAppointmentIds,
        deletedAppointmentIds: result.deletedAppointmentIds,
        acknowledgedReportIds: result.acknowledgedReportIds,
        confirmedAppointmentIds: result.confirmedAppointmentIds,
        readNotificationIds: result.readNotificationIds,
      );

      if (result.remoteCases.isNotEmpty ||
          result.remoteSteps.isNotEmpty ||
          result.remoteFollowups.isNotEmpty ||
          result.remoteReports.isNotEmpty ||
          result.remoteAppointments.isNotEmpty ||
          result.remoteNotifications.isNotEmpty) {
        await _database.mergePulledCloudRecords(
          remoteCases: result.remoteCases,
          remoteSteps: result.remoteSteps,
          remoteFollowups: result.remoteFollowups,
          remoteReports: result.remoteReports,
          remoteAppointments: result.remoteAppointments,
          remoteNotifications: result.remoteNotifications,
          syncedAt: result.syncedAt,
        );
      }

      if (_disposed) return false;

      _lastSyncedAt = result.syncedAt;
      _syncPhase = CloudSyncPhase.synced;
      _syncStatusMessage = result.message;

      await refreshAll();

      if (!_disposed && _pendingSyncCount > 0) {
        final latestOutboxId = await _database.getMaxSyncOutboxId();
        if (latestOutboxId > maxOutboxId) {
          _resyncRequested = true;
        }
      }
      return true;
    } catch (e) {
      if (_disposed) return false;

      final String errorText;
      if (e is CloudSyncException) {
        errorText = e.message;
      } else if (e is CloudOfflineException) {
        errorText = e.message;
      } else {
        errorText =
            'No se pudo sincronizar con la nube. Tus cambios quedan guardados en el dispositivo.';
      }

      bool dbAccessible = true;
      try {
        await _database.markSyncFailed(errorText);
      } catch (_) {
        dbAccessible = false;
      }

      _syncPhase = CloudSyncPhase.offlineError;
      _syncStatusMessage = errorText;

      if (dbAccessible && !_disposed) {
        await refreshAll();
      } else {
        _safeNotifyListeners();
      }
      return false;
    }
  }

  void _scheduleAutoSyncIfEnabled() {
    if (_disposed) return;
    if (hasCloudSession) {
      unawaited(syncWithCloud());
    }
  }

  void _safeNotifyListeners() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  Future<CsvImportResult> importCsvText(String rawCsv) async {
    if (!isDocente) {
      return CsvImportResult(
        importedCount: 0,
        skippedCount: 0,
        errors: <String>[_denyIfApoderado()],
      );
    }
    final result = await _csvSyncService.importFromDelimitedText(
      rawCsv,
      forcedSchoolCode: activeSchoolCode,
      forcedSchoolName: activeSchoolName,
    );
    await refreshAll();
    _scheduleAutoSyncIfEnabled();
    return result;
  }

  Future<String> exportCsvText() {
    return _csvSyncService.exportCasesToCsv(schoolCode: activeSchoolCode);
  }

  @override
  void dispose() {
    _disposed = true;
    _pollingTimer?.cancel();
    _cloudClient.close();
    super.dispose();
  }
}

extension _AuthResultCopy on AuthResult {
  AuthResult copyWithUser(UserAccount updatedUser) {
    return AuthResult(
      ok: ok,
      user: updatedUser,
      message: message,
      lockedRemainingSeconds: lockedRemainingSeconds,
      sessionToken: sessionToken,
    );
  }
}
