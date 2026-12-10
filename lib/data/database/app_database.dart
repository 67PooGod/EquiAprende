import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:equiaprende/core/constants/legal_protocols.dart';
import 'package:equiaprende/core/security/auth_security.dart';
import 'package:equiaprende/data/cloud/cloud_sync_client.dart';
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

class AppDatabase {
  AppDatabase({DatabaseFactory? databaseFactory, String? customPath})
      : _databaseFactory = databaseFactory,
        _customPath = customPath;

  static final AppDatabase instance = AppDatabase();

  static const String defaultSchoolCode = 'AND-PARROQUIAL';
  static const String defaultSchoolName = 'Colegio Parroquial de Andacollo';

  static const String _lastSyncAtSettingKey = 'last_successful_sync_at';
  static const String _appPreferencesSettingKey = 'app_preferences_v1';
  static const String _activeSessionUserKey = 'active_session_username';
  static const String _activeSessionRoleKey = 'active_session_role';
  static const String _activeSessionTokenKey = 'active_session_token';
  static const String _authFailedAttemptsKey = 'auth_failed_attempts';
  static const String _authLockedUntilKey = 'auth_locked_until';

  final DatabaseFactory? _databaseFactory;
  final String? _customPath;
  Database? _db;
  int _outboxSeq = 0;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) {
      return _db!;
    }
    _db = await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final factory = _databaseFactory ?? databaseFactory;
    final String dbPath;
    if (_customPath != null) {
      dbPath = _customPath;
    } else {
      final baseDir = await getDatabasesPath();
      dbPath = p.join(baseDir, 'equiaprende_local_v1.db');
    }

    return factory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 6,
        onConfigure: (Database db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (Database db, int version) async {
          await createSchema(db);
        },
        onUpgrade: (Database db, int oldVersion, int newVersion) async {
          await upgradeSchema(db, oldVersion, newVersion);
        },
      ),
    );
  }

  static Future<void> createSchema(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE student_cases (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        case_code TEXT NOT NULL UNIQUE,
        student_initials TEXT NOT NULL,
        grade_level TEXT NOT NULL,
        school_code TEXT NOT NULL DEFAULT 'AND-PARROQUIAL',
        school_name TEXT NOT NULL,
        profile_type TEXT NOT NULL,
        status TEXT NOT NULL,
        initial_situation TEXT NOT NULL,
        teacher_name TEXT NOT NULL,
        guardian_email TEXT NOT NULL DEFAULT '',
        guardian_name TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        is_demo_data INTEGER NOT NULL DEFAULT 0,
        remote_id TEXT,
        sync_status TEXT NOT NULL DEFAULT 'pending',
        last_synced_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE case_step_progress (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        case_id INTEGER NOT NULL,
        step_number INTEGER NOT NULL,
        is_completed INTEGER NOT NULL DEFAULT 0,
        notes TEXT NOT NULL DEFAULT '',
        completed_at TEXT,
        UNIQUE(case_id, step_number),
        FOREIGN KEY(case_id) REFERENCES student_cases(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE case_followups (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        case_id INTEGER NOT NULL,
        action_taken TEXT NOT NULL,
        responsible_author TEXT NOT NULL,
        resulting_status TEXT NOT NULL,
        logged_at TEXT NOT NULL,
        remote_id TEXT,
        sync_status TEXT NOT NULL DEFAULT 'pending',
        last_synced_at TEXT,
        FOREIGN KEY(case_id) REFERENCES student_cases(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE guardian_reports (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        remote_id TEXT NOT NULL UNIQUE,
        case_id INTEGER NOT NULL,
        case_code TEXT NOT NULL,
        school_code TEXT NOT NULL DEFAULT 'AND-PARROQUIAL',
        title TEXT NOT NULL,
        summary TEXT NOT NULL,
        home_recommendations TEXT NOT NULL DEFAULT '',
        teacher_name TEXT NOT NULL,
        case_status TEXT NOT NULL DEFAULT 'en_seguimiento',
        published_at TEXT NOT NULL,
        guardian_read_at TEXT,
        sync_status TEXT NOT NULL DEFAULT 'pending',
        ack_pending INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY(case_id) REFERENCES student_cases(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE guardian_appointments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        remote_id TEXT NOT NULL UNIQUE,
        case_id INTEGER NOT NULL,
        case_code TEXT NOT NULL,
        school_code TEXT NOT NULL DEFAULT 'AND-PARROQUIAL',
        scheduled_at TEXT NOT NULL,
        teacher_name TEXT NOT NULL,
        session_summary TEXT NOT NULL,
        relevant_info TEXT NOT NULL DEFAULT '',
        status TEXT NOT NULL DEFAULT 'programada',
        guardian_confirmed_at TEXT,
        created_at TEXT NOT NULL,
        sync_status TEXT NOT NULL DEFAULT 'pending',
        confirm_pending INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY(case_id) REFERENCES student_cases(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE guardian_notifications (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        remote_id TEXT NOT NULL UNIQUE,
        case_code TEXT NOT NULL DEFAULT '',
        school_code TEXT NOT NULL DEFAULT 'AND-PARROQUIAL',
        guardian_email TEXT NOT NULL,
        change_type TEXT NOT NULL,
        title TEXT NOT NULL,
        message TEXT NOT NULL,
        teacher_name TEXT NOT NULL DEFAULT '',
        reference_remote_id TEXT NOT NULL DEFAULT '',
        read_at TEXT,
        created_at TEXT NOT NULL,
        notified_locally INTEGER NOT NULL DEFAULT 0,
        read_pending INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE audit_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        event_type TEXT NOT NULL,
        detail TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE app_settings (
        setting_key TEXT PRIMARY KEY,
        setting_value TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE sync_outbox (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        entity_type TEXT NOT NULL,
        entity_id INTEGER,
        case_code TEXT NOT NULL,
        operation TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        attempts INTEGER NOT NULL DEFAULT 0,
        last_error TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE app_users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT NOT NULL UNIQUE,
        display_name TEXT NOT NULL,
        role TEXT NOT NULL,
        school_id TEXT NOT NULL DEFAULT '',
        school_code TEXT NOT NULL DEFAULT 'AND-PARROQUIAL',
        school_name TEXT NOT NULL DEFAULT 'Colegio Parroquial de Andacollo',
        password_salt TEXT NOT NULL,
        password_hash TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1,
        is_default_password INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await _createIndexes(db);
  }

  static Future<void> upgradeSchema(
    DatabaseExecutor db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await _addColumnIfMissing(db, 'student_cases', 'remote_id', 'TEXT');
      await _addColumnIfMissing(
        db,
        'student_cases',
        'sync_status',
        "TEXT NOT NULL DEFAULT 'pending'",
      );
      await _addColumnIfMissing(db, 'student_cases', 'last_synced_at', 'TEXT');

      await _addColumnIfMissing(db, 'case_followups', 'remote_id', 'TEXT');
      await _addColumnIfMissing(
        db,
        'case_followups',
        'sync_status',
        "TEXT NOT NULL DEFAULT 'pending'",
      );
      await _addColumnIfMissing(
        db,
        'case_followups',
        'last_synced_at',
        'TEXT',
      );

      await db.execute('''
        CREATE TABLE IF NOT EXISTS sync_outbox (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          entity_type TEXT NOT NULL,
          entity_id INTEGER,
          case_code TEXT NOT NULL,
          operation TEXT NOT NULL,
          payload_json TEXT NOT NULL,
          attempts INTEGER NOT NULL DEFAULT 0,
          last_error TEXT,
          created_at TEXT NOT NULL
        )
      ''');

      await db.rawUpdate('''
        UPDATE case_followups
        SET remote_id = 'fu-' || COALESCE(
          (SELECT case_code FROM student_cases WHERE student_cases.id = case_followups.case_id),
          'CASE-' || case_id
        ) || '-v1-' || id
        WHERE remote_id IS NULL OR remote_id = ''
      ''');
    }

    if (oldVersion < 3) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS app_users (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          username TEXT NOT NULL UNIQUE,
          display_name TEXT NOT NULL,
          role TEXT NOT NULL,
          password_salt TEXT NOT NULL,
          password_hash TEXT NOT NULL,
          is_active INTEGER NOT NULL DEFAULT 1,
          is_default_password INTEGER NOT NULL DEFAULT 1,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL
        )
      ''');
    }

    if (oldVersion < 4) {
      await _addColumnIfMissing(
        db,
        'student_cases',
        'school_code',
        "TEXT NOT NULL DEFAULT 'AND-PARROQUIAL'",
      );
      await _addColumnIfMissing(
        db,
        'student_cases',
        'guardian_email',
        "TEXT NOT NULL DEFAULT ''",
      );
      await _addColumnIfMissing(
        db,
        'student_cases',
        'guardian_name',
        "TEXT NOT NULL DEFAULT ''",
      );

      await _addColumnIfMissing(
        db,
        'app_users',
        'school_id',
        "TEXT NOT NULL DEFAULT ''",
      );
      await _addColumnIfMissing(
        db,
        'app_users',
        'school_code',
        "TEXT NOT NULL DEFAULT 'AND-PARROQUIAL'",
      );
      await _addColumnIfMissing(
        db,
        'app_users',
        'school_name',
        "TEXT NOT NULL DEFAULT 'Colegio Parroquial de Andacollo'",
      );

      await db.execute('''
        CREATE TABLE IF NOT EXISTS guardian_reports (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          remote_id TEXT NOT NULL UNIQUE,
          case_id INTEGER NOT NULL,
          case_code TEXT NOT NULL,
          school_code TEXT NOT NULL DEFAULT 'AND-PARROQUIAL',
          title TEXT NOT NULL,
          summary TEXT NOT NULL,
          home_recommendations TEXT NOT NULL DEFAULT '',
          teacher_name TEXT NOT NULL,
          case_status TEXT NOT NULL DEFAULT 'en_seguimiento',
          published_at TEXT NOT NULL,
          guardian_read_at TEXT,
          sync_status TEXT NOT NULL DEFAULT 'pending',
          ack_pending INTEGER NOT NULL DEFAULT 0,
          FOREIGN KEY(case_id) REFERENCES student_cases(id) ON DELETE CASCADE
        )
      ''');

      // Limpia cuentas admin locales antiguas y ajustes de API eliminados del frontend.
      await db.delete(
        'app_users',
        where: "LOWER(role) = 'admin'",
      );
      await db.delete(
        'app_settings',
        where: "setting_key = 'cloud_config'",
      );
    }

    if (oldVersion < 5) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS guardian_appointments (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          remote_id TEXT NOT NULL UNIQUE,
          case_id INTEGER NOT NULL,
          case_code TEXT NOT NULL,
          school_code TEXT NOT NULL DEFAULT 'AND-PARROQUIAL',
          scheduled_at TEXT NOT NULL,
          teacher_name TEXT NOT NULL,
          session_summary TEXT NOT NULL,
          relevant_info TEXT NOT NULL DEFAULT '',
          status TEXT NOT NULL DEFAULT 'programada',
          guardian_confirmed_at TEXT,
          created_at TEXT NOT NULL,
          sync_status TEXT NOT NULL DEFAULT 'pending',
          confirm_pending INTEGER NOT NULL DEFAULT 0,
          FOREIGN KEY(case_id) REFERENCES student_cases(id) ON DELETE CASCADE
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS guardian_notifications (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          remote_id TEXT NOT NULL UNIQUE,
          case_code TEXT NOT NULL DEFAULT '',
          school_code TEXT NOT NULL DEFAULT 'AND-PARROQUIAL',
          guardian_email TEXT NOT NULL,
          change_type TEXT NOT NULL,
          title TEXT NOT NULL,
          message TEXT NOT NULL,
          teacher_name TEXT NOT NULL DEFAULT '',
          reference_remote_id TEXT NOT NULL DEFAULT '',
          read_at TEXT,
          created_at TEXT NOT NULL,
          notified_locally INTEGER NOT NULL DEFAULT 0,
          read_pending INTEGER NOT NULL DEFAULT 0
        )
      ''');
    }

    if (oldVersion < 6) {
      // Limpia cuentas piloto, casos de prueba y sesiones previas al lanzamiento.
      await db.delete(
        'app_users',
        where: "LOWER(username) LIKE '%@equiaprende.cl'",
      );
      await db.rawDelete(
        "DELETE FROM sync_outbox WHERE case_code IN (SELECT case_code FROM student_cases WHERE is_demo_data = 1 OR case_code LIKE 'DEMO-%' OR case_code LIKE 'LIVE-E2E-%' OR school_code LIKE 'COQ-%')",
      );
      await db.delete(
        'student_cases',
        where:
            "is_demo_data = 1 OR case_code LIKE 'DEMO-%' OR case_code LIKE 'LIVE-E2E-%' OR school_code LIKE 'COQ-%'",
      );
      await db.delete(
        'guardian_notifications',
        where:
            "LOWER(guardian_email) LIKE '%@equiaprende.cl' OR school_code LIKE 'COQ-%'",
      );
      await db.delete(
        'app_settings',
        where:
            "setting_key IN ('active_session_username', 'active_session_role', 'active_session_token', 'last_successful_sync_at')",
      );
    }

    await _createIndexes(db);
  }

  static Future<void> _createIndexes(DatabaseExecutor db) async {
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_cases_profile ON student_cases(profile_type)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_cases_status ON student_cases(status)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_cases_school_code ON student_cases(school_code)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_cases_guardian_email ON student_cases(school_code, guardian_email)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_followups_case ON case_followups(case_id)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_reports_case ON guardian_reports(case_id)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_reports_school ON guardian_reports(school_code, published_at DESC)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_appointments_case ON guardian_appointments(case_id, scheduled_at ASC)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_appointments_school ON guardian_appointments(school_code, scheduled_at ASC)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_notifications_guardian ON guardian_notifications(school_code, guardian_email, created_at DESC)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_cases_sync_status ON student_cases(sync_status)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_followups_sync_status ON case_followups(sync_status)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_outbox_case_code ON sync_outbox(case_code)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_users_role ON app_users(role)',
    );
  }

  static Future<void> _addColumnIfMissing(
    DatabaseExecutor db,
    String tableName,
    String columnName,
    String columnDefinition,
  ) async {
    final columns = await db.rawQuery('PRAGMA table_info($tableName)');
    final exists = columns.any(
      (Map<String, Object?> row) => row['name'] == columnName,
    );
    if (!exists) {
      await db.execute(
        'ALTER TABLE $tableName ADD COLUMN $columnName $columnDefinition',
      );
    }
  }

  Future<UserAccount> upsertVerifiedCloudUser(
    UserAccount cloudUser, {
    String? passwordForOfflineCache,
    String? sessionToken,
  }) async {
    final db = await database;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final cleanEmail = cloudUser.username.trim().toLowerCase();

    final String saltHex = AuthSecurity.generateSaltHex();
    final String hashHex = passwordForOfflineCache != null &&
            passwordForOfflineCache.isNotEmpty
        ? AuthSecurity.hashPasswordPbkdf2(
            password: passwordForOfflineCache,
            saltHex: saltHex,
          )
        : '';

    late final UserAccount stored;
    await db.transaction<void>((Transaction txn) async {
      final existing = await txn.query(
        'app_users',
        where: 'LOWER(username) = ?',
        whereArgs: <Object?>[cleanEmail],
        limit: 1,
      );

      if (existing.isEmpty) {
        final id = await txn.insert('app_users', <String, Object?>{
          'username': cleanEmail,
          'display_name': cloudUser.displayName,
          'role': cloudUser.role.dbKey,
          'school_id': cloudUser.schoolId,
          'school_code': cloudUser.schoolCode,
          'school_name': cloudUser.schoolName,
          'password_salt': saltHex,
          'password_hash': hashHex,
          'is_active': 1,
          'is_default_password': cloudUser.isDefaultPassword ? 1 : 0,
          'created_at': nowIso,
          'updated_at': nowIso,
        });
        stored = cloudUser.copyWith(id: id, username: cleanEmail);
      } else {
        final row = existing.first;
        final id = row['id'] as int;
        await txn.update(
          'app_users',
          <String, Object?>{
            'display_name': cloudUser.displayName,
            'role': cloudUser.role.dbKey,
            'school_id': cloudUser.schoolId,
            'school_code': cloudUser.schoolCode,
            'school_name': cloudUser.schoolName,
            if (hashHex.isNotEmpty) 'password_salt': saltHex,
            if (hashHex.isNotEmpty) 'password_hash': hashHex,
            'is_active': 1,
            'is_default_password': cloudUser.isDefaultPassword ? 1 : 0,
            'updated_at': nowIso,
          },
          where: 'id = ?',
          whereArgs: <Object?>[id],
        );
        stored = cloudUser.copyWith(id: id, username: cleanEmail);
      }

      await _setSettingTxn(txn, _activeSessionUserKey, cleanEmail);
      await _setSettingTxn(txn, _activeSessionRoleKey, cloudUser.role.dbKey);
      if (sessionToken != null) {
        await _setSettingTxn(txn, _activeSessionTokenKey, sessionToken);
      }
      await _setSettingTxn(txn, _authFailedAttemptsKey, '0');
      await _setSettingTxn(txn, _authLockedUntilKey, '');
      await _logAuditTxn(
        txn,
        'INICIO_SESION_NUBE',
        'Sesion verificada en ${cloudUser.schoolName} (${cloudUser.role.label}).',
      );
    });

    return stored;
  }

  Future<AuthResult> authenticateUser({
    required String identifier,
    required String password,
    UserRole? expectedRole,
  }) async {
    final db = await database;

    final lockedUntilRaw = await getSetting(_authLockedUntilKey);
    if (lockedUntilRaw != null && lockedUntilRaw.trim().isNotEmpty) {
      final lockedUntil = DateTime.tryParse(lockedUntilRaw.trim())?.toUtc();
      final nowUtc = DateTime.now().toUtc();
      if (lockedUntil != null && nowUtc.isBefore(lockedUntil)) {
        final remaining =
            lockedUntil.difference(nowUtc).inSeconds.clamp(1, 60);
        return AuthResult(
          ok: false,
          message:
              'Acceso bloqueado temporalmente por seguridad. Intenta nuevamente en ${remaining}s.',
          lockedRemainingSeconds: remaining,
        );
      }
      await setSetting(_authLockedUntilKey, '');
      await setSetting(_authFailedAttemptsKey, '0');
    }

    final normalizedIdentifier = _normalizeLoginIdentifier(
      identifier,
      expectedRole: expectedRole,
    );
    if (normalizedIdentifier.isEmpty || password.isEmpty) {
      return const AuthResult(
        ok: false,
        message: 'Ingresa tu correo y contrasena para continuar.',
      );
    }

    final rows = await db.query(
      'app_users',
      where: 'LOWER(username) = ?',
      whereArgs: <Object?>[normalizedIdentifier],
      limit: 1,
    );

    if (rows.isEmpty) {
      return _handleFailedLoginAttempt(db, normalizedIdentifier);
    }

    final row = rows.first;
    final user = UserAccount.fromMap(row);
    if (expectedRole != null && user.role != expectedRole) {
      return AuthResult(
        ok: false,
        message:
            'Esta cuenta pertenece al perfil ${user.role.label}. Cambia el perfil seleccionado arriba.',
      );
    }

    if (!user.isActive) {
      await db.insert('audit_logs', <String, Object?>{
        'event_type': 'LOGIN_CUENTA_INACTIVA',
        'detail': 'Intento de acceso en cuenta desactivada (${user.username}).',
        'created_at': DateTime.now().toIso8601String(),
      });
      return const AuthResult(
        ok: false,
        message:
            'Esta cuenta se encuentra desactivada en el establecimiento.',
      );
    }

    final saltHex = (row['password_salt'] as String?) ?? '';
    final expectedHashHex = (row['password_hash'] as String?) ?? '';
    final valid = AuthSecurity.verifyPassword(
      password: password,
      saltHex: saltHex,
      expectedHashHex: expectedHashHex,
    );

    if (!valid) {
      return _handleFailedLoginAttempt(db, user.username);
    }

    await setSetting(_authFailedAttemptsKey, '0');
    await setSetting(_authLockedUntilKey, '');
    await setSetting(_activeSessionUserKey, user.username);
    await setSetting(_activeSessionRoleKey, user.role.dbKey);

    await db.insert('audit_logs', <String, Object?>{
      'event_type': 'INICIO_SESION',
      'detail':
          'Ingreso en ${user.schoolName} como ${user.displayName} (${user.role.label}).',
      'created_at': DateTime.now().toIso8601String(),
    });

    return AuthResult(
      ok: true,
      user: user,
      message: 'Sesion iniciada como ${user.displayName}.',
    );
  }

  Future<AuthResult> _handleFailedLoginAttempt(
    Database db,
    String attemptedIdentifier,
  ) async {
    final currentRaw = await getSetting(_authFailedAttemptsKey);
    final currentAttempts = int.tryParse((currentRaw ?? '0').trim()) ?? 0;
    final nextAttempts = currentAttempts + 1;

    if (nextAttempts >= 5) {
      const lockSeconds = 60;
      final lockedUntil =
          DateTime.now().toUtc().add(const Duration(seconds: lockSeconds));
      await setSetting(_authFailedAttemptsKey, nextAttempts.toString());
      await setSetting(_authLockedUntilKey, lockedUntil.toIso8601String());
      await db.insert('audit_logs', <String, Object?>{
        'event_type': 'BLOQUEO_SEGURIDAD_LOGIN',
        'detail':
            'Bloqueo temporal de 60s tras $nextAttempts intentos fallidos ($attemptedIdentifier).',
        'created_at': DateTime.now().toIso8601String(),
      });
      return const AuthResult(
        ok: false,
        message:
            'Demasiados intentos fallidos. Acceso bloqueado temporalmente por 60 segundos.',
        lockedRemainingSeconds: lockSeconds,
      );
    }

    await setSetting(_authFailedAttemptsKey, nextAttempts.toString());
    final remainingTries = 5 - nextAttempts;
    return AuthResult(
      ok: false,
      message:
          'Credenciales invalidas. Verifica tu correo y contrasena ($remainingTries intento(s) disponible(s)).',
    );
  }

  static String _normalizeLoginIdentifier(
    String raw, {
    UserRole? expectedRole,
  }) {
    return raw.trim().toLowerCase();
  }

  Future<UserAccount?> getRestoredSessionUser() async {
    final savedUsername = await getSetting(_activeSessionUserKey);
    if (savedUsername == null || savedUsername.trim().isEmpty) {
      return null;
    }
    final db = await database;
    final rows = await db.query(
      'app_users',
      where: 'LOWER(username) = ? AND is_active = 1',
      whereArgs: <Object?>[savedUsername.trim().toLowerCase()],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return UserAccount.fromMap(rows.first);
  }

  Future<String> getSessionToken() async {
    return (await getSetting(_activeSessionTokenKey) ?? '').trim();
  }

  Future<void> saveSessionToken(String token) async {
    await setSetting(_activeSessionTokenKey, token.trim());
  }

  Future<void> clearSessionUser() async {
    await setSetting(_activeSessionUserKey, '');
    await setSetting(_activeSessionRoleKey, '');
    await setSetting(_activeSessionTokenKey, '');
  }

  Future<List<UserAccount>> getAllUsers() async {
    final db = await database;
    final rows = await db.query(
      'app_users',
      orderBy: 'role ASC, username ASC',
    );
    return rows.map(UserAccount.fromMap).toList();
  }

  Future<UserAccount> createOrUpdateUser({
    required String username,
    required String displayName,
    required UserRole role,
    required String password,
    String schoolCode = defaultSchoolCode,
    String schoolName = defaultSchoolName,
    bool isActive = true,
  }) async {
    final cleanUsername = username.trim().toLowerCase();
    final cleanDisplay = displayName.trim();
    if (cleanUsername.isEmpty || cleanDisplay.isEmpty) {
      throw ArgumentError(
        'El correo y el nombre visible son obligatorios.',
      );
    }
    final passwordError = AuthSecurity.validatePasswordStrength(password);
    if (passwordError != null) {
      throw ArgumentError(passwordError);
    }

    final saltHex = AuthSecurity.generateSaltHex();
    final hashHex = AuthSecurity.hashPasswordPbkdf2(
      password: password.trim(),
      saltHex: saltHex,
    );
    final now = DateTime.now().toUtc();
    final nowIso = now.toIso8601String();

    final db = await database;
    return db.transaction<UserAccount>((Transaction txn) async {
      final existing = await txn.query(
        'app_users',
        where: 'LOWER(username) = ?',
        whereArgs: <Object?>[cleanUsername],
        limit: 1,
      );

      late final int userId;
      late final DateTime createdAt;

      if (existing.isEmpty) {
        createdAt = now;
        userId = await txn.insert('app_users', <String, Object?>{
          'username': cleanUsername,
          'display_name': cleanDisplay,
          'role': role.dbKey,
          'school_code': schoolCode,
          'school_name': schoolName,
          'password_salt': saltHex,
          'password_hash': hashHex,
          'is_active': isActive ? 1 : 0,
          'is_default_password': 0,
          'created_at': nowIso,
          'updated_at': nowIso,
        });
      } else {
        userId = existing.first['id'] as int;
        createdAt =
            DateTime.tryParse((existing.first['created_at'] as String?) ?? '') ??
                now;
        await txn.update(
          'app_users',
          <String, Object?>{
            'display_name': cleanDisplay,
            'role': role.dbKey,
            'school_code': schoolCode,
            'school_name': schoolName,
            'password_salt': saltHex,
            'password_hash': hashHex,
            'is_active': isActive ? 1 : 0,
            'is_default_password': 0,
            'updated_at': nowIso,
          },
          where: 'id = ?',
          whereArgs: <Object?>[userId],
        );
      }

      return UserAccount(
        id: userId,
        username: cleanUsername,
        displayName: cleanDisplay,
        role: role,
        schoolCode: schoolCode,
        schoolName: schoolName,
        isActive: isActive,
        isDefaultPassword: false,
        createdAt: createdAt,
        updatedAt: now,
      );
    });
  }

  Future<String?> changeUserPassword({
    required int userId,
    required String currentPassword,
    required String newPassword,
    bool skipCurrentVerification = false,
  }) async {
    final strengthError = AuthSecurity.validatePasswordStrength(newPassword);
    if (strengthError != null) {
      return strengthError;
    }

    final db = await database;
    final rows = await db.query(
      'app_users',
      where: 'id = ?',
      whereArgs: <Object?>[userId],
      limit: 1,
    );
    if (rows.isEmpty) {
      return 'No se encontro la cuenta de usuario.';
    }

    final row = rows.first;
    if (!skipCurrentVerification) {
      final saltHex = (row['password_salt'] as String?) ?? '';
      final expectedHashHex = (row['password_hash'] as String?) ?? '';
      final matchesCurrent = AuthSecurity.verifyPassword(
        password: currentPassword,
        saltHex: saltHex,
        expectedHashHex: expectedHashHex,
      );
      if (!matchesCurrent) {
        return 'La contrasena actual ingresada no es correcta.';
      }
    }

    final newSalt = AuthSecurity.generateSaltHex();
    final newHash = AuthSecurity.hashPasswordPbkdf2(
      password: newPassword.trim(),
      saltHex: newSalt,
    );
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final username = (row['username'] as String?) ?? 'ID $userId';

    await db.transaction<void>((Transaction txn) async {
      await txn.update(
        'app_users',
        <String, Object?>{
          'password_salt': newSalt,
          'password_hash': newHash,
          'is_default_password': 0,
          'updated_at': nowIso,
        },
        where: 'id = ?',
        whereArgs: <Object?>[userId],
      );
      await _logAuditTxn(
        txn,
        'CAMBIO_CONTRASENA',
        'Actualizacion de contrasena para $username.',
      );
    });

    return null;
  }

  Future<AppPreferences> getAppPreferences() async {
    final raw = await getSetting(_appPreferencesSettingKey);
    if (raw != null && raw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          final typedMap = <String, Object?>{};
          decoded.forEach((Object? key, Object? value) {
            if (key != null) {
              typedMap[key.toString()] = value;
            }
          });
          return AppPreferences.fromJson(typedMap);
        }
      } catch (_) {
        // Si el JSON guardado es invalido, se recupera desde valores base.
      }
    }

    return const AppPreferences();
  }

  Future<void> saveAppPreferences(AppPreferences prefs) async {
    await setSetting(_appPreferencesSettingKey, jsonEncode(prefs.toJson()));
    await setSetting('theme_mode', 'light');
  }

  Future<String?> getSetting(String key) async {
    final db = await database;
    final rows = await db.query(
      'app_settings',
      where: 'setting_key = ?',
      whereArgs: <Object?>[key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['setting_value'] as String?;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await database;
    await db.insert(
      'app_settings',
      <String, Object?>{
        'setting_key': key,
        'setting_value': value,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> _setSettingTxn(
    Transaction txn,
    String key,
    String value,
  ) async {
    await txn.insert(
      'app_settings',
      <String, Object?>{
        'setting_key': key,
        'setting_value': value,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<DateTime?> getLastSuccessfulSyncAt() async {
    final raw = await getSetting(_lastSyncAtSettingKey);
    if (raw == null || raw.trim().isEmpty) return null;
    return DateTime.tryParse(raw.trim());
  }

  Future<void> saveLastSuccessfulSyncAt(DateTime timestamp) async {
    await setSetting(
      _lastSyncAtSettingKey,
      timestamp.toUtc().toIso8601String(),
    );
  }

  Future<List<StudentCase>> getCases({
    String? schoolCode,
    String? guardianEmail,
    InclusionProfileType? profileFilter,
    CaseStatus? statusFilter,
    String searchQuery = '',
  }) async {
    final db = await database;
    final whereClauses = <String>[];
    final args = <Object?>[];

    final cleanSchool = (schoolCode ?? '').trim();
    if (cleanSchool.isNotEmpty) {
      whereClauses.add('c.school_code = ?');
      args.add(cleanSchool);
    }

    final cleanGuardian = (guardianEmail ?? '').trim().toLowerCase();
    if (cleanGuardian.isNotEmpty) {
      whereClauses.add('LOWER(c.guardian_email) = ?');
      args.add(cleanGuardian);
    }

    if (profileFilter != null) {
      whereClauses.add('c.profile_type = ?');
      args.add(profileFilter.dbKey);
    }
    if (statusFilter != null) {
      whereClauses.add('c.status = ?');
      args.add(statusFilter.dbKey);
    }
    final trimmedSearch = searchQuery.trim();
    if (trimmedSearch.isNotEmpty) {
      whereClauses.add(
        '(c.case_code LIKE ? OR c.student_initials LIKE ? OR c.grade_level LIKE ? OR c.school_name LIKE ?)',
      );
      final pattern = '%$trimmedSearch%';
      args.addAll(<Object?>[pattern, pattern, pattern, pattern]);
    }

    final whereSql =
        whereClauses.isEmpty ? '' : 'WHERE ${whereClauses.join(' AND ')}';

    final rows = await db.rawQuery('''
      SELECT
        c.*,
        COALESCE((
          SELECT SUM(CASE WHEN sp.is_completed = 1 THEN 1 ELSE 0 END)
          FROM case_step_progress sp WHERE sp.case_id = c.id
        ), 0) AS completed_steps_count,
        COALESCE((
          SELECT COUNT(sp.id)
          FROM case_step_progress sp WHERE sp.case_id = c.id
        ), 0) AS total_steps_count,
        COALESCE((
          SELECT COUNT(r.id)
          FROM guardian_reports r WHERE r.case_id = c.id
        ), 0) AS published_reports_count,
        (
          SELECT MAX(r.published_at)
          FROM guardian_reports r WHERE r.case_id = c.id
        ) AS latest_report_at
      FROM student_cases c
      $whereSql
      ORDER BY c.updated_at DESC
    ''', args);

    return rows.map((Map<String, Object?> r) {
      final totalSteps = (r['total_steps_count'] as int?) ?? 0;
      return StudentCase.fromMap(<String, Object?>{
        ...r,
        'total_steps_count': totalSteps > 0 ? totalSteps : 5,
      });
    }).toList();
  }

  Future<StudentCase?> getCaseById(int id) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT
        c.*,
        COALESCE((
          SELECT SUM(CASE WHEN sp.is_completed = 1 THEN 1 ELSE 0 END)
          FROM case_step_progress sp WHERE sp.case_id = c.id
        ), 0) AS completed_steps_count,
        COALESCE((
          SELECT COUNT(sp.id)
          FROM case_step_progress sp WHERE sp.case_id = c.id
        ), 0) AS total_steps_count,
        COALESCE((
          SELECT COUNT(r.id)
          FROM guardian_reports r WHERE r.case_id = c.id
        ), 0) AS published_reports_count,
        (
          SELECT MAX(r.published_at)
          FROM guardian_reports r WHERE r.case_id = c.id
        ) AS latest_report_at
      FROM student_cases c
      WHERE c.id = ?
      LIMIT 1
    ''', <Object?>[id]);

    if (rows.isEmpty) return null;
    final row = rows.first;
    final totalSteps = (row['total_steps_count'] as int?) ?? 0;
    return StudentCase.fromMap(<String, Object?>{
      ...row,
      'total_steps_count': totalSteps > 0 ? totalSteps : 5,
    });
  }

  Future<int> createCase(StudentCase studentCase) async {
    final db = await database;
    final protocol = LegalProtocolsCatalog.byType(studentCase.profileType);

    return db.transaction<int>((Transaction txn) async {
      final pendingCase = studentCase.copyWith(syncStatus: 'pending');
      final caseId = await txn.insert(
        'student_cases',
        pendingCase.toMap(),
        conflictAlgorithm: ConflictAlgorithm.abort,
      );

      for (final step in protocol.steps) {
        await txn.insert(
          'case_step_progress',
          <String, Object?>{
            'case_id': caseId,
            'step_number': step.stepNumber,
            'is_completed': 0,
            'notes': '',
            'completed_at': null,
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }

      final openingAction =
          'Apertura de caso bajo perfil ${protocol.shortLabel}. Ruta legal activada.';
      final followupRemoteId = _generateFollowupRemoteId(
        pendingCase.caseCode,
        pendingCase.createdAt,
      );
      final followupId = await txn.insert('case_followups', <String, Object?>{
        'case_id': caseId,
        'action_taken': openingAction,
        'responsible_author': pendingCase.teacherName,
        'resulting_status': pendingCase.status.dbKey,
        'logged_at': pendingCase.createdAt.toIso8601String(),
        'remote_id': followupRemoteId,
        'sync_status': 'pending',
      });

      final persistedCase = pendingCase.copyWith(id: caseId);
      await _enqueueOutboxTxn(
        txn,
        entityType: 'case',
        entityId: caseId,
        caseCode: persistedCase.caseCode,
        operation: 'upsert',
        payload: persistedCase.toCloudJson(),
      );

      final openingFollowup = CaseFollowup(
        id: followupId,
        caseId: caseId,
        caseCode: persistedCase.caseCode,
        actionTaken: openingAction,
        responsibleAuthor: persistedCase.teacherName,
        resultingStatus: persistedCase.status,
        loggedAt: persistedCase.createdAt,
        remoteId: followupRemoteId,
        syncStatus: 'pending',
      );
      await _enqueueOutboxTxn(
        txn,
        entityType: 'followup',
        entityId: followupId,
        caseCode: persistedCase.caseCode,
        operation: 'upsert',
        payload: openingFollowup.toCloudJson(),
      );

      await _logAuditTxn(
        txn,
        'CREACION_CASO',
        'Registro de caso ${pendingCase.caseCode} (${protocol.shortLabel}).',
      );

      if (!pendingCase.isDemoData && pendingCase.hasLinkedGuardian) {
        await _emitLocalGuardianNotificationTxn(
          txn,
          caseCode: pendingCase.caseCode,
          schoolCode: pendingCase.schoolCode,
          guardianEmail: pendingCase.guardianEmail,
          changeType: GuardianChangeType.actualizacionCaso,
          title: 'Nuevo seguimiento registrado (${pendingCase.studentInitials})',
          message:
              'El docente ${pendingCase.teacherName} registro el expediente ${pendingCase.caseCode} (${pendingCase.gradeLevel}).',
          teacherName: pendingCase.teacherName,
          referenceRemoteId: pendingCase.caseCode,
        );
      }

      return caseId;
    });
  }

  Future<void> updateCase(StudentCase studentCase) async {
    if (studentCase.id == null) return;
    final db = await database;
    await db.transaction<void>((Transaction txn) async {
      final updatedCase = studentCase.copyWith(
        updatedAt: DateTime.now(),
        syncStatus: 'pending',
      );
      await txn.update(
        'student_cases',
        updatedCase.toMap(),
        where: 'id = ?',
        whereArgs: <Object?>[studentCase.id],
      );
      await _enqueueOutboxTxn(
        txn,
        entityType: 'case',
        entityId: updatedCase.id,
        caseCode: updatedCase.caseCode,
        operation: 'upsert',
        payload: updatedCase.toCloudJson(),
      );
      await _logAuditTxn(
        txn,
        'ACTUALIZACION_CASO',
        'Actualizacion de datos en caso ${studentCase.caseCode}.',
      );
      if (updatedCase.hasLinkedGuardian) {
        await _emitLocalGuardianNotificationTxn(
          txn,
          caseCode: updatedCase.caseCode,
          schoolCode: updatedCase.schoolCode,
          guardianEmail: updatedCase.guardianEmail,
          changeType: GuardianChangeType.actualizacionCaso,
          title: 'Actualizacion en expediente de ${updatedCase.studentInitials}',
          message:
              'Profesor(a) ${updatedCase.teacherName} actualizo el caso ${updatedCase.caseCode} (Estado: ${updatedCase.status.label}).',
          teacherName: updatedCase.teacherName,
          referenceRemoteId: updatedCase.caseCode,
        );
      }
    });
  }

  Future<List<ActionStepProgress>> getStepsForCase(int caseId) async {
    final db = await database;
    final rows = await db.query(
      'case_step_progress',
      where: 'case_id = ?',
      whereArgs: <Object?>[caseId],
      orderBy: 'step_number ASC',
    );
    return rows.map(ActionStepProgress.fromMap).toList();
  }

  Future<void> toggleProtocolStep({
    required int caseId,
    required int stepNumber,
    required bool isCompleted,
    required String responsibleAuthor,
    String stepTitle = '',
  }) async {
    final db = await database;
    final now = DateTime.now();
    final nowIso = now.toIso8601String();

    await db.transaction<void>((Transaction txn) async {
      await txn.update(
        'case_step_progress',
        <String, Object?>{
          'is_completed': isCompleted ? 1 : 0,
          'completed_at': isCompleted ? nowIso : null,
        },
        where: 'case_id = ? AND step_number = ?',
        whereArgs: <Object?>[caseId, stepNumber],
      );

      final countRows = await txn.rawQuery('''
        SELECT
          SUM(CASE WHEN is_completed = 1 THEN 1 ELSE 0 END) AS done_count,
          COUNT(*) AS total_count
        FROM case_step_progress
        WHERE case_id = ?
      ''', <Object?>[caseId]);

      final doneCount = (countRows.first['done_count'] as int?) ?? 0;
      final totalCount = (countRows.first['total_count'] as int?) ?? 5;

      final CaseStatus newStatus;
      if (doneCount >= totalCount && totalCount > 0) {
        newStatus = CaseStatus.resuelto;
      } else if (doneCount > 0) {
        newStatus = CaseStatus.enSeguimiento;
      } else {
        newStatus = CaseStatus.abierto;
      }

      await txn.update(
        'student_cases',
        <String, Object?>{
          'status': newStatus.dbKey,
          'updated_at': nowIso,
          'sync_status': 'pending',
        },
        where: 'id = ?',
        whereArgs: <Object?>[caseId],
      );

      final actionLabel = isCompleted
          ? 'Paso $stepNumber completado${stepTitle.isNotEmpty ? ": $stepTitle" : ""}.'
          : 'Paso $stepNumber reabierto para revision.';

      final caseRows = await txn.query(
        'student_cases',
        where: 'id = ?',
        whereArgs: <Object?>[caseId],
        limit: 1,
      );
      final String caseCode = caseRows.isNotEmpty
          ? (caseRows.first['case_code'] as String?) ?? ''
          : '';
      final followupRemoteId = _generateFollowupRemoteId(
        caseCode.isNotEmpty ? caseCode : 'CASE-$caseId',
        now,
      );

      final followupId = await txn.insert('case_followups', <String, Object?>{
        'case_id': caseId,
        'action_taken': actionLabel,
        'responsible_author': responsibleAuthor,
        'resulting_status': newStatus.dbKey,
        'logged_at': nowIso,
        'remote_id': followupRemoteId,
        'sync_status': 'pending',
      });

      if (caseRows.isNotEmpty) {
        final updatedCase = StudentCase.fromMap(<String, Object?>{
          ...caseRows.first,
          'completed_steps_count': doneCount,
          'total_steps_count': totalCount,
        });
        await _enqueueOutboxTxn(
          txn,
          entityType: 'case',
          entityId: caseId,
          caseCode: caseCode,
          operation: 'upsert',
          payload: updatedCase.toCloudJson(),
        );

        final followup = CaseFollowup(
          id: followupId,
          caseId: caseId,
          caseCode: caseCode,
          actionTaken: actionLabel,
          responsibleAuthor: responsibleAuthor,
          resultingStatus: newStatus,
          loggedAt: now,
          remoteId: followupRemoteId,
          syncStatus: 'pending',
        );
        await _enqueueOutboxTxn(
          txn,
          entityType: 'followup',
          entityId: followupId,
          caseCode: caseCode,
          operation: 'upsert',
          payload: followup.toCloudJson(),
        );

        final isDemo = ((caseRows.first['is_demo_data'] as int?) ?? 0) != 0;
        final gEmail = (caseRows.first['guardian_email'] as String?) ?? '';
        final initials = (caseRows.first['student_initials'] as String?) ?? '';
        final sCode =
            (caseRows.first['school_code'] as String?) ?? defaultSchoolCode;
        if (!isDemo && gEmail.trim().isNotEmpty) {
          await _emitLocalGuardianNotificationTxn(
            txn,
            caseCode: caseCode,
            schoolCode: sCode,
            guardianEmail: gEmail,
            changeType: GuardianChangeType.avanceProtocolo,
            title: isCompleted
                ? 'Etapa $stepNumber completada ($initials)'
                : 'Etapa $stepNumber en revision ($initials)',
            message:
                'Profesor(a) $responsibleAuthor actualizo la etapa $stepNumber del protocolo de apoyo.',
            teacherName: responsibleAuthor,
            referenceRemoteId: 'step-$caseCode-$stepNumber',
          );
        }
      }
    });
  }

  Future<List<CaseFollowup>> getFollowupsForCase(int caseId) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT f.*, c.case_code
      FROM case_followups f
      INNER JOIN student_cases c ON c.id = f.case_id
      WHERE f.case_id = ?
      ORDER BY f.logged_at DESC, f.id DESC
    ''', <Object?>[caseId]);
    return rows.map(CaseFollowup.fromMap).toList();
  }

  Future<void> addFollowupEntry({
    required int caseId,
    required String actionTaken,
    required String responsibleAuthor,
    required CaseStatus newStatus,
  }) async {
    final db = await database;
    final now = DateTime.now();
    final nowIso = now.toIso8601String();
    final cleanedAction = actionTaken.trim();
    final cleanedAuthor = responsibleAuthor.trim();

    await db.transaction<void>((Transaction txn) async {
      final caseRows = await txn.query(
        'student_cases',
        where: 'id = ?',
        whereArgs: <Object?>[caseId],
        limit: 1,
      );
      final String caseCode = caseRows.isNotEmpty
          ? (caseRows.first['case_code'] as String?) ?? ''
          : '';
      final followupRemoteId = _generateFollowupRemoteId(
        caseCode.isNotEmpty ? caseCode : 'CASE-$caseId',
        now,
      );

      final followupId = await txn.insert('case_followups', <String, Object?>{
        'case_id': caseId,
        'action_taken': cleanedAction,
        'responsible_author': cleanedAuthor,
        'resulting_status': newStatus.dbKey,
        'logged_at': nowIso,
        'remote_id': followupRemoteId,
        'sync_status': 'pending',
      });

      await txn.update(
        'student_cases',
        <String, Object?>{
          'status': newStatus.dbKey,
          'updated_at': nowIso,
          'sync_status': 'pending',
        },
        where: 'id = ?',
        whereArgs: <Object?>[caseId],
      );

      if (caseRows.isNotEmpty) {
        final updatedCase = StudentCase.fromMap(<String, Object?>{
          ...caseRows.first,
          'status': newStatus.dbKey,
          'updated_at': nowIso,
          'sync_status': 'pending',
        });
        await _enqueueOutboxTxn(
          txn,
          entityType: 'case',
          entityId: caseId,
          caseCode: caseCode,
          operation: 'upsert',
          payload: updatedCase.toCloudJson(),
        );

        final followup = CaseFollowup(
          id: followupId,
          caseId: caseId,
          caseCode: caseCode,
          actionTaken: cleanedAction,
          responsibleAuthor: cleanedAuthor,
          resultingStatus: newStatus,
          loggedAt: now,
          remoteId: followupRemoteId,
          syncStatus: 'pending',
        );
        await _enqueueOutboxTxn(
          txn,
          entityType: 'followup',
          entityId: followupId,
          caseCode: caseCode,
          operation: 'upsert',
          payload: followup.toCloudJson(),
        );
      }

      await _logAuditTxn(
        txn,
        'REGISTRO_BITACORA',
        'Seguimiento agregado al caso ID $caseId con estado ${newStatus.label}.',
      );
    });
  }

  Future<List<GuardianReport>> getReportsForCase(int caseId) async {
    final db = await database;
    final rows = await db.query(
      'guardian_reports',
      where: 'case_id = ?',
      whereArgs: <Object?>[caseId],
      orderBy: 'published_at DESC, id DESC',
    );
    return rows.map(GuardianReport.fromMap).toList();
  }

  Future<List<GuardianReport>> getReportsForGuardian({
    required String schoolCode,
    required String guardianEmail,
  }) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT r.*
      FROM guardian_reports r
      INNER JOIN student_cases c ON c.id = r.case_id
      WHERE c.school_code = ?
        AND LOWER(c.guardian_email) = LOWER(?)
      ORDER BY r.published_at DESC, r.id DESC
    ''', <Object?>[schoolCode.trim(), guardianEmail.trim()]);
    return rows.map(GuardianReport.fromMap).toList();
  }

  Future<List<GuardianReport>> getReportsForSchool(String schoolCode) async {
    final db = await database;
    final rows = await db.query(
      'guardian_reports',
      where: 'school_code = ?',
      whereArgs: <Object?>[schoolCode.trim()],
      orderBy: 'published_at DESC, id DESC',
    );
    return rows.map(GuardianReport.fromMap).toList();
  }

  Future<GuardianReport> publishGuardianReport({
    required int caseId,
    required String title,
    required String summary,
    String homeRecommendations = '',
    required String teacherName,
    required CaseStatus caseStatus,
  }) async {
    final db = await database;
    final now = DateTime.now().toUtc();
    final nowIso = now.toIso8601String();

    return db.transaction<GuardianReport>((Transaction txn) async {
      final caseRows = await txn.query(
        'student_cases',
        where: 'id = ?',
        whereArgs: <Object?>[caseId],
        limit: 1,
      );
      if (caseRows.isEmpty) {
        throw StateError('No se encontro el expediente para publicar el informe.');
      }
      final caseRow = caseRows.first;
      final caseCode = (caseRow['case_code'] as String?) ?? '';
      final schoolCode = (caseRow['school_code'] as String?) ?? defaultSchoolCode;

      _outboxSeq++;
      final remoteId =
          'rep-$caseCode-${now.microsecondsSinceEpoch}-$_outboxSeq';

      final report = GuardianReport(
        remoteId: remoteId,
        caseId: caseId,
        caseCode: caseCode,
        schoolCode: schoolCode,
        title: title.trim(),
        summary: summary.trim(),
        homeRecommendations: homeRecommendations.trim(),
        teacherName: teacherName.trim(),
        caseStatus: caseStatus,
        publishedAt: now,
        syncStatus: 'pending',
      );

      final reportId = await txn.insert('guardian_reports', report.toMap());
      await txn.update(
        'student_cases',
        <String, Object?>{
          'status': caseStatus.dbKey,
          'updated_at': nowIso,
          'sync_status': 'pending',
        },
        where: 'id = ?',
        whereArgs: <Object?>[caseId],
      );

      final updatedCase = StudentCase.fromMap(<String, Object?>{
        ...caseRow,
        'status': caseStatus.dbKey,
        'updated_at': nowIso,
        'sync_status': 'pending',
      });

      await _enqueueOutboxTxn(
        txn,
        entityType: 'case',
        entityId: caseId,
        caseCode: caseCode,
        operation: 'upsert',
        payload: updatedCase.toCloudJson(),
      );
      await _enqueueOutboxTxn(
        txn,
        entityType: 'report',
        entityId: reportId,
        caseCode: caseCode,
        operation: 'upsert',
        payload: report.toCloudJson(),
      );
      await _logAuditTxn(
        txn,
        'INFORME_APODERADO',
        'Informe "${report.title}" publicado para caso $caseCode.',
      );

      final gEmail = (caseRow['guardian_email'] as String?) ?? '';
      final initials = (caseRow['student_initials'] as String?) ?? '';
      if (gEmail.trim().isNotEmpty) {
        await _emitLocalGuardianNotificationTxn(
          txn,
          caseCode: caseCode,
          schoolCode: schoolCode,
          guardianEmail: gEmail,
          changeType: GuardianChangeType.nuevoInforme,
          title: 'Nuevo informe subido: ${report.title}',
          message:
              'Profesor(a) ${report.teacherName} ($initials): ${report.summary}',
          teacherName: report.teacherName,
          referenceRemoteId: remoteId,
        );
      }

      return report.copyWith(id: reportId);
    });
  }

  Future<List<GuardianAppointment>> getAppointmentsForCase(int caseId) async {
    final db = await database;
    final rows = await db.query(
      'guardian_appointments',
      where: 'case_id = ?',
      whereArgs: <Object?>[caseId],
      orderBy: 'scheduled_at ASC, id ASC',
    );
    return rows.map(GuardianAppointment.fromMap).toList();
  }

  Future<List<GuardianAppointment>> getAppointmentsForGuardian({
    required String schoolCode,
    required String guardianEmail,
  }) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT a.*
      FROM guardian_appointments a
      INNER JOIN student_cases c ON c.id = a.case_id
      WHERE c.school_code = ?
        AND LOWER(c.guardian_email) = LOWER(?)
      ORDER BY a.scheduled_at ASC, a.id ASC
    ''', <Object?>[schoolCode.trim(), guardianEmail.trim()]);
    return rows.map(GuardianAppointment.fromMap).toList();
  }

  Future<List<GuardianAppointment>> getAppointmentsForSchool(
    String schoolCode,
  ) async {
    final db = await database;
    final rows = await db.query(
      'guardian_appointments',
      where: 'school_code = ?',
      whereArgs: <Object?>[schoolCode.trim()],
      orderBy: 'scheduled_at ASC, id ASC',
    );
    return rows.map(GuardianAppointment.fromMap).toList();
  }

  Future<GuardianAppointment> scheduleGuardianAppointment({
    required int caseId,
    required DateTime scheduledAt,
    required String teacherName,
    required String sessionSummary,
    String relevantInfo = '',
  }) async {
    final db = await database;
    final now = DateTime.now().toUtc();

    return db.transaction<GuardianAppointment>((Transaction txn) async {
      final caseRows = await txn.query(
        'student_cases',
        where: 'id = ?',
        whereArgs: <Object?>[caseId],
        limit: 1,
      );
      if (caseRows.isEmpty) {
        throw StateError('No se encontro el expediente para agendar la cita.');
      }
      final caseRow = caseRows.first;
      final caseCode = (caseRow['case_code'] as String?) ?? '';
      final schoolCode =
          (caseRow['school_code'] as String?) ?? defaultSchoolCode;
      final gEmail = (caseRow['guardian_email'] as String?) ?? '';
      final initials = (caseRow['student_initials'] as String?) ?? '';

      _outboxSeq++;
      final remoteId =
          'cita-$caseCode-${now.microsecondsSinceEpoch}-$_outboxSeq';

      final appointment = GuardianAppointment(
        remoteId: remoteId,
        caseId: caseId,
        caseCode: caseCode,
        schoolCode: schoolCode,
        scheduledAt: scheduledAt.toUtc(),
        teacherName: teacherName.trim(),
        sessionSummary: sessionSummary.trim(),
        relevantInfo: relevantInfo.trim(),
        status: AppointmentStatus.programada,
        createdAt: now,
        syncStatus: 'pending',
      );

      final apptId =
          await txn.insert('guardian_appointments', appointment.toMap());
      await _enqueueOutboxTxn(
        txn,
        entityType: 'appointment',
        entityId: apptId,
        caseCode: caseCode,
        operation: 'upsert',
        payload: appointment.toCloudJson(),
      );
      await _logAuditTxn(
        txn,
        'CITA_AGENDADA',
        'Cita agendada para caso $caseCode con ${appointment.teacherName}.',
      );

      if (gEmail.trim().isNotEmpty) {
        final localDt = scheduledAt.toLocal();
        final dateTxt =
            '${localDt.day.toString().padLeft(2, '0')}/${localDt.month.toString().padLeft(2, '0')}/${localDt.year} '
            '${localDt.hour.toString().padLeft(2, '0')}:${localDt.minute.toString().padLeft(2, '0')}';
        final extra = appointment.relevantInfo.isNotEmpty
            ? ' · Info: ${appointment.relevantInfo}'
            : '';
        await _emitLocalGuardianNotificationTxn(
          txn,
          caseCode: caseCode,
          schoolCode: schoolCode,
          guardianEmail: gEmail,
          changeType: GuardianChangeType.nuevaCita,
          title: 'Nueva cita agendada ($dateTxt)',
          message:
              'Profesor(a) ${appointment.teacherName} ($initials): ${appointment.sessionSummary}$extra',
          teacherName: appointment.teacherName,
          referenceRemoteId: remoteId,
        );
      }

      return appointment.copyWith(id: apptId);
    });
  }

  Future<void> updateGuardianAppointmentStatus({
    required String remoteId,
    required AppointmentStatus status,
  }) async {
    final cleanId = remoteId.trim();
    if (cleanId.isEmpty) return;
    final db = await database;

    await db.transaction<void>((Transaction txn) async {
      final rows = await txn.query(
        'guardian_appointments',
        where: 'remote_id = ?',
        whereArgs: <Object?>[cleanId],
        limit: 1,
      );
      if (rows.isEmpty) return;
      final existing = GuardianAppointment.fromMap(rows.first);
      final updated = existing.copyWith(status: status, syncStatus: 'pending');

      await txn.update(
        'guardian_appointments',
        <String, Object?>{
          'status': status.dbKey,
          'sync_status': 'pending',
        },
        where: 'remote_id = ?',
        whereArgs: <Object?>[cleanId],
      );

      await _enqueueOutboxTxn(
        txn,
        entityType: 'appointment',
        entityId: existing.id,
        caseCode: existing.caseCode,
        operation: 'upsert',
        payload: updated.toCloudJson(),
      );

      final caseRows = await txn.query(
        'student_cases',
        where: 'id = ?',
        whereArgs: <Object?>[existing.caseId],
        limit: 1,
      );
      if (caseRows.isNotEmpty) {
        final gEmail = (caseRows.first['guardian_email'] as String?) ?? '';
        final initials = (caseRows.first['student_initials'] as String?) ?? '';
        if (gEmail.trim().isNotEmpty) {
          await _emitLocalGuardianNotificationTxn(
            txn,
            caseCode: existing.caseCode,
            schoolCode: existing.schoolCode,
            guardianEmail: gEmail,
            changeType: GuardianChangeType.actualizacionCita,
            title: 'Estado de cita: ${status.label} ($initials)',
            message:
                'Profesor(a) ${existing.teacherName} actualizo la cita: ${existing.sessionSummary}.',
            teacherName: existing.teacherName,
            referenceRemoteId: cleanId,
          );
        }
      }
    });
  }

  Future<void> deleteGuardianAppointment({
    required String remoteId,
    required String caseCode,
  }) async {
    final cleanId = remoteId.trim();
    if (cleanId.isEmpty) return;
    final db = await database;

    await db.transaction<void>((Transaction txn) async {
      await txn.delete(
        'guardian_appointments',
        where: 'remote_id = ?',
        whereArgs: <Object?>[cleanId],
      );
      await _enqueueOutboxTxn(
        txn,
        entityType: 'delete_appointment',
        caseCode: caseCode,
        operation: 'delete_appointment',
        payload: <String, Object?>{'remote_id': cleanId},
      );
    });
  }

  Future<void> confirmGuardianAppointment(String remoteId) async {
    final cleanId = remoteId.trim();
    if (cleanId.isEmpty) return;
    final db = await database;
    final nowIso = DateTime.now().toUtc().toIso8601String();

    await db.transaction<void>((Transaction txn) async {
      final rows = await txn.query(
        'guardian_appointments',
        where: 'remote_id = ?',
        whereArgs: <Object?>[cleanId],
        limit: 1,
      );
      if (rows.isEmpty) return;
      final existingConf = rows.first['guardian_confirmed_at'] as String?;
      final caseCode = (rows.first['case_code'] as String?) ?? cleanId;
      final apptId = rows.first['id'] as int?;

      await txn.update(
        'guardian_appointments',
        <String, Object?>{
          'guardian_confirmed_at':
              existingConf != null && existingConf.isNotEmpty
                  ? existingConf
                  : nowIso,
          'confirm_pending': 1,
        },
        where: 'remote_id = ?',
        whereArgs: <Object?>[cleanId],
      );

      await _enqueueOutboxTxn(
        txn,
        entityType: 'confirm_appointment',
        entityId: apptId,
        caseCode: caseCode,
        operation: 'confirm_appointment',
        payload: <String, Object?>{'remote_id': cleanId},
      );
    });
  }

  Future<List<GuardianNotification>> getNotificationsForGuardian({
    required String schoolCode,
    required String guardianEmail,
  }) async {
    final db = await database;
    final rows = await db.query(
      'guardian_notifications',
      where: 'school_code = ? AND LOWER(guardian_email) = LOWER(?)',
      whereArgs: <Object?>[schoolCode.trim(), guardianEmail.trim()],
      orderBy: 'created_at DESC, id DESC',
      limit: 100,
    );
    return rows.map(GuardianNotification.fromMap).toList();
  }

  Future<List<GuardianNotification>> getUnalertedNotificationsForGuardian({
    required String schoolCode,
    required String guardianEmail,
  }) async {
    final db = await database;
    final rows = await db.query(
      'guardian_notifications',
      where:
          'school_code = ? AND LOWER(guardian_email) = LOWER(?) AND notified_locally = 0 AND read_at IS NULL',
      whereArgs: <Object?>[schoolCode.trim(), guardianEmail.trim()],
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(GuardianNotification.fromMap).toList();
  }

  Future<void> markNotificationsAlertedLocally(List<String> remoteIds) async {
    if (remoteIds.isEmpty) return;
    final db = await database;
    final placeholders = List<String>.filled(remoteIds.length, '?').join(', ');
    await db.rawUpdate(
      'UPDATE guardian_notifications SET notified_locally = 1 WHERE remote_id IN ($placeholders)',
      remoteIds,
    );
  }

  Future<void> markNotificationRead(String remoteId) async {
    final cleanId = remoteId.trim();
    if (cleanId.isEmpty) return;
    final db = await database;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    await db.rawUpdate(
      'UPDATE guardian_notifications '
      'SET read_at = COALESCE(read_at, ?), notified_locally = 1, '
      "read_pending = CASE WHEN remote_id LIKE 'local-notif-%' THEN 0 ELSE 1 END "
      'WHERE remote_id = ?',
      <Object?>[nowIso, cleanId],
    );
  }

  Future<void> markAllNotificationsRead({
    required String schoolCode,
    required String guardianEmail,
  }) async {
    final db = await database;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    await db.rawUpdate(
      'UPDATE guardian_notifications '
      'SET read_at = COALESCE(read_at, ?), notified_locally = 1, '
      "read_pending = CASE WHEN remote_id LIKE 'local-notif-%' THEN 0 ELSE 1 END "
      'WHERE school_code = ? AND LOWER(guardian_email) = LOWER(?) AND read_at IS NULL',
      <Object?>[nowIso, schoolCode.trim(), guardianEmail.trim()],
    );
  }

  Future<void> _emitLocalGuardianNotificationTxn(
    Transaction txn, {
    required String caseCode,
    required String schoolCode,
    required String guardianEmail,
    required GuardianChangeType changeType,
    required String title,
    required String message,
    required String teacherName,
    String referenceRemoteId = '',
  }) async {
    final cleanEmail = guardianEmail.trim().toLowerCase();
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) return;

    _outboxSeq++;
    final now = DateTime.now().toUtc();
    final notif = GuardianNotification(
      remoteId: 'local-notif-${now.microsecondsSinceEpoch}-$_outboxSeq',
      caseCode: caseCode,
      schoolCode: schoolCode.trim().isEmpty ? defaultSchoolCode : schoolCode.trim(),
      guardianEmail: cleanEmail,
      changeType: changeType,
      title: title,
      message: message,
      teacherName: teacherName,
      referenceRemoteId: referenceRemoteId,
      createdAt: now,
    );
    await txn.insert('guardian_notifications', notif.toMap());
  }

  Future<void> acknowledgeGuardianReport(String remoteId) async {
    final cleanId = remoteId.trim();
    if (cleanId.isEmpty) return;

    final db = await database;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    await db.transaction<void>((Transaction txn) async {
      final rows = await txn.query(
        'guardian_reports',
        where: 'remote_id = ?',
        whereArgs: <Object?>[cleanId],
        limit: 1,
      );
      if (rows.isEmpty) return;
      final existingRead = rows.first['guardian_read_at'] as String?;
      final caseCode = (rows.first['case_code'] as String?) ?? cleanId;
      final reportId = rows.first['id'] as int?;

      await txn.update(
        'guardian_reports',
        <String, Object?>{
          'guardian_read_at':
              existingRead != null && existingRead.isNotEmpty ? existingRead : nowIso,
          'ack_pending': 1,
        },
        where: 'remote_id = ?',
        whereArgs: <Object?>[cleanId],
      );

      await _enqueueOutboxTxn(
        txn,
        entityType: 'ack_report',
        entityId: reportId,
        caseCode: caseCode,
        operation: 'ack',
        payload: <String, Object?>{'remote_id': cleanId},
      );
    });
  }

  Future<void> deleteCase(int caseId, String caseCode) async {
    final db = await database;
    await db.transaction<void>((Transaction txn) async {
      await txn.delete(
        'student_cases',
        where: 'id = ?',
        whereArgs: <Object?>[caseId],
      );
      await _enqueueOutboxTxn(
        txn,
        entityType: 'case',
        entityId: caseId,
        caseCode: caseCode,
        operation: 'delete',
        payload: <String, Object?>{'case_code': caseCode},
      );
      await _logAuditTxn(
        txn,
        'ELIMINACION_LEY_19628',
        'Supresion definitiva del caso $caseCode conforme a Ley 19.628.',
      );
    });
  }

  Future<int> getPendingSyncCount({String? schoolCode}) async {
    final db = await database;
    final cleanSchool = (schoolCode ?? '').trim();
    if (cleanSchool.isEmpty) {
      final rows = await db.rawQuery('''
        SELECT COUNT(*) AS cnt FROM (
          SELECT case_code FROM student_cases WHERE sync_status != 'synced'
          UNION
          SELECT c.case_code FROM case_followups f
            INNER JOIN student_cases c ON c.id = f.case_id
            WHERE f.sync_status != 'synced'
          UNION
          SELECT case_code FROM guardian_reports
            WHERE sync_status != 'synced' OR ack_pending = 1
          UNION
          SELECT case_code FROM guardian_appointments
            WHERE sync_status != 'synced' OR confirm_pending = 1
          UNION
          SELECT case_code FROM sync_outbox
        )
      ''');
      return (rows.first['cnt'] as int?) ?? 0;
    }

    final rows = await db.rawQuery('''
      SELECT COUNT(*) AS cnt FROM (
        SELECT case_code FROM student_cases
          WHERE school_code = ? AND sync_status != 'synced'
        UNION
        SELECT c.case_code FROM case_followups f
          INNER JOIN student_cases c ON c.id = f.case_id
          WHERE c.school_code = ? AND f.sync_status != 'synced'
        UNION
        SELECT case_code FROM guardian_reports
          WHERE school_code = ? AND (sync_status != 'synced' OR ack_pending = 1)
        UNION
        SELECT case_code FROM guardian_appointments
          WHERE school_code = ? AND (sync_status != 'synced' OR confirm_pending = 1)
        UNION
        SELECT case_code FROM sync_outbox WHERE operation IN ('delete', 'delete_appointment')
      )
    ''', <Object?>[cleanSchool, cleanSchool, cleanSchool, cleanSchool]);
    return (rows.first['cnt'] as int?) ?? 0;
  }

  Future<List<StudentCase>> getPendingCasesForSync({String? schoolCode}) async {
    final db = await database;
    final cleanSchool = (schoolCode ?? '').trim();
    final schoolFilter =
        cleanSchool.isEmpty ? '' : 'AND c.school_code = ?';
    final args = cleanSchool.isEmpty ? const <Object?>[] : <Object?>[cleanSchool];

    final rows = await db.rawQuery('''
      SELECT
        c.*,
        COALESCE(SUM(CASE WHEN sp.is_completed = 1 THEN 1 ELSE 0 END), 0) AS completed_steps_count,
        COUNT(sp.id) AS total_steps_count
      FROM student_cases c
      LEFT JOIN case_step_progress sp ON sp.case_id = c.id
      WHERE c.sync_status != 'synced' $schoolFilter
      GROUP BY c.id
      ORDER BY c.updated_at ASC, c.id ASC
    ''', args);

    return rows.map((Map<String, Object?> r) {
      final totalSteps = (r['total_steps_count'] as int?) ?? 0;
      return StudentCase.fromMap(<String, Object?>{
        ...r,
        'total_steps_count': totalSteps > 0 ? totalSteps : 5,
      });
    }).toList();
  }

  Future<List<CloudStepPayload>> getPendingStepsForSync({
    String? schoolCode,
  }) async {
    final db = await database;
    final cleanSchool = (schoolCode ?? '').trim();
    final schoolFilter =
        cleanSchool.isEmpty ? '' : 'AND c.school_code = ?';
    final args = cleanSchool.isEmpty ? const <Object?>[] : <Object?>[cleanSchool];

    final rows = await db.rawQuery('''
      SELECT sp.*, c.case_code
      FROM case_step_progress sp
      INNER JOIN student_cases c ON c.id = sp.case_id
      WHERE c.sync_status != 'synced' $schoolFilter
      ORDER BY c.id ASC, sp.step_number ASC
    ''', args);

    return rows.map((Map<String, Object?> r) {
      final compRaw = r['completed_at'] as String?;
      return CloudStepPayload(
        caseCode: (r['case_code'] as String?) ?? '',
        stepNumber: (r['step_number'] as int?) ?? 1,
        isCompleted: ((r['is_completed'] as int?) ?? 0) != 0,
        notes: (r['notes'] as String?) ?? '',
        completedAt: compRaw != null && compRaw.isNotEmpty
            ? DateTime.tryParse(compRaw)
            : null,
      );
    }).toList();
  }

  Future<List<CaseFollowup>> getPendingFollowupsForSync({
    String? schoolCode,
  }) async {
    final db = await database;
    final cleanSchool = (schoolCode ?? '').trim();
    final schoolFilter =
        cleanSchool.isEmpty ? '' : 'AND c.school_code = ?';
    final args = cleanSchool.isEmpty ? const <Object?>[] : <Object?>[cleanSchool];

    final rows = await db.rawQuery('''
      SELECT f.*, c.case_code
      FROM case_followups f
      INNER JOIN student_cases c ON c.id = f.case_id
      WHERE f.sync_status != 'synced' $schoolFilter
      ORDER BY f.logged_at ASC, f.id ASC
    ''', args);
    return rows.map(CaseFollowup.fromMap).toList();
  }

  Future<List<GuardianReport>> getPendingReportsForSync({
    String? schoolCode,
  }) async {
    final db = await database;
    final cleanSchool = (schoolCode ?? '').trim();
    final where = cleanSchool.isEmpty
        ? "sync_status != 'synced'"
        : "sync_status != 'synced' AND school_code = ?";
    final args = cleanSchool.isEmpty ? const <Object?>[] : <Object?>[cleanSchool];

    final rows = await db.query(
      'guardian_reports',
      where: where,
      whereArgs: args,
      orderBy: 'published_at ASC, id ASC',
    );
    return rows.map(GuardianReport.fromMap).toList();
  }

  Future<List<String>> getPendingAcknowledgedReportIds() async {
    final db = await database;
    final rows = await db.query(
      'guardian_reports',
      columns: <String>['remote_id'],
      where: 'ack_pending = 1',
    );
    return rows
        .map((Map<String, Object?> r) => (r['remote_id'] as String?) ?? '')
        .where((String id) => id.trim().isNotEmpty)
        .toList();
  }

  Future<List<GuardianAppointment>> getPendingAppointmentsForSync({
    String? schoolCode,
  }) async {
    final db = await database;
    final cleanSchool = (schoolCode ?? '').trim();
    final where = cleanSchool.isEmpty
        ? "sync_status != 'synced'"
        : "sync_status != 'synced' AND school_code = ?";
    final args =
        cleanSchool.isEmpty ? const <Object?>[] : <Object?>[cleanSchool];

    final rows = await db.query(
      'guardian_appointments',
      where: where,
      whereArgs: args,
      orderBy: 'scheduled_at ASC, id ASC',
    );
    return rows.map(GuardianAppointment.fromMap).toList();
  }

  Future<List<String>> getPendingDeletedAppointmentIds() async {
    final db = await database;
    final rows = await db.query(
      'sync_outbox',
      columns: <String>['payload_json'],
      where: "operation = 'delete_appointment'",
      orderBy: 'id ASC',
    );
    final ids = <String>[];
    for (final r in rows) {
      final raw = (r['payload_json'] as String?) ?? '';
      if (raw.isEmpty) continue;
      try {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        final id = (map['remote_id'] ?? '').toString().trim();
        if (id.isNotEmpty) ids.add(id);
      } catch (_) {}
    }
    return ids;
  }

  Future<List<String>> getPendingConfirmedAppointmentIds() async {
    final db = await database;
    final rows = await db.query(
      'guardian_appointments',
      columns: <String>['remote_id'],
      where: 'confirm_pending = 1',
    );
    return rows
        .map((Map<String, Object?> r) => (r['remote_id'] as String?) ?? '')
        .where((String id) => id.trim().isNotEmpty)
        .toList();
  }

  Future<List<String>> getPendingReadNotificationIds() async {
    final db = await database;
    final rows = await db.query(
      'guardian_notifications',
      columns: <String>['remote_id'],
      where: "read_pending = 1 AND remote_id NOT LIKE 'local-notif-%'",
    );
    return rows
        .map((Map<String, Object?> r) => (r['remote_id'] as String?) ?? '')
        .where((String id) => id.trim().isNotEmpty)
        .toList();
  }

  Future<List<String>> getPendingDeletedCaseCodes() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT DISTINCT case_code
      FROM sync_outbox
      WHERE operation = 'delete'
      ORDER BY id ASC
    ''');
    return rows
        .map((Map<String, Object?> r) => (r['case_code'] as String?) ?? '')
        .where((String code) => code.isNotEmpty)
        .toList();
  }

  Future<int> getMaxSyncOutboxId() async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT COALESCE(MAX(id), 0) AS max_id FROM sync_outbox',
    );
    return (rows.first['max_id'] as int?) ?? 0;
  }

  Future<void> markSyncCompleted(
    List<String> syncedCaseCodes,
    DateTime syncedAt, {
    int? maxOutboxId,
    List<String> syncedReportIds = const <String>[],
    List<String> syncedAppointmentIds = const <String>[],
    List<String> deletedAppointmentIds = const <String>[],
    List<String> acknowledgedReportIds = const <String>[],
    List<String> confirmedAppointmentIds = const <String>[],
    List<String> readNotificationIds = const <String>[],
  }) async {
    final db = await database;
    final syncIso = syncedAt.toUtc().toIso8601String();
    final uniqueCodes = syncedCaseCodes
        .map((String code) => code.trim())
        .where((String code) => code.isNotEmpty)
        .toSet()
        .toList();

    await db.transaction<void>((Transaction txn) async {
      const int chunkSize = 200;
      for (int start = 0; start < uniqueCodes.length; start += chunkSize) {
        final end = (start + chunkSize) > uniqueCodes.length
            ? uniqueCodes.length
            : start + chunkSize;
        final chunk = uniqueCodes.sublist(start, end);
        final placeholders = List<String>.filled(chunk.length, '?').join(', ');

        if (maxOutboxId != null) {
          await txn.rawDelete(
            'DELETE FROM sync_outbox WHERE case_code IN ($placeholders) AND id <= ?',
            <Object?>[...chunk, maxOutboxId],
          );

          await txn.rawUpdate(
            "UPDATE student_cases SET sync_status = 'synced', last_synced_at = ? "
            'WHERE case_code IN ($placeholders) '
            'AND case_code NOT IN (SELECT DISTINCT case_code FROM sync_outbox)',
            <Object?>[syncIso, ...chunk],
          );

          await txn.rawUpdate(
            "UPDATE case_followups SET sync_status = 'synced', last_synced_at = ? "
            'WHERE case_id IN (SELECT id FROM student_cases WHERE case_code IN ($placeholders)) '
            'AND id NOT IN ('
            "SELECT entity_id FROM sync_outbox WHERE entity_type = 'followup' AND entity_id IS NOT NULL"
            ')',
            <Object?>[syncIso, ...chunk],
          );
        } else {
          await txn.rawUpdate(
            "UPDATE student_cases SET sync_status = 'synced', last_synced_at = ? WHERE case_code IN ($placeholders)",
            <Object?>[syncIso, ...chunk],
          );

          await txn.rawUpdate(
            "UPDATE case_followups SET sync_status = 'synced', last_synced_at = ? WHERE case_id IN (SELECT id FROM student_cases WHERE case_code IN ($placeholders))",
            <Object?>[syncIso, ...chunk],
          );

          await txn.rawDelete(
            'DELETE FROM sync_outbox WHERE case_code IN ($placeholders)',
            chunk,
          );
        }
      }

      if (syncedReportIds.isNotEmpty) {
        final placeholders =
            List<String>.filled(syncedReportIds.length, '?').join(', ');
        await txn.rawUpdate(
          "UPDATE guardian_reports SET sync_status = 'synced' WHERE remote_id IN ($placeholders)",
          syncedReportIds,
        );
      }

      if (acknowledgedReportIds.isNotEmpty) {
        final placeholders =
            List<String>.filled(acknowledgedReportIds.length, '?').join(', ');
        await txn.rawUpdate(
          'UPDATE guardian_reports SET ack_pending = 0 WHERE remote_id IN ($placeholders)',
          acknowledgedReportIds,
        );
        if (maxOutboxId != null) {
          await txn.rawDelete(
            "DELETE FROM sync_outbox WHERE entity_type = 'ack_report' AND id <= ?",
            <Object?>[maxOutboxId],
          );
        } else {
          await txn.rawDelete(
            "DELETE FROM sync_outbox WHERE entity_type = 'ack_report'",
          );
        }
      }

      if (syncedAppointmentIds.isNotEmpty) {
        final placeholders =
            List<String>.filled(syncedAppointmentIds.length, '?').join(', ');
        await txn.rawUpdate(
          "UPDATE guardian_appointments SET sync_status = 'synced' WHERE remote_id IN ($placeholders)",
          syncedAppointmentIds,
        );
      }

      if (deletedAppointmentIds.isNotEmpty) {
        if (maxOutboxId != null) {
          await txn.rawDelete(
            "DELETE FROM sync_outbox WHERE operation = 'delete_appointment' AND id <= ?",
            <Object?>[maxOutboxId],
          );
        } else {
          await txn.rawDelete(
            "DELETE FROM sync_outbox WHERE operation = 'delete_appointment'",
          );
        }
      }

      if (confirmedAppointmentIds.isNotEmpty) {
        final placeholders =
            List<String>.filled(confirmedAppointmentIds.length, '?').join(', ');
        await txn.rawUpdate(
          'UPDATE guardian_appointments SET confirm_pending = 0 WHERE remote_id IN ($placeholders)',
          confirmedAppointmentIds,
        );
        if (maxOutboxId != null) {
          await txn.rawDelete(
            "DELETE FROM sync_outbox WHERE entity_type = 'confirm_appointment' AND id <= ?",
            <Object?>[maxOutboxId],
          );
        } else {
          await txn.rawDelete(
            "DELETE FROM sync_outbox WHERE entity_type = 'confirm_appointment'",
          );
        }
      }

      if (readNotificationIds.isNotEmpty) {
        final placeholders =
            List<String>.filled(readNotificationIds.length, '?').join(', ');
        await txn.rawUpdate(
          'UPDATE guardian_notifications SET read_pending = 0 WHERE remote_id IN ($placeholders)',
          readNotificationIds,
        );
      }

      await _setSettingTxn(txn, _lastSyncAtSettingKey, syncIso);

      if (uniqueCodes.isNotEmpty || syncedReportIds.isNotEmpty) {
        await _logAuditTxn(
          txn,
          'SINCRONIZACION_NUBE',
          'Sincronizacion completada con la nube institucional.',
        );
      }
    });
  }

  Future<void> markSyncFailed(String error) async {
    final db = await database;
    final trimmed = error.trim();
    final safeError =
        trimmed.length > 500 ? trimmed.substring(0, 500) : trimmed;

    await db.transaction<void>((Transaction txn) async {
      await txn.rawUpdate(
        "UPDATE student_cases SET sync_status = 'error' WHERE sync_status = 'pending'",
      );
      await txn.rawUpdate(
        "UPDATE case_followups SET sync_status = 'error' WHERE sync_status = 'pending'",
      );
      await txn.rawUpdate(
        "UPDATE guardian_reports SET sync_status = 'error' WHERE sync_status = 'pending'",
      );
      await txn.rawUpdate(
        "UPDATE guardian_appointments SET sync_status = 'error' WHERE sync_status = 'pending'",
      );
      await txn.rawUpdate(
        'UPDATE sync_outbox SET attempts = attempts + 1, last_error = ?',
        <Object?>[safeError],
      );
      await _logAuditTxn(
        txn,
        'ERROR_SINCRONIZACION',
        safeError.isEmpty
            ? 'No fue posible completar la sincronizacion en la nube.'
            : safeError,
      );
    });
  }

  Future<void> mergePulledCloudRecords({
    required List<StudentCase> remoteCases,
    List<CloudStepPayload> remoteSteps = const <CloudStepPayload>[],
    required List<CaseFollowup> remoteFollowups,
    List<GuardianReport> remoteReports = const <GuardianReport>[],
    List<GuardianAppointment> remoteAppointments =
        const <GuardianAppointment>[],
    List<GuardianNotification> remoteNotifications =
        const <GuardianNotification>[],
    DateTime? syncedAt,
  }) async {
    final db = await database;
    final effectiveSyncAt = (syncedAt ?? DateTime.now()).toUtc();
    final syncIso = effectiveSyncAt.toIso8601String();

    await db.transaction<void>((Transaction txn) async {
      final existingCodeRows = await txn.query(
        'student_cases',
        columns: <String>['id', 'case_code'],
      );
      final caseIdByCode = <String, int>{
        for (final r in existingCodeRows)
          if (((r['case_code'] as String?) ?? '').isNotEmpty)
            r['case_code'] as String: r['id'] as int,
      };

      for (final remoteCase in remoteCases) {
        final code = remoteCase.caseCode.trim();
        if (code.isEmpty) continue;

        final pendingDeletes = await txn.query(
          'sync_outbox',
          columns: <String>['id'],
          where: "case_code = ? AND operation = 'delete'",
          whereArgs: <Object?>[code],
          limit: 1,
        );
        if (pendingDeletes.isNotEmpty) {
          continue;
        }

        final existingRows = await txn.query(
          'student_cases',
          columns: <String>[
            'id',
            'updated_at',
            'sync_status',
            'remote_id',
            'initial_situation',
          ],
          where: 'case_code = ?',
          whereArgs: <Object?>[code],
          limit: 1,
        );

        if (existingRows.isEmpty) {
          final insertMap = remoteCase
              .copyWith(
                id: null,
                syncStatus: 'synced',
                lastSyncedAt: effectiveSyncAt,
              )
              .toMap();
          final newCaseId = await txn.insert(
            'student_cases',
            insertMap,
            conflictAlgorithm: ConflictAlgorithm.abort,
          );
          await _ensureProtocolStepsTxn(
            txn,
            caseId: newCaseId,
            profileType: remoteCase.profileType,
            completedStepsCount: remoteCase.completedStepsCount,
            completedTimestampIso: syncIso,
          );
          caseIdByCode[code] = newCaseId;
        } else {
          final row = existingRows.first;
          final localId = row['id'] as int;
          final localSyncStatus = (row['sync_status'] as String?) ?? 'pending';
          final localRemoteId = row['remote_id'] as String?;
          final localSituation = (row['initial_situation'] as String?) ?? '';
          final localUpdatedAt = DateTime.tryParse(
                (row['updated_at'] as String?) ?? '',
              ) ??
              DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

          final remoteUpdatedUtc = remoteCase.updatedAt.toUtc();
          final localUpdatedUtc = localUpdatedAt.toUtc();
          final shouldOverwrite = localSyncStatus == 'synced' ||
              remoteUpdatedUtc.isAfter(localUpdatedUtc);

          if (shouldOverwrite) {
            await txn.update(
              'student_cases',
              <String, Object?>{
                'student_initials': remoteCase.studentInitials,
                'grade_level': remoteCase.gradeLevel,
                'school_code': remoteCase.schoolCode,
                'school_name': remoteCase.schoolName,
                'profile_type': remoteCase.profileType.dbKey,
                'status': remoteCase.status.dbKey,
                'initial_situation': remoteCase.initialSituation.isNotEmpty
                    ? remoteCase.initialSituation
                    : localSituation,
                'teacher_name': remoteCase.teacherName,
                'guardian_email': remoteCase.guardianEmail,
                'guardian_name': remoteCase.guardianName,
                'updated_at': remoteUpdatedUtc.toIso8601String(),
                'is_demo_data': remoteCase.isDemoData ? 1 : 0,
                'remote_id': remoteCase.remoteId ?? localRemoteId,
                'sync_status': 'synced',
                'last_synced_at': syncIso,
              },
              where: 'id = ?',
              whereArgs: <Object?>[localId],
            );

            await txn.delete(
              'sync_outbox',
              where:
                  "entity_type = 'case' AND case_code = ? AND operation = 'upsert'",
              whereArgs: <Object?>[code],
            );
          }

          await _ensureProtocolStepsTxn(
            txn,
            caseId: localId,
            profileType: remoteCase.profileType,
            completedStepsCount: 0,
            completedTimestampIso: syncIso,
          );
          caseIdByCode[code] = localId;
        }
      }

      for (final step in remoteSteps) {
        final code = step.caseCode.trim();
        if (code.isEmpty) continue;
        final targetCaseId = caseIdByCode[code] ??
            await _lookupCaseIdByCodeTxn(txn, code);
        if (targetCaseId == null) continue;

        await txn.insert(
          'case_step_progress',
          <String, Object?>{
            'case_id': targetCaseId,
            'step_number': step.stepNumber,
            'is_completed': step.isCompleted ? 1 : 0,
            'notes': step.notes,
            'completed_at': step.completedAt?.toUtc().toIso8601String(),
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      for (final remoteFollowup in remoteFollowups) {
        final followupCode = remoteFollowup.caseCode?.trim() ?? '';
        int? targetCaseId;
        if (followupCode.isNotEmpty) {
          targetCaseId = caseIdByCode[followupCode] ??
              await _lookupCaseIdByCodeTxn(txn, followupCode);
          if (targetCaseId != null) {
            caseIdByCode[followupCode] = targetCaseId;
          }
        }
        if (targetCaseId == null) continue;

        final existingFollowups = await txn.query(
          'case_followups',
          columns: <String>[
            'id',
            'remote_id',
            'action_taken',
            'responsible_author',
            'logged_at',
          ],
          where: 'case_id = ?',
          whereArgs: <Object?>[targetCaseId],
        );

        int? matchedId;
        final remoteFollowupId = remoteFollowup.remoteId?.trim();
        final remoteLoggedUtc = remoteFollowup.loggedAt.toUtc();

        for (final existing in existingFollowups) {
          final existingRemoteId = (existing['remote_id'] as String?)?.trim();
          if (remoteFollowupId != null &&
              remoteFollowupId.isNotEmpty &&
              existingRemoteId == remoteFollowupId) {
            matchedId = existing['id'] as int;
            break;
          }

          final existingAction = (existing['action_taken'] as String?) ?? '';
          final existingAuthor =
              (existing['responsible_author'] as String?) ?? '';
          final existingLogged = DateTime.tryParse(
                (existing['logged_at'] as String?) ?? '',
              )?.toUtc();
          final sameTime = existingLogged != null &&
              existingLogged.difference(remoteLoggedUtc).abs() <=
                  const Duration(seconds: 1);

          if (existingAction == remoteFollowup.actionTaken &&
              existingAuthor == remoteFollowup.responsibleAuthor &&
              sameTime) {
            matchedId = existing['id'] as int;
            break;
          }
        }

        if (matchedId != null) {
          await txn.update(
            'case_followups',
            <String, Object?>{
              if (remoteFollowupId != null && remoteFollowupId.isNotEmpty)
                'remote_id': remoteFollowupId,
              'sync_status': 'synced',
              'last_synced_at': syncIso,
            },
            where: 'id = ?',
            whereArgs: <Object?>[matchedId],
          );
        } else {
          await txn.insert('case_followups', <String, Object?>{
            'case_id': targetCaseId,
            'action_taken': remoteFollowup.actionTaken,
            'responsible_author': remoteFollowup.responsibleAuthor,
            'resulting_status': remoteFollowup.resultingStatus.dbKey,
            'logged_at': remoteLoggedUtc.toIso8601String(),
            'remote_id': remoteFollowupId,
            'sync_status': 'synced',
            'last_synced_at': syncIso,
          });
        }
      }

      for (final remoteReport in remoteReports) {
        final code = remoteReport.caseCode.trim();
        final remId = remoteReport.remoteId.trim();
        if (code.isEmpty || remId.isEmpty) continue;

        final targetCaseId = caseIdByCode[code] ??
            await _lookupCaseIdByCodeTxn(txn, code);
        if (targetCaseId == null) continue;

        final existingRep = await txn.query(
          'guardian_reports',
          where: 'remote_id = ?',
          whereArgs: <Object?>[remId],
          limit: 1,
        );

        if (existingRep.isEmpty) {
          await txn.insert(
            'guardian_reports',
            remoteReport
                .copyWith(
                  id: null,
                  caseId: targetCaseId,
                  syncStatus: 'synced',
                  ackPending: false,
                )
                .toMap(),
          );
        } else {
          final localAckPending = ((existingRep.first['ack_pending'] as int?) ?? 0) != 0;
          final localReadRaw = existingRep.first['guardian_read_at'] as String?;
          final effectiveReadIso = remoteReport.guardianReadAt?.toUtc().toIso8601String() ??
              (localAckPending ? localReadRaw : null);

          await txn.update(
            'guardian_reports',
            <String, Object?>{
              'case_id': targetCaseId,
              'case_code': code,
              if (remoteReport.schoolCode.isNotEmpty)
                'school_code': remoteReport.schoolCode,
              'title': remoteReport.title,
              'summary': remoteReport.summary,
              'home_recommendations': remoteReport.homeRecommendations,
              'teacher_name': remoteReport.teacherName,
              'case_status': remoteReport.caseStatus.dbKey,
              'published_at': remoteReport.publishedAt.toUtc().toIso8601String(),
              'guardian_read_at': effectiveReadIso,
              'sync_status': 'synced',
              'ack_pending':
                  remoteReport.guardianReadAt != null ? 0 : (localAckPending ? 1 : 0),
            },
            where: 'remote_id = ?',
            whereArgs: <Object?>[remId],
          );
        }
      }

      for (final remoteAppt in remoteAppointments) {
        final code = remoteAppt.caseCode.trim();
        final remId = remoteAppt.remoteId.trim();
        if (code.isEmpty || remId.isEmpty) continue;

        final targetCaseId = caseIdByCode[code] ??
            await _lookupCaseIdByCodeTxn(txn, code);
        if (targetCaseId == null) continue;

        final existingAppt = await txn.query(
          'guardian_appointments',
          where: 'remote_id = ?',
          whereArgs: <Object?>[remId],
          limit: 1,
        );

        if (existingAppt.isEmpty) {
          await txn.insert(
            'guardian_appointments',
            remoteAppt
                .copyWith(
                  id: null,
                  caseId: targetCaseId,
                  syncStatus: 'synced',
                  confirmPending: false,
                )
                .toMap(),
          );
        } else {
          final localSync =
              (existingAppt.first['sync_status'] as String?) ?? 'synced';
          final localConfirmPending =
              ((existingAppt.first['confirm_pending'] as int?) ?? 0) != 0;
          final localConfRaw =
              existingAppt.first['guardian_confirmed_at'] as String?;
          final effectiveConfIso =
              remoteAppt.guardianConfirmedAt?.toUtc().toIso8601String() ??
                  (localConfirmPending ? localConfRaw : null);

          if (localSync == 'synced') {
            await txn.update(
              'guardian_appointments',
              <String, Object?>{
                'case_id': targetCaseId,
                'case_code': code,
                if (remoteAppt.schoolCode.isNotEmpty)
                  'school_code': remoteAppt.schoolCode,
                'scheduled_at':
                    remoteAppt.scheduledAt.toUtc().toIso8601String(),
                'teacher_name': remoteAppt.teacherName,
                'session_summary': remoteAppt.sessionSummary,
                'relevant_info': remoteAppt.relevantInfo,
                'status': remoteAppt.status.dbKey,
                'guardian_confirmed_at': effectiveConfIso,
                'sync_status': 'synced',
                'confirm_pending': remoteAppt.guardianConfirmedAt != null
                    ? 0
                    : (localConfirmPending ? 1 : 0),
              },
              where: 'remote_id = ?',
              whereArgs: <Object?>[remId],
            );
          }
        }
      }

      for (final remoteNotif in remoteNotifications) {
        final remId = remoteNotif.remoteId.trim();
        if (remId.isEmpty) continue;

        final existingNotif = await txn.query(
          'guardian_notifications',
          where: 'remote_id = ?',
          whereArgs: <Object?>[remId],
          limit: 1,
        );

        if (existingNotif.isEmpty) {
          // Elimina aviso local provisional equivalente para evitar duplicados en el mismo telefono.
          if (remoteNotif.referenceRemoteId.isNotEmpty) {
            await txn.delete(
              'guardian_notifications',
              where:
                  "remote_id LIKE 'local-notif-%' AND reference_remote_id = ?",
              whereArgs: <Object?>[remoteNotif.referenceRemoteId],
            );
          }
          await txn.insert(
            'guardian_notifications',
            remoteNotif
                .copyWith(
                  id: null,
                  notifiedLocally: remoteNotif.isRead,
                  readPending: false,
                )
                .toMap(),
          );
        } else {
          final localReadPending =
              ((existingNotif.first['read_pending'] as int?) ?? 0) != 0;
          final localReadRaw = existingNotif.first['read_at'] as String?;
          final localAlerted =
              ((existingNotif.first['notified_locally'] as int?) ?? 0) != 0;
          final effectiveReadIso =
              remoteNotif.readAt?.toUtc().toIso8601String() ??
                  (localReadPending ? localReadRaw : null);

          await txn.update(
            'guardian_notifications',
            <String, Object?>{
              'title': remoteNotif.title,
              'message': remoteNotif.message,
              'read_at': effectiveReadIso,
              'notified_locally':
                  (localAlerted || effectiveReadIso != null) ? 1 : 0,
              'read_pending': remoteNotif.readAt != null
                  ? 0
                  : (localReadPending ? 1 : 0),
            },
            where: 'remote_id = ?',
            whereArgs: <Object?>[remId],
          );
        }
      }

      if (syncedAt != null) {
        await _setSettingTxn(txn, _lastSyncAtSettingKey, syncIso);
      }
    });
  }

  Future<int?> _lookupCaseIdByCodeTxn(Transaction txn, String code) async {
    final rows = await txn.query(
      'student_cases',
      columns: <String>['id'],
      where: 'case_code = ?',
      whereArgs: <Object?>[code],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['id'] as int;
  }

  Future<void> _ensureProtocolStepsTxn(
    Transaction txn, {
    required int caseId,
    required InclusionProfileType profileType,
    required int completedStepsCount,
    required String completedTimestampIso,
  }) async {
    final existingCountRows = await txn.rawQuery(
      'SELECT COUNT(*) AS cnt FROM case_step_progress WHERE case_id = ?',
      <Object?>[caseId],
    );
    final existingCount = (existingCountRows.first['cnt'] as int?) ?? 0;
    if (existingCount > 0) return;

    final protocol = LegalProtocolsCatalog.byType(profileType);
    for (int i = 0; i < protocol.steps.length; i++) {
      final step = protocol.steps[i];
      final isDone = i < completedStepsCount;
      await txn.insert(
        'case_step_progress',
        <String, Object?>{
          'case_id': caseId,
          'step_number': step.stepNumber,
          'is_completed': isDone ? 1 : 0,
          'notes': '',
          'completed_at': isDone ? completedTimestampIso : null,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }

  Future<KpiSummary> computeKpiSummary({String? schoolCode}) async {
    final db = await database;
    final cleanSchool = (schoolCode ?? '').trim();
    final whereCase = cleanSchool.isEmpty ? '' : 'WHERE school_code = ?';
    final args = cleanSchool.isEmpty ? const <Object?>[] : <Object?>[cleanSchool];

    final statusRows = await db.rawQuery('''
      SELECT
        COUNT(*) AS total_cases,
        COALESCE(SUM(CASE WHEN status = 'abierto' THEN 1 ELSE 0 END), 0) AS open_cases,
        COALESCE(SUM(CASE WHEN status = 'en_seguimiento' THEN 1 ELSE 0 END), 0) AS followup_cases,
        COALESCE(SUM(CASE WHEN status = 'resuelto' THEN 1 ELSE 0 END), 0) AS resolved_cases,
        COALESCE(SUM(CASE WHEN is_demo_data = 1 THEN 1 ELSE 0 END), 0) AS demo_cases
      FROM student_cases
      $whereCase
    ''', args);

    final totalCases = (statusRows.first['total_cases'] as int?) ?? 0;
    final openCases = (statusRows.first['open_cases'] as int?) ?? 0;
    final followupCases = (statusRows.first['followup_cases'] as int?) ?? 0;
    final resolvedCases = (statusRows.first['resolved_cases'] as int?) ?? 0;
    final demoCases = (statusRows.first['demo_cases'] as int?) ?? 0;

    final coverageRows = cleanSchool.isEmpty
        ? await db.rawQuery('''
            SELECT COUNT(DISTINCT case_id) AS active_protocol_cases
            FROM case_step_progress
            WHERE is_completed = 1
          ''')
        : await db.rawQuery('''
            SELECT COUNT(DISTINCT sp.case_id) AS active_protocol_cases
            FROM case_step_progress sp
            INNER JOIN student_cases c ON c.id = sp.case_id
            WHERE sp.is_completed = 1 AND c.school_code = ?
          ''', args);
    final activeProtocolCases =
        (coverageRows.first['active_protocol_cases'] as int?) ?? 0;

    final followupCountRows = cleanSchool.isEmpty
        ? await db.rawQuery(
            'SELECT COUNT(*) AS total_followups FROM case_followups',
          )
        : await db.rawQuery('''
            SELECT COUNT(*) AS total_followups
            FROM case_followups f
            INNER JOIN student_cases c ON c.id = f.case_id
            WHERE c.school_code = ?
          ''', args);
    final totalFollowups =
        (followupCountRows.first['total_followups'] as int?) ?? 0;

    final distRows = await db.rawQuery('''
      SELECT profile_type, COUNT(*) AS cnt
      FROM student_cases
      $whereCase
      GROUP BY profile_type
    ''', args);

    final distribution = <InclusionProfileType, int>{
      InclusionProfileType.migrante: 0,
      InclusionProfileType.nee: 0,
      InclusionProfileType.vulnerabilidad: 0,
      InclusionProfileType.convivencia: 0,
      InclusionProfileType.mixto: 0,
    };

    for (final row in distRows) {
      final rawType = (row['profile_type'] as String?) ?? 'mixto';
      final count = (row['cnt'] as int?) ?? 0;
      final type = InclusionProfileType.fromDbKey(rawType);
      distribution[type] = (distribution[type] ?? 0) + count;
    }

    final pendingSyncCount = await getPendingSyncCount(schoolCode: schoolCode);

    return KpiSummary(
      totalCases: totalCases,
      openCases: openCases,
      inFollowupCases: followupCases,
      resolvedCases: resolvedCases,
      casesWithActiveProtocol: activeProtocolCases,
      totalFollowupEntries: totalFollowups,
      profileDistribution: distribution,
      hasDemoData: demoCases > 0,
      pendingSyncCount: pendingSyncCount,
    );
  }

  Future<List<Map<String, Object?>>> getRecentAuditLogs({int limit = 25}) async {
    final db = await database;
    return db.query(
      'audit_logs',
      orderBy: 'id DESC',
      limit: limit,
    );
  }

  String _generateFollowupRemoteId(String caseCode, DateTime timestamp) {
    _outboxSeq++;
    return 'fu-$caseCode-${timestamp.toUtc().microsecondsSinceEpoch}-$_outboxSeq';
  }

  Future<void> _enqueueOutboxTxn(
    Transaction txn, {
    required String entityType,
    int? entityId,
    required String caseCode,
    required String operation,
    required Map<String, Object?> payload,
  }) async {
    if (operation == 'delete') {
      await txn.delete(
        'sync_outbox',
        where: 'case_code = ?',
        whereArgs: <Object?>[caseCode],
      );
    } else if (entityType == 'case') {
      await txn.delete(
        'sync_outbox',
        where:
            "entity_type = 'case' AND case_code = ? AND operation = 'upsert'",
        whereArgs: <Object?>[caseCode],
      );
    } else if (entityType == 'followup' && entityId != null) {
      await txn.delete(
        'sync_outbox',
        where: "entity_type = 'followup' AND entity_id = ?",
        whereArgs: <Object?>[entityId],
      );
    } else if (entityType == 'report' && entityId != null) {
      await txn.delete(
        'sync_outbox',
        where: "entity_type = 'report' AND entity_id = ?",
        whereArgs: <Object?>[entityId],
      );
    } else if (entityType == 'appointment' && entityId != null) {
      await txn.delete(
        'sync_outbox',
        where: "entity_type = 'appointment' AND entity_id = ?",
        whereArgs: <Object?>[entityId],
      );
    }

    await txn.insert('sync_outbox', <String, Object?>{
      'entity_type': entityType,
      'entity_id': entityId,
      'case_code': caseCode,
      'operation': operation,
      'payload_json': jsonEncode(payload),
      'attempts': 0,
      'last_error': null,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<void> _logAuditTxn(
    Transaction txn,
    String eventType,
    String detail,
  ) async {
    await txn.insert('audit_logs', <String, Object?>{
      'event_type': eventType,
      'detail': detail,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
      _db = null;
    }
  }
}
