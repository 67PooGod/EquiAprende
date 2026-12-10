import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:equiaprende/core/security/auth_security.dart';
import 'package:equiaprende/core/theme/app_theme.dart';
import 'package:equiaprende/core/utils/date_formatters.dart';
import 'package:equiaprende/domain/models/app_preferences.dart';
import 'package:equiaprende/presentation/controllers/equiaprende_controller.dart';
import 'package:equiaprende/presentation/widgets/profile_badge.dart';

class DataSyncScreen extends StatefulWidget {
  const DataSyncScreen({
    super.key,
    required this.controller,
  });

  final EquiAprendeController controller;

  @override
  State<DataSyncScreen> createState() => _DataSyncScreenState();
}

class _DataSyncScreenState extends State<DataSyncScreen> {
  final GlobalKey<FormState> _passwordFormKey = GlobalKey<FormState>();

  final TextEditingController _csvInputController = TextEditingController();
  late final TextEditingController _defaultTeacherController;
  final TextEditingController _currentPasswordController =
      TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();

  late AppPreferences _loadedPreferencesSnapshot;

  bool _obscureCurrentPassword = true;
  bool _obscureNewPassword = true;
  bool _hasUnsavedPrefEdits = false;

  String? _accountFeedbackMessage;
  bool _accountFeedbackIsError = false;
  String? _prefsFeedbackMessage;
  String? _cloudFeedbackMessage;
  bool _cloudFeedbackIsError = false;
  String? _syncFeedbackMessage;
  bool _syncFeedbackIsError = false;

  @override
  void initState() {
    super.initState();
    final initialPrefs = widget.controller.preferences;
    _loadedPreferencesSnapshot = initialPrefs;
    _defaultTeacherController =
        TextEditingController(text: initialPrefs.defaultTeacherName);
  }

  @override
  void didUpdateWidget(covariant DataSyncScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final latestPrefs = widget.controller.preferences;
    if (!_hasUnsavedPrefEdits && latestPrefs != _loadedPreferencesSnapshot) {
      _loadedPreferencesSnapshot = latestPrefs;
      _defaultTeacherController.text = latestPrefs.defaultTeacherName;
    }
  }

  @override
  void dispose() {
    _csvInputController.dispose();
    _defaultTeacherController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleChangeOwnPassword() async {
    final valid = _passwordFormKey.currentState?.validate() ?? false;
    if (!valid) return;

    final err = await widget.controller.changeOwnPassword(
      currentPassword: _currentPasswordController.text,
      newPassword: _newPasswordController.text.trim(),
    );
    if (!mounted) return;

    setState(() {
      if (err == null) {
        _accountFeedbackIsError = false;
        _accountFeedbackMessage = 'Contrasena actualizada correctamente.';
        _currentPasswordController.clear();
        _newPasswordController.clear();
      } else {
        _accountFeedbackIsError = true;
        _accountFeedbackMessage = err;
      }
    });
  }

  Future<void> _handleSaveTextPreferences() async {
    final current = widget.controller.preferences;
    final teacher = _defaultTeacherController.text.trim();
    final updated = current.copyWith(
      defaultSchoolName: widget.controller.activeSchoolName,
      defaultTeacherName: teacher.isEmpty ? 'Equipo de Aula / PIE' : teacher,
    );
    await widget.controller.updatePreferences(updated);
    if (!mounted) return;
    setState(() {
      _hasUnsavedPrefEdits = false;
      _loadedPreferencesSnapshot = updated;
      _prefsFeedbackMessage = 'Preferencias guardadas correctamente.';
    });
  }

  Future<void> _handleSyncNow() async {
    setState(() {
      _cloudFeedbackMessage = null;
    });
    final ok = await widget.controller.syncWithCloud();
    if (!mounted) return;
    setState(() {
      _cloudFeedbackIsError = !ok;
      _cloudFeedbackMessage = widget.controller.syncStatusMessage ??
          (ok
              ? 'Datos sincronizados con tu establecimiento.'
              : 'No se pudo completar la sincronizacion en este momento.');
    });
  }

  void _fillSampleSheetTemplate() {
    final schoolName = widget.controller.activeSchoolName;
    _csvInputController.text =
        'case_code,student_initials,grade_level,school_name,profile_type,status,teacher_name,guardian_email,guardian_name,initial_situation\n'
        'CPA-2026-001,A.M.C.,5° Basico A,$schoolName,nee,en_seguimiento,Equipo Docente PIE,familia@colegio.cl,Apoderado Titular,Requiere apoyos DUA y adecuacion de acceso Decreto 83.';
    setState(() {
      _syncFeedbackIsError = false;
      _syncFeedbackMessage =
          'Plantilla CSV cargada. Edita los datos reales y presiona "Importar al registro".';
    });
  }

  Future<void> _handleImportCsv() async {
    final text = _csvInputController.text.trim();
    if (text.isEmpty) {
      setState(() {
        _syncFeedbackIsError = true;
        _syncFeedbackMessage =
            'Pega primero las filas CSV o TSV exportadas desde tu planilla.';
      });
      return;
    }

    try {
      final result = await widget.controller.importCsvText(text);
      if (!mounted) return;
      setState(() {
        _syncFeedbackIsError = result.importedCount == 0 && result.errors.isNotEmpty;
        final errDetail =
            result.errors.isEmpty ? '' : ' Avisos: ${result.errors.join(" ")}';
        _syncFeedbackMessage =
            'Importacion completada: ${result.importedCount} casos guardados, ${result.skippedCount} omitidos.$errDetail';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _syncFeedbackIsError = true;
        _syncFeedbackMessage = 'Error al importar datos CSV/TSV: $e';
      });
    }
  }

  Future<void> _handleExportCsv() async {
    try {
      final csv = await widget.controller.exportCsvText();
      await Clipboard.setData(ClipboardData(text: csv));
      if (!mounted) return;
      setState(() {
        _syncFeedbackIsError = false;
        _syncFeedbackMessage =
            'Respaldo CSV copiado al portapapeles (${widget.controller.cases.length} casos exportados).';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _syncFeedbackIsError = true;
        _syncFeedbackMessage = 'Error al exportar respaldo CSV: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final isDocente = widget.controller.isDocente;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 96 + bottomInset),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(18),
                decoration: AppTheme.lirmiCardDecoration(radius: 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppTheme.softVioletAccent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        isDocente
                            ? Icons.settings_outlined
                            : Icons.person_outline_rounded,
                        color: AppTheme.primary,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            isDocente
                                ? 'Ajustes y Mi Establecimiento'
                                : 'Mi Cuenta Familiar',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Establecimiento asignado, estado de nube y preferencias de pantalla.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _buildSchoolAndCloudCard(context, theme),
              const SizedBox(height: 16),
              _buildAccountSessionCard(context, theme),
              const SizedBox(height: 16),
              _buildGeneralPreferencesCard(context, theme),
              if (isDocente) ...<Widget>[
                const SizedBox(height: 16),
                if (_syncFeedbackMessage != null) ...<Widget>[
                  _buildFeedbackBanner(
                    theme: theme,
                    message: _syncFeedbackMessage!,
                    isError: _syncFeedbackIsError,
                  ),
                  const SizedBox(height: 16),
                ],
                _buildDataAndPrivacyCard(context, theme),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSchoolAndCloudCard(BuildContext context, ThemeData theme) {
    final lastSync = widget.controller.lastSyncedAt;
    final isSyncing = widget.controller.syncPhase == CloudSyncPhase.syncing;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.lirmiCardDecoration(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppTheme.softBlueChip,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.apartment_rounded,
                  color: Color(0xFF1D4ED8),
                  size: 19,
                ),
              ),
              Text(
                'Colegio y Respaldo en la Nube',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SyncStatusChip(
                phase: widget.controller.syncPhase,
                pendingCount: widget.controller.pendingSyncCount,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.softViolet,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  widget.controller.activeSchoolName,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Codigo institucional: ${widget.controller.activeSchoolCode}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (lastSync != null) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              'Ultima actualizacion en la nube: ${_formatDateTime(lastSync)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppTheme.textMuted,
              ),
            ),
          ],
          if (_cloudFeedbackMessage != null) ...<Widget>[
            const SizedBox(height: 12),
            _buildFeedbackBanner(
              theme: theme,
              message: _cloudFeedbackMessage!,
              isError: _cloudFeedbackIsError,
            ),
          ],
          if (widget.controller.hasCloudSession) ...<Widget>[
            const SizedBox(height: 14),
            OutlinedButton.icon(
              key: const Key('sync_now_button'),
              onPressed: isSyncing ? null : _handleSyncNow,
              icon: isSyncing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.sync_rounded, size: 18),
              label: Text(
                isSyncing ? 'Sincronizando...' : 'Actualizar datos con la nube',
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAccountSessionCard(BuildContext context, ThemeData theme) {
    final user = widget.controller.currentUser;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.lirmiCardDecoration(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppTheme.softVioletAccent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.badge_outlined,
                  color: AppTheme.primary,
                  size: 19,
                ),
              ),
              Text(
                'Mi Cuenta y Sesion',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (user != null) RoleBadge(role: user.role),
            ],
          ),
          const SizedBox(height: 10),
          if (user != null)
            Text(
              'Sesion activa: ${user.displayName} (${user.username}).',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
          if (user != null && user.isDefaultPassword) ...<Widget>[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFFF97316).withValues(alpha: 0.25),
                ),
              ),
              child: Text(
                'Contrasena inicial activa. Puedes personalizarla abajo.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: const Color(0xFF92400E),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Form(
            key: _passwordFormKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Cambiar mi contrasena',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _currentPasswordController,
                  obscureText: _obscureCurrentPassword,
                  decoration: InputDecoration(
                    labelText: 'Contrasena actual',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      tooltip: _obscureCurrentPassword
                          ? 'Mostrar contrasena actual'
                          : 'Ocultar contrasena actual',
                      onPressed: () {
                        setState(() {
                          _obscureCurrentPassword = !_obscureCurrentPassword;
                        });
                      },
                      icon: Icon(
                        _obscureCurrentPassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  validator: (String? value) {
                    if ((value ?? '').trim().isEmpty) {
                      return 'Ingresa tu contrasena actual.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _newPasswordController,
                  obscureText: _obscureNewPassword,
                  decoration: InputDecoration(
                    labelText: 'Nueva contrasena segura',
                    hintText: 'Minimo 8 caracteres, al menos 1 letra y 1 numero',
                    prefixIcon: const Icon(Icons.password_rounded),
                    suffixIcon: IconButton(
                      tooltip: _obscureNewPassword
                          ? 'Mostrar nueva contrasena'
                          : 'Ocultar nueva contrasena',
                      onPressed: () {
                        setState(() {
                          _obscureNewPassword = !_obscureNewPassword;
                        });
                      },
                      icon: Icon(
                        _obscureNewPassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  validator: (String? value) {
                    return AuthSecurity.validatePasswordStrength(value ?? '');
                  },
                ),
                if (_accountFeedbackMessage != null) ...<Widget>[
                  const SizedBox(height: 12),
                  _buildFeedbackBanner(
                    theme: theme,
                    message: _accountFeedbackMessage!,
                    isError: _accountFeedbackIsError,
                  ),
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: <Widget>[
                    ElevatedButton.icon(
                      onPressed: _handleChangeOwnPassword,
                      icon: const Icon(Icons.key_rounded, size: 18),
                      label: const Text('Actualizar contrasena'),
                    ),
                    OutlinedButton.icon(
                      onPressed: widget.controller.logout,
                      icon: const Icon(Icons.logout_rounded, size: 18),
                      label: const Text('Cerrar sesion'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGeneralPreferencesCard(BuildContext context, ThemeData theme) {
    final prefs = widget.controller.preferences;
    final isDocente = widget.controller.isDocente;

    Widget buildScalePill(String label, double factor) {
      final isSelected = (prefs.textScaleFactor - factor).abs() < 0.05;
      return Material(
        color: isSelected ? AppTheme.primary : AppTheme.surface,
        borderRadius: BorderRadius.circular(9999),
        child: InkWell(
          borderRadius: BorderRadius.circular(9999),
          onTap: () {
            widget.controller.updatePreferences(
              prefs.copyWith(textScaleFactor: factor),
            );
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(9999),
              border: Border.all(
                color: isSelected ? AppTheme.primary : AppTheme.hairline,
              ),
            ),
            child: Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: isSelected ? Colors.white : AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.lirmiCardDecoration(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppTheme.softVioletAccent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.tune_rounded,
                  color: AppTheme.primary,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Configuracion General',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Material(
            type: MaterialType.transparency,
            child: Column(
              children: <Widget>[
                SwitchListTile(
                  value: prefs.enableAnimations,
                  contentPadding: EdgeInsets.zero,
                  onChanged: (bool value) {
                    widget.controller.updatePreferences(
                      prefs.copyWith(enableAnimations: value),
                    );
                  },
                  title: const Text('Animaciones fluidas en pantalla'),
                ),
                if (isDocente)
                  SwitchListTile(
                    value: prefs.compactMode,
                    contentPadding: EdgeInsets.zero,
                    onChanged: (bool value) {
                      widget.controller.updatePreferences(
                        prefs.copyWith(compactMode: value),
                      );
                    },
                    title: const Text('Modo compacto en listados'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Tamano de texto de la aplicacion',
            style: theme.textTheme.titleMedium?.copyWith(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              buildScalePill('Estandar (100%)', 1.0),
              buildScalePill('Grande (115%)', 1.15),
              buildScalePill('Extra grande (130%)', 1.30),
            ],
          ),
          if (isDocente) ...<Widget>[
            const SizedBox(height: 16),
            TextFormField(
              controller: _defaultTeacherController,
              decoration: const InputDecoration(
                labelText: 'Firma profesional por defecto',
                hintText: 'Ej. Equipo de Aula / PIE',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
              onChanged: (_) {
                _hasUnsavedPrefEdits = true;
              },
            ),
            if (_prefsFeedbackMessage != null) ...<Widget>[
              const SizedBox(height: 12),
              _buildFeedbackBanner(
                theme: theme,
                message: _prefsFeedbackMessage!,
                isError: false,
              ),
            ],
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _handleSaveTextPreferences,
              icon: const Icon(Icons.save_outlined, size: 18),
              label: const Text('Guardar preferencias'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDataAndPrivacyCard(BuildContext context, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.lirmiCardDecoration(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppTheme.softVioletAccent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.shield_outlined,
                  color: AppTheme.primary,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Respaldo e Importacion CSV (Ley N° 19.628)',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Importa o exporta expedientes de tu establecimiento en formato CSV o TSV.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _csvInputController,
            minLines: 4,
            maxLines: 8,
            decoration: const InputDecoration(
              labelText: 'Pega aqui las filas CSV o TSV',
              hintText:
                  'codigo,iniciales,curso,colegio,perfil,estado,docente,guardian_email,guardian_name,situacion...',
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              ElevatedButton.icon(
                onPressed: _handleImportCsv,
                icon: const Icon(Icons.upload_file, size: 18),
                label: const Text('Importar al registro'),
              ),
              OutlinedButton.icon(
                onPressed: _fillSampleSheetTemplate,
                icon: const Icon(Icons.table_chart_outlined, size: 18),
                label: const Text('Cargar plantilla CSV'),
              ),
              OutlinedButton.icon(
                onPressed: _handleExportCsv,
                icon: const Icon(Icons.copy_all_outlined, size: 18),
                label: const Text('Copiar respaldo CSV'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFeedbackBanner({
    required ThemeData theme,
    required String message,
    required bool isError,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isError ? AppTheme.errorBg : AppTheme.softViolet,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isError
              ? AppTheme.errorText.withValues(alpha: 0.22)
              : AppTheme.primary.withValues(alpha: 0.16),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            isError ? Icons.error_outline : Icons.info_outline,
            color: isError ? AppTheme.errorText : AppTheme.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: isError ? AppTheme.errorText : AppTheme.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime value) => formatDateTimeCl(value);
}
