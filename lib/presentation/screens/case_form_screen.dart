import 'package:flutter/material.dart';
import 'package:equiaprende/core/constants/legal_protocols.dart';
import 'package:equiaprende/core/theme/app_theme.dart';
import 'package:equiaprende/domain/models/inclusion_profile.dart';
import 'package:equiaprende/domain/models/student_case.dart';
import 'package:equiaprende/presentation/controllers/equiaprende_controller.dart';

class CaseFormScreen extends StatefulWidget {
  const CaseFormScreen({
    super.key,
    required this.controller,
    this.existingCase,
  });

  final EquiAprendeController controller;
  final StudentCase? existingCase;

  @override
  State<CaseFormScreen> createState() => _CaseFormScreenState();
}

class _CaseFormScreenState extends State<CaseFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _caseCodeController;
  late final TextEditingController _initialsController;
  late final TextEditingController _gradeController;
  late final TextEditingController _teacherController;
  late final TextEditingController _guardianEmailController;
  late final TextEditingController _guardianNameController;
  late final TextEditingController _situationController;

  late InclusionProfileType _selectedProfile;
  late CaseStatus _selectedStatus;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingCase;
    final prefs = widget.controller.preferences;
    final user = widget.controller.currentUser;
    final schoolPrefix = widget.controller.activeSchoolCode;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final suffix = (nowMs % 10000).toString().padLeft(4, '0');
    final defaultCode = '$schoolPrefix-$suffix';

    _caseCodeController = TextEditingController(
      text: existing?.caseCode ?? defaultCode,
    );
    _initialsController = TextEditingController(
      text: existing?.studentInitials ?? '',
    );
    _gradeController = TextEditingController(
      text: existing?.gradeLevel ?? '',
    );
    _teacherController = TextEditingController(
      text: existing?.teacherName ??
          (user != null && user.displayName.trim().isNotEmpty
              ? user.displayName
              : prefs.defaultTeacherName),
    );
    _guardianEmailController = TextEditingController(
      text: existing?.guardianEmail ?? '',
    );
    _guardianNameController = TextEditingController(
      text: existing?.guardianName ?? '',
    );
    _situationController = TextEditingController(
      text: existing?.initialSituation ?? '',
    );

    _selectedProfile = existing?.profileType ?? InclusionProfileType.migrante;
    _selectedStatus = existing?.status ?? CaseStatus.abierto;
  }

  @override
  void dispose() {
    _caseCodeController.dispose();
    _initialsController.dispose();
    _gradeController.dispose();
    _teacherController.dispose();
    _guardianEmailController.dispose();
    _guardianNameController.dispose();
    _situationController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final now = DateTime.now();
      final existing = widget.existingCase;
      final schoolCode = widget.controller.activeSchoolCode;
      final schoolName = widget.controller.activeSchoolName;

      if (existing == null) {
        final newCase = StudentCase(
          caseCode: _caseCodeController.text.trim(),
          studentInitials: _initialsController.text.trim(),
          gradeLevel: _gradeController.text.trim(),
          schoolCode: schoolCode,
          schoolName: schoolName,
          profileType: _selectedProfile,
          status: _selectedStatus,
          initialSituation: _situationController.text.trim(),
          teacherName: _teacherController.text.trim(),
          guardianEmail: _guardianEmailController.text.trim().toLowerCase(),
          guardianName: _guardianNameController.text.trim(),
          createdAt: now,
          updatedAt: now,
          isDemoData: false,
        );
        await widget.controller.createCase(newCase);
      } else {
        final updated = existing.copyWith(
          caseCode: _caseCodeController.text.trim(),
          studentInitials: _initialsController.text.trim(),
          gradeLevel: _gradeController.text.trim(),
          schoolCode: schoolCode,
          schoolName: schoolName,
          profileType: _selectedProfile,
          status: _selectedStatus,
          initialSituation: _situationController.text.trim(),
          teacherName: _teacherController.text.trim(),
          guardianEmail: _guardianEmailController.text.trim().toLowerCase(),
          guardianName: _guardianNameController.text.trim(),
          updatedAt: now,
          syncStatus: 'pending',
        );
        await widget.controller.updateCase(updated);
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo guardar el caso: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = widget.existingCase != null;
    final selectedProtocol = LegalProtocolsCatalog.byType(_selectedProfile);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEditing
              ? 'Editar expediente ${widget.existingCase!.caseCode}'
              : 'Registrar nuevo caso de inclusion',
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 32 + bottomInset),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _buildPrivacyNotice(theme),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: AppTheme.lirmiCardDecoration(radius: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            '1. Identificacion del perfil de inclusion',
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 10),
                          _buildProfileSelector(theme),
                          const SizedBox(height: 12),
                          _buildProtocolPreview(theme, selectedProtocol),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: AppTheme.lirmiCardDecoration(radius: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            '2. Antecedentes protegidos del caso',
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.softViolet,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: <Widget>[
                                const Icon(
                                  Icons.apartment_rounded,
                                  size: 18,
                                  color: AppTheme.primary,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Colegio asignado: ${widget.controller.activeSchoolName} (${widget.controller.activeSchoolCode})',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: AppTheme.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          _buildResponsiveFieldPair(
                            first: TextFormField(
                              key: const Key('case_code_field'),
                              controller: _caseCodeController,
                              decoration: const InputDecoration(
                                labelText: 'Folio o codigo interno del caso *',
                                hintText: 'Ej: CPA-2026-2B-08',
                              ),
                              validator: (String? value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Ingresa un codigo unico para el caso.';
                                }
                                return null;
                              },
                            ),
                            second: TextFormField(
                              key: const Key('student_initials_field'),
                              controller: _initialsController,
                              decoration: const InputDecoration(
                                labelText: 'Iniciales del estudiante *',
                                hintText: 'Ej: M.R.V. (no ingreses RUN)',
                              ),
                              validator: (String? value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Ingresa las iniciales del estudiante.';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildResponsiveFieldPair(
                            first: TextFormField(
                              key: const Key('grade_level_field'),
                              controller: _gradeController,
                              decoration: const InputDecoration(
                                labelText: 'Curso o nivel educativo *',
                                hintText: 'Ej: 6° Basico A',
                              ),
                              validator: (String? value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Indica el curso del estudiante.';
                                }
                                return null;
                              },
                            ),
                            second: TextFormField(
                              key: const Key('teacher_name_field'),
                              controller: _teacherController,
                              decoration: const InputDecoration(
                                labelText: 'Docente o profesional que registra *',
                                hintText: 'Nombre o cargo (Ej: Profesor Jefe)',
                              ),
                              validator: (String? value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Indica el profesional responsable.';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<CaseStatus>(
                            initialValue: _selectedStatus,
                            decoration: const InputDecoration(
                              labelText: 'Estado inicial del caso',
                            ),
                            items: CaseStatus.values.map((CaseStatus status) {
                              return DropdownMenuItem<CaseStatus>(
                                value: status,
                                child: Text(status.label),
                              );
                            }).toList(),
                            onChanged: (CaseStatus? value) {
                              if (value != null) {
                                setState(() {
                                  _selectedStatus = value;
                                });
                              }
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            key: const Key('initial_situation_field'),
                            controller: _situationController,
                            minLines: 3,
                            maxLines: 6,
                            decoration: const InputDecoration(
                              labelText: 'Situacion observada en aula *',
                              hintText:
                                  'Describe las barreras pedagogicas, de convivencia o socioeconomicas detectadas...',
                            ),
                            validator: (String? value) {
                              if (value == null || value.trim().length < 10) {
                                return 'Describe la situacion inicial (minimo 10 caracteres).';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: AppTheme.lirmiCardDecoration(radius: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            '3. Vinculacion con Apoderado (Panel Familiar)',
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Asocia el correo del padre, madre o apoderado para que consulte los informes publicados desde su telefono.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          _buildResponsiveFieldPair(
                            first: TextFormField(
                              key: const Key('guardian_email_field'),
                              controller: _guardianEmailController,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                labelText: 'Correo del apoderado (opcional)',
                                hintText: 'Ej: familia@correo.cl',
                                prefixIcon: Icon(Icons.alternate_email_rounded),
                              ),
                              validator: (String? value) {
                                final trimmed = (value ?? '').trim();
                                if (trimmed.isEmpty) return null;
                                if (!trimmed.contains('@') ||
                                    trimmed.startsWith('@') ||
                                    trimmed.endsWith('@')) {
                                  return 'Ingresa un correo valido (ej: familia@correo.cl).';
                                }
                                return null;
                              },
                            ),
                            second: TextFormField(
                              key: const Key('guardian_name_field'),
                              controller: _guardianNameController,
                              decoration: const InputDecoration(
                                labelText: 'Nombre del apoderado (opcional)',
                                hintText: 'Ej: Roberto Rojas',
                                prefixIcon: Icon(Icons.family_restroom_outlined),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Wrap(
                            alignment: WrapAlignment.end,
                            spacing: 12,
                            runSpacing: 12,
                            children: <Widget>[
                              OutlinedButton(
                                onPressed: _isSaving
                                    ? null
                                    : () => Navigator.of(context).pop(false),
                                child: const Text('Cancelar'),
                              ),
                              ElevatedButton.icon(
                                key: const Key('save_case_button'),
                                onPressed: _isSaving ? null : _submitForm,
                                icon: const Icon(Icons.save_outlined, size: 18),
                                label: Text(
                                  _isSaving
                                      ? 'Guardando caso...'
                                      : (isEditing
                                          ? 'Guardar cambios'
                                          : 'Activar ruta y guardar caso'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResponsiveFieldPair({
    required Widget first,
    required Widget second,
  }) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final stackVertically = constraints.maxWidth < 520 ||
            MediaQuery.textScalerOf(context).scale(16) > 22;
        if (stackVertically) {
          return Column(
            children: <Widget>[
              first,
              const SizedBox(height: 16),
              second,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(child: first),
            const SizedBox(width: 12),
            Expanded(child: second),
          ],
        );
      },
    );
  }

  Widget _buildPrivacyNotice(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.softViolet,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppTheme.primary.withValues(alpha: 0.14),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppTheme.softVioletAccent,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.lock_outline,
              color: AppTheme.primary,
              size: 17,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Ley N° 19.628: ingresa solo iniciales o codigo interno (sin RUN).',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileSelector(ThemeData theme) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: LegalProtocolsCatalog.allProtocols.map(
        (InclusionProfileProtocol protocol) {
          final isSelected = protocol.type == _selectedProfile;
          final chipPalette = AppTheme.categoryPalette(protocol.type);
          return Material(
            color: isSelected ? AppTheme.primary : AppTheme.surface,
            borderRadius: BorderRadius.circular(9999),
            child: InkWell(
              borderRadius: BorderRadius.circular(9999),
              onTap: () {
                setState(() {
                  _selectedProfile = protocol.type;
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(9999),
                  border: Border.all(
                    color: isSelected ? AppTheme.primary : AppTheme.hairline,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      protocol.icon,
                      size: 16,
                      color: isSelected ? Colors.white : chipPalette.labelColor,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      protocol.shortLabel,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color:
                            isSelected ? Colors.white : AppTheme.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ).toList(),
    );
  }

  Widget _buildProtocolPreview(
    ThemeData theme,
    InclusionProfileProtocol protocol,
  ) {
    final palette = AppTheme.categoryPalette(protocol.type);
    final enableAnimations =
        widget.controller.enableAnimations &&
        !MediaQuery.disableAnimationsOf(context);
    return AnimatedSwitcher(
      duration: Duration(milliseconds: enableAnimations ? 200 : 0),
      child: Container(
        key: ValueKey<InclusionProfileType>(protocol.type),
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: palette.pastelBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: palette.squircleColor.withValues(alpha: 0.18),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: palette.squircleColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                protocol.icon,
                color: Colors.white,
                size: 19,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    protocol.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: palette.labelColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    protocol.classroomIndicators,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
