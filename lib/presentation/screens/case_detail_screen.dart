import 'package:flutter/material.dart';
import 'package:equiaprende/core/constants/legal_protocols.dart';
import 'package:equiaprende/core/theme/app_theme.dart';
import 'package:equiaprende/core/utils/date_formatters.dart';
import 'package:equiaprende/domain/models/action_step_progress.dart';
import 'package:equiaprende/domain/models/case_followup.dart';
import 'package:equiaprende/domain/models/guardian_appointment.dart';
import 'package:equiaprende/domain/models/guardian_report.dart';
import 'package:equiaprende/domain/models/inclusion_profile.dart';
import 'package:equiaprende/domain/models/student_case.dart';
import 'package:equiaprende/presentation/controllers/equiaprende_controller.dart';
import 'package:equiaprende/presentation/screens/case_form_screen.dart';
import 'package:equiaprende/presentation/widgets/profile_badge.dart';
import 'package:equiaprende/presentation/widgets/state_views.dart';

class CaseDetailScreen extends StatefulWidget {
  const CaseDetailScreen({
    super.key,
    required this.controller,
    required this.caseId,
  });

  final EquiAprendeController controller;
  final int caseId;

  @override
  State<CaseDetailScreen> createState() => _CaseDetailScreenState();
}

class _CaseDetailScreenState extends State<CaseDetailScreen> {
  StudentCase? _studentCase;
  List<ActionStepProgress> _stepsProgress = const <ActionStepProgress>[];
  List<CaseFollowup> _followups = const <CaseFollowup>[];
  List<GuardianReport> _reports = const <GuardianReport>[];
  List<GuardianAppointment> _appointments = const <GuardianAppointment>[];
  bool _isLoading = true;
  bool _isPublishingReport = false;
  bool _isSchedulingAppt = false;
  String? _error;

  final TextEditingController _followupNoteController = TextEditingController();
  final TextEditingController _followupAuthorController =
      TextEditingController();

  final TextEditingController _reportTitleController = TextEditingController();
  final TextEditingController _reportSummaryController =
      TextEditingController();
  final TextEditingController _reportHomeController = TextEditingController();

  final TextEditingController _apptTeacherController = TextEditingController();
  final TextEditingController _apptSummaryController = TextEditingController();
  final TextEditingController _apptInfoController = TextEditingController();

  DateTime _apptDateTime = DateTime.now()
      .add(const Duration(days: 2))
      .copyWith(hour: 15, minute: 30, second: 0, millisecond: 0, microsecond: 0);

  CaseStatus _followupStatus = CaseStatus.enSeguimiento;
  CaseStatus _reportStatus = CaseStatus.enSeguimiento;

  @override
  void initState() {
    super.initState();
    _loadCaseDetails();
  }

  @override
  void dispose() {
    _followupNoteController.dispose();
    _followupAuthorController.dispose();
    _reportTitleController.dispose();
    _reportSummaryController.dispose();
    _reportHomeController.dispose();
    _apptTeacherController.dispose();
    _apptSummaryController.dispose();
    _apptInfoController.dispose();
    super.dispose();
  }

  Future<void> _loadCaseDetails() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final fetchedCase = await widget.controller.getCaseById(widget.caseId);
      if (!mounted) return;
      if (fetchedCase == null) {
        setState(() {
          _error = 'Este expediente ya no esta disponible.';
          _isLoading = false;
        });
        return;
      }

      final steps = await widget.controller.getStepsForCase(widget.caseId);
      if (!mounted) return;
      final followups =
          await widget.controller.getFollowupsForCase(widget.caseId);
      if (!mounted) return;
      final reports = await widget.controller.getReportsForCase(widget.caseId);
      if (!mounted) return;
      final appointments =
          await widget.controller.getAppointmentsForCase(widget.caseId);
      if (!mounted) return;

      final defaultAuthor =
          widget.controller.currentUser?.displayName ?? fetchedCase.teacherName;
      if (_followupAuthorController.text.isEmpty) {
        _followupAuthorController.text = fetchedCase.teacherName;
      }
      if (_apptTeacherController.text.isEmpty) {
        _apptTeacherController.text = defaultAuthor;
      }

      setState(() {
        _studentCase = fetchedCase;
        _stepsProgress = steps;
        _followups = followups;
        _reports = reports;
        _appointments = appointments;
        _followupStatus = fetchedCase.status;
        _reportStatus = fetchedCase.status;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudo cargar el detalle del caso: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _handleStepToggle(
    ProtocolStepDefinition definition,
    bool newValue,
  ) async {
    final currentCase = _studentCase;
    if (currentCase == null || currentCase.id == null) return;

    try {
      await widget.controller.toggleProtocolStep(
        caseId: currentCase.id!,
        stepNumber: definition.stepNumber,
        isCompleted: newValue,
        responsibleAuthor: currentCase.teacherName,
        stepTitle: definition.title,
      );
      if (!mounted) return;
      await _loadCaseDetails();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo actualizar el avance del paso: $e'),
        ),
      );
    }
  }

  Future<void> _handleAddFollowup() async {
    final currentCase = _studentCase;
    if (currentCase == null || currentCase.id == null) return;

    final note = _followupNoteController.text.trim();
    final author = _followupAuthorController.text.trim();
    if (note.isEmpty || author.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Completa la observacion de seguimiento y el profesional responsable.',
          ),
        ),
      );
      return;
    }

    try {
      await widget.controller.addFollowupEntry(
        caseId: currentCase.id!,
        actionTaken: note,
        responsibleAuthor: author,
        newStatus: _followupStatus,
      );
      if (!mounted) return;
      _followupNoteController.clear();
      await _loadCaseDetails();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo guardar el seguimiento: $e'),
        ),
      );
    }
  }

  Future<void> _handlePublishReport() async {
    final currentCase = _studentCase;
    if (currentCase == null || currentCase.id == null) return;

    final title = _reportTitleController.text.trim();
    final summary = _reportSummaryController.text.trim();
    final home = _reportHomeController.text.trim();

    if (title.isEmpty || summary.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Ingresa un titulo y un resumen claro (minimo 10 caracteres) para el apoderado.',
          ),
        ),
      );
      return;
    }

    setState(() {
      _isPublishingReport = true;
    });

    try {
      final teacherName = widget.controller.currentUser?.displayName ??
          currentCase.teacherName;
      await widget.controller.publishGuardianReport(
        caseId: currentCase.id!,
        title: title,
        summary: summary,
        homeRecommendations: home,
        teacherName: teacherName,
        caseStatus: _reportStatus,
      );
      if (!mounted) return;
      _reportTitleController.clear();
      _reportSummaryController.clear();
      _reportHomeController.clear();
      await _loadCaseDetails();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Informe publicado y notificacion enviada al apoderado.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo publicar el informe: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isPublishingReport = false;
        });
      }
    }
  }

  Future<void> _pickAppointmentDateTime() async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _apptDateTime.isBefore(now) ? now : _apptDateTime,
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_apptDateTime),
    );
    if (pickedTime == null || !mounted) return;

    setState(() {
      _apptDateTime = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  Future<void> _handleScheduleAppointment() async {
    final currentCase = _studentCase;
    if (currentCase == null || currentCase.id == null) return;

    final teacher = _apptTeacherController.text.trim();
    final summary = _apptSummaryController.text.trim();
    final info = _apptInfoController.text.trim();

    if (teacher.isEmpty || summary.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Completa el nombre del profesor y el resumen de lo que se hara en la sesion.',
          ),
        ),
      );
      return;
    }

    setState(() {
      _isSchedulingAppt = true;
    });

    try {
      await widget.controller.scheduleGuardianAppointment(
        caseId: currentCase.id!,
        scheduledAt: _apptDateTime,
        teacherName: teacher,
        sessionSummary: summary,
        relevantInfo: info,
      );
      if (!mounted) return;
      _apptSummaryController.clear();
      _apptInfoController.clear();
      await _loadCaseDetails();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Cita agregada al calendario y notificacion enviada al apoderado.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo agendar la cita: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSchedulingAppt = false;
        });
      }
    }
  }

  Future<void> _confirmDeleteCase() async {
    final currentCase = _studentCase;
    if (currentCase == null || currentCase.id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Eliminar expediente (Ley N° 19.628)'),
          content: Text(
            '¿Confirmas la eliminacion permanente del caso ${currentCase.caseCode} (${currentCase.studentInitials}), sus informes, citas y bitacora?',
          ),
          actions: <Widget>[
            OutlinedButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Eliminar definitivamente'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;
    try {
      await widget.controller.deleteCase(currentCase.id!, currentCase.caseCode);
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo eliminar el expediente: $e'),
        ),
      );
    }
  }

  Future<void> _openEditCase() async {
    final currentCase = _studentCase;
    if (currentCase == null) return;

    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (BuildContext context) => CaseFormScreen(
          controller: widget.controller,
          existingCase: currentCase,
        ),
      ),
    );
    if (updated == true && mounted) {
      await _loadCaseDetails();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Cargando expediente...')),
        body: const LoadingStateView(
          message: 'Cargando ruta de accion, informes, citas y bitacora...',
        ),
      );
    }

    if (_error != null || _studentCase == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detalle del expediente')),
        body: ErrorStateView(
          cause: _error ?? 'Expediente no encontrado.',
          nextActionHint: 'Regresa al listado de casos o intenta nuevamente.',
          onRetry: _loadCaseDetails,
        ),
      );
    }

    final currentCase = _studentCase!;
    final protocol = LegalProtocolsCatalog.byType(currentCase.profileType);
    final scrollableTabs = MediaQuery.sizeOf(context).width < 620;

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'Caso ${currentCase.caseCode} (${currentCase.studentInitials})',
          ),
          actions: <Widget>[
            if (widget.controller.isDocente) ...<Widget>[
              IconButton(
                tooltip: 'Editar caso o vincular apoderado',
                onPressed: _openEditCase,
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Eliminar caso bajo Ley 19.628',
                onPressed: _confirmDeleteCase,
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ],
          bottom: TabBar(
            isScrollable: scrollableTabs,
            tabAlignment:
                scrollableTabs ? TabAlignment.start : TabAlignment.fill,
            tabs: <Widget>[
              const Tab(
                icon: Icon(Icons.checklist_rtl),
                text: 'Ruta',
              ),
              Tab(
                icon: const Icon(Icons.family_restroom_outlined),
                text: 'Informes (${_reports.length})',
              ),
              Tab(
                icon: const Icon(Icons.calendar_month_outlined),
                text: 'Citas (${_appointments.length})',
              ),
              const Tab(
                icon: Icon(Icons.gavel_outlined),
                text: 'DUA y Leyes',
              ),
              const Tab(
                icon: Icon(Icons.history_edu_outlined),
                text: 'Bitacora',
              ),
            ],
          ),
        ),
        body: SafeArea(
          child: TabBarView(
            children: <Widget>[
              _buildActionRouteTab(context, currentCase, protocol),
              _buildGuardianReportsTab(context, currentCase),
              _buildAppointmentsTab(context, currentCase),
              _buildDuaAndLegalTab(context, protocol),
              _buildBitacoraTab(context, currentCase),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGuardianLinkBanner(
    BuildContext context,
    StudentCase currentCase,
  ) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: currentCase.hasLinkedGuardian
            ? AppTheme.mintBg
            : const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: currentCase.hasLinkedGuardian
              ? AppTheme.secondary.withValues(alpha: 0.25)
              : const Color(0xFF92400E).withValues(alpha: 0.22),
        ),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                currentCase.hasLinkedGuardian
                    ? Icons.notifications_active_outlined
                    : Icons.person_add_alt_1_outlined,
                size: 19,
                color: currentCase.hasLinkedGuardian
                    ? AppTheme.secondary
                    : const Color(0xFF92400E),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  currentCase.hasLinkedGuardian
                      ? 'Se notificara a: ${currentCase.guardianEmail}'
                      : 'Vincula el correo del apoderado para enviarle avisos automaticos.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: currentCase.hasLinkedGuardian
                        ? AppTheme.secondary
                        : const Color(0xFF92400E),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          OutlinedButton.icon(
            onPressed: _openEditCase,
            icon: const Icon(Icons.edit_outlined, size: 16),
            label: Text(
              currentCase.hasLinkedGuardian
                  ? 'Cambiar correo'
                  : 'Vincular apoderado',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionRouteTab(
    BuildContext context,
    StudentCase currentCase,
    InclusionProfileProtocol protocol,
  ) {
    final theme = Theme.of(context);
    final enableAnimations =
        widget.controller.enableAnimations &&
        !MediaQuery.disableAnimationsOf(context);
    final completedMap = <int, ActionStepProgress>{
      for (final s in _stepsProgress) s.stepNumber: s,
    };

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(18),
                decoration: AppTheme.lirmiCardDecoration(radius: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        ProfileBadge(profileType: currentCase.profileType),
                        StatusBadge(status: currentCase.status),
                        ReportStatusBadge(
                          hasReport: _reports.isNotEmpty,
                          reportsCount: _reports.length,
                        ),
                        if (currentCase.isDemoData) _buildExampleBadge(context),
                        _buildCloudBackupBadge(context, currentCase),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${currentCase.gradeLevel} · ${currentCase.schoolName}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      currentCase.initialSituation,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Responsable: ${currentCase.teacherName}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppTheme.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (currentCase.hasLinkedGuardian) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        'Apoderado vinculado: ${currentCase.guardianName.isNotEmpty ? "${currentCase.guardianName} · " : ""}${currentCase.guardianEmail}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppTheme.secondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(
                        begin: 0,
                        end: currentCase.protocolProgressRatio,
                      ),
                      duration: Duration(
                        milliseconds: enableAnimations ? 320 : 0,
                      ),
                      curve: Curves.easeOutCubic,
                      builder: (
                        BuildContext context,
                        double animatedValue,
                        Widget? _,
                      ) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              '${currentCase.completedStepsCount}/${currentCase.totalStepsCount} pasos completados',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppTheme.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 7),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(9999),
                              child: LinearProgressIndicator(
                                value: animatedValue.clamp(0.0, 1.0),
                                minHeight: 7,
                                backgroundColor: AppTheme.softViolet,
                                color: AppTheme.primary,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Pasos del protocolo (${currentCase.completedStepsCount}/${currentCase.totalStepsCount})',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              ...protocol.steps.map((ProtocolStepDefinition step) {
                final progress = completedMap[step.stepNumber];
                final isDone = progress?.isCompleted ?? false;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    decoration: AppTheme.lirmiCardDecoration(
                      color: isDone ? AppTheme.softViolet : AppTheme.surface,
                      borderColor: isDone
                          ? AppTheme.primary.withValues(alpha: 0.22)
                          : AppTheme.hairline,
                      withShadow: !isDone,
                      radius: 16,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Material(
                      color: Colors.transparent,
                      child: CheckboxListTile(
                        value: isDone,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        checkboxShape: const CircleBorder(),
                        activeColor: AppTheme.primary,
                        onChanged: (bool? val) {
                          if (val != null) {
                            _handleStepToggle(step, val);
                          }
                        },
                        title: Text(
                          'Paso ${step.stepNumber}: ${step.title}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.w700,
                            decoration:
                                isDone ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                '${step.responsibleRole} · ${step.slaFrame}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppTheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                step.description,
                                maxLines: isDone ? 1 : 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGuardianReportsTab(
    BuildContext context,
    StudentCase currentCase,
  ) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 32 + bottomInset),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _buildGuardianLinkBanner(context, currentCase),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: AppTheme.lirmiCardDecoration(radius: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Subir nuevo informe para el apoderado',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Al publicar, el apoderado recibe una notificacion inmediata con lo que se subio.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      key: const Key('report_title_field'),
                      controller: _reportTitleController,
                      decoration: const InputDecoration(
                        labelText: 'Titulo del informe *',
                        hintText: 'Ej: Avance primer mes de apoyos DUA',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('report_summary_field'),
                      controller: _reportSummaryController,
                      minLines: 3,
                      maxLines: 5,
                      decoration: const InputDecoration(
                        labelText: 'Resumen pedagogico para la familia *',
                        hintText:
                            'Describe en lenguaje claro los avances observados y los apoyos aplicados en aula...',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('report_home_field'),
                      controller: _reportHomeController,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText:
                            'Sugerencias de acompanamiento en casa (opcional)',
                        hintText:
                            'Ej: Lectura compartida 15 minutos diarios y revision de agenda visual...',
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<CaseStatus>(
                      initialValue: _reportStatus,
                      decoration: const InputDecoration(
                        labelText: 'Estado actual del seguimiento',
                      ),
                      items: CaseStatus.values.map((CaseStatus s) {
                        return DropdownMenuItem<CaseStatus>(
                          value: s,
                          child: Text(s.label),
                        );
                      }).toList(),
                      onChanged: (CaseStatus? val) {
                        if (val != null) {
                          setState(() {
                            _reportStatus = val;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton.icon(
                        key: const Key('publish_report_button'),
                        onPressed:
                            _isPublishingReport ? null : _handlePublishReport,
                        icon: _isPublishingReport
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.send_rounded, size: 18),
                        label: Text(
                          _isPublishingReport
                              ? 'Subiendo informe...'
                              : 'Publicar informe al apoderado',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Informes enviados al apoderado (${_reports.length})',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              if (_reports.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: AppTheme.lirmiCardDecoration(radius: 16),
                  child: Text(
                    'Todavia no se han publicado informes para el apoderado en este caso.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textMuted,
                    ),
                  ),
                )
              else
                ..._reports.map((GuardianReport r) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: AppTheme.lirmiCardDecoration(radius: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              StatusBadge(status: r.caseStatus),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: r.isReadByGuardian
                                      ? AppTheme.mintBg
                                      : const Color(0xFFFFF7ED),
                                  borderRadius: BorderRadius.circular(9999),
                                ),
                                child: Text(
                                  r.isReadByGuardian
                                      ? 'Leido por apoderado (${_formatTimestamp(r.guardianReadAt!)})'
                                      : 'Pendiente de lectura por apoderado',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: 12,
                                    color: r.isReadByGuardian
                                        ? AppTheme.secondary
                                        : const Color(0xFF92400E),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            r.title,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${r.teacherName} · ${_formatTimestamp(r.publishedAt)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppTheme.textMuted,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            r.summary,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          if (r.homeRecommendations.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 8),
                            Text(
                              'Apoyo en casa: ${r.homeRecommendations}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppTheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppointmentsTab(
    BuildContext context,
    StudentCase currentCase,
  ) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 32 + bottomInset),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _buildGuardianLinkBanner(context, currentCase),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: AppTheme.lirmiCardDecoration(radius: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Agendar proxima cita para el calendario del apoderado',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'La cita aparecera en el calendario del apoderado y le enviara una notificacion inmediata.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      key: const Key('appt_pick_datetime_button'),
                      onPressed: _pickAppointmentDateTime,
                      icon: const Icon(Icons.event_available_outlined, size: 18),
                      label: Text(
                        'Fecha y hora: ${_formatTimestamp(_apptDateTime)} (cambiar)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('appt_teacher_field'),
                      controller: _apptTeacherController,
                      decoration: const InputDecoration(
                        labelText: 'Nombre del profesor o especialista *',
                        hintText: 'Ej: Prof. Carolina Rojas (Educadora PIE)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('appt_summary_field'),
                      controller: _apptSummaryController,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Resumen de que se hara en la sesion *',
                        hintText:
                            'Ej: Revision de avances del Plan de Apoyo Individual y acuerdos evaluativos...',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('appt_info_field'),
                      controller: _apptInfoController,
                      minLines: 2,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText:
                            'Informacion relevante (sala, modalidad o documentos)',
                        hintText:
                            'Ej: Sala PIE 2, modalidad presencial. Traer cuaderno de lenguaje.',
                      ),
                    ),
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton.icon(
                        key: const Key('schedule_appointment_button'),
                        onPressed: _isSchedulingAppt
                            ? null
                            : _handleScheduleAppointment,
                        icon: _isSchedulingAppt
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.calendar_month_rounded,
                                size: 18,
                              ),
                        label: Text(
                          _isSchedulingAppt
                              ? 'Agendando...'
                              : 'Agendar cita y notificar',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Citas en el calendario (${_appointments.length})',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              if (_appointments.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: AppTheme.lirmiCardDecoration(radius: 16),
                  child: Text(
                    'Aun no hay citas agendadas para este expediente.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textMuted,
                    ),
                  ),
                )
              else
                ..._appointments.map((GuardianAppointment appt) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: AppTheme.lirmiCardDecoration(radius: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.softViolet,
                                  borderRadius: BorderRadius.circular(9999),
                                ),
                                child: Text(
                                  appt.status.label,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: 12,
                                    color: AppTheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: appt.isConfirmedByGuardian
                                      ? AppTheme.mintBg
                                      : const Color(0xFFFFF7ED),
                                  borderRadius: BorderRadius.circular(9999),
                                ),
                                child: Text(
                                  appt.isConfirmedByGuardian
                                      ? 'Confirmada por apoderado (${_formatTimestamp(appt.guardianConfirmedAt!)})'
                                      : 'Pendiente de confirmacion familiar',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: 12,
                                    color: appt.isConfirmedByGuardian
                                        ? AppTheme.secondary
                                        : const Color(0xFF92400E),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Fecha: ${_formatTimestamp(appt.scheduledAt)}',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Profesor(a): ${appt.teacherName}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppTheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            appt.sessionSummary,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          if (appt.relevantInfo.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 8),
                            Text(
                              'Info relevante: ${appt.relevantInfo}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppTheme.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          if (appt.status == AppointmentStatus.programada) ...<Widget>[
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: <Widget>[
                                OutlinedButton.icon(
                                  onPressed: () async {
                                    await widget.controller
                                        .updateGuardianAppointmentStatus(
                                      remoteId: appt.remoteId,
                                      status: AppointmentStatus.realizada,
                                    );
                                    if (mounted) await _loadCaseDetails();
                                  },
                                  icon: const Icon(
                                    Icons.check_circle_outline,
                                    size: 16,
                                  ),
                                  label: const Text('Marcar realizada'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () async {
                                    await widget.controller
                                        .updateGuardianAppointmentStatus(
                                      remoteId: appt.remoteId,
                                      status: AppointmentStatus.cancelada,
                                    );
                                    if (mounted) await _loadCaseDetails();
                                  },
                                  icon: const Icon(
                                    Icons.cancel_outlined,
                                    size: 16,
                                  ),
                                  label: const Text('Cancelar cita'),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDuaAndLegalTab(
    BuildContext context,
    InclusionProfileProtocol protocol,
  ) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Recomendaciones practicas en aula (DUA)',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              ...protocol.duaRecommendations.map((DuaRecommendation dua) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: AppTheme.lirmiCardDecoration(radius: 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppTheme.softVioletAccent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.lightbulb_outline_rounded,
                            size: 18,
                            color: AppTheme.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                dua.principleTitle,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: AppTheme.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                dua.classroomAction,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 18),
              Text(
                'Marco legal chileno que ampara el procedimiento',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              ...protocol.legalReferences.map((LegalReference ref) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: AppTheme.lirmiCardDecoration(radius: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Container(
                              width: 34,
                              height: 34,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: AppTheme.softBlueChip,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.gavel_outlined,
                                size: 18,
                                color: Color(0xFF1D4ED8),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    ref.normName,
                                    style:
                                        theme.textTheme.titleMedium?.copyWith(
                                      color: AppTheme.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.softViolet,
                                      borderRadius: BorderRadius.circular(9999),
                                    ),
                                    child: Text(
                                      ref.articleOrScope,
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color: AppTheme.primary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          ref.practicalSummary,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBitacoraTab(BuildContext context, StudentCase currentCase) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 32 + bottomInset),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(18),
                decoration: AppTheme.lirmiCardDecoration(radius: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Nuevo registro interno en bitacora PIE',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _followupNoteController,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Accion realizada o acuerdo interno *',
                        hintText:
                            'Ej: Coordinacion con equipo PIE para adecuacion de evaluacion...',
                      ),
                    ),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (BuildContext context, BoxConstraints box) {
                        final authorField = TextField(
                          controller: _followupAuthorController,
                          decoration: const InputDecoration(
                            labelText: 'Profesional que registra *',
                            hintText: 'Nombre o rol',
                          ),
                        );
                        final statusField = DropdownButtonFormField<CaseStatus>(
                          initialValue: _followupStatus,
                          decoration: const InputDecoration(
                            labelText: 'Actualizar estado a',
                          ),
                          items: CaseStatus.values.map((CaseStatus s) {
                            return DropdownMenuItem<CaseStatus>(
                              value: s,
                              child: Text(s.label),
                            );
                          }).toList(),
                          onChanged: (CaseStatus? val) {
                            if (val != null) {
                              setState(() {
                                _followupStatus = val;
                              });
                            }
                          },
                        );

                        final stack = box.maxWidth < 520 ||
                            MediaQuery.textScalerOf(context).scale(16) > 22;
                        if (stack) {
                          return Column(
                            children: <Widget>[
                              authorField,
                              const SizedBox(height: 12),
                              statusField,
                            ],
                          );
                        }
                        return Row(
                          children: <Widget>[
                            Expanded(child: authorField),
                            const SizedBox(width: 12),
                            Expanded(child: statusField),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton.icon(
                        onPressed: _handleAddFollowup,
                        icon: const Icon(Icons.add_comment_outlined, size: 18),
                        label: const Text('Guardar en bitacora'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Historial cronologico interno (${_followups.length} eventos)',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              if (_followups.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: AppTheme.lirmiCardDecoration(radius: 16),
                  child: Text(
                    'Aun no existen entradas en la bitacora.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textMuted,
                    ),
                  ),
                )
              else
                ..._followups.map((CaseFollowup entry) {
                  final dateStr = _formatTimestamp(entry.loggedAt);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: AppTheme.lirmiCardDecoration(radius: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.softViolet,
                                  borderRadius: BorderRadius.circular(9999),
                                ),
                                child: Text(
                                  '${entry.responsibleAuthor} | $dateStr',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: AppTheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              StatusBadge(status: entry.resultingStatus),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            entry.actionTaken,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExampleBadge(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: 'Caso de ejemplo',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppTheme.softViolet,
          borderRadius: BorderRadius.circular(9999),
        ),
        child: Text(
          'Ejemplo',
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: 12,
            color: AppTheme.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _buildCloudBackupBadge(
    BuildContext context,
    StudentCase currentCase,
  ) {
    final theme = Theme.of(context);
    final syncStatus = currentCase.syncStatus;

    final Color textColor;
    final Color fillColor;
    final Color iconColor;
    final IconData icon;
    final String label;

    if (syncStatus == 'synced') {
      textColor = AppTheme.primary;
      fillColor = AppTheme.softViolet;
      iconColor = AppTheme.primary;
      icon = Icons.cloud_done_outlined;
      label = 'Nube al dia';
    } else if (syncStatus == 'error') {
      textColor = AppTheme.errorText;
      fillColor = AppTheme.errorBg;
      iconColor = AppTheme.errorText;
      icon = Icons.cloud_off_outlined;
      label = 'Error al sincronizar';
    } else {
      textColor = const Color(0xFF92400E);
      fillColor = const Color(0xFFFFF7ED);
      iconColor = const Color(0xFF92400E);
      icon = Icons.cloud_upload_outlined;
      label = 'Pendiente de sincronizar';
    }

    return Semantics(
      label: 'Respaldo en la nube: $label',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: BorderRadius.circular(9999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 14, color: iconColor),
            const SizedBox(width: 5),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 12,
                color: textColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) => formatDateTimeCl(timestamp);
}
