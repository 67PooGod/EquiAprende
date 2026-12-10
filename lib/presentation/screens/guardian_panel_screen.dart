import 'package:flutter/material.dart';
import 'package:equiaprende/core/constants/legal_protocols.dart';
import 'package:equiaprende/core/theme/app_theme.dart';
import 'package:equiaprende/core/utils/date_formatters.dart';
import 'package:equiaprende/domain/models/guardian_appointment.dart';
import 'package:equiaprende/domain/models/guardian_report.dart';
import 'package:equiaprende/domain/models/student_case.dart';
import 'package:equiaprende/presentation/controllers/equiaprende_controller.dart';
import 'package:equiaprende/presentation/widgets/profile_badge.dart';
import 'package:equiaprende/presentation/widgets/state_views.dart';

enum GuardianTabMode {
  resumen,
  informes,
  calendario,
}

class GuardianPanelScreen extends StatefulWidget {
  const GuardianPanelScreen({
    super.key,
    required this.controller,
    required this.mode,
    this.onOpenReportsTab,
    this.onOpenCalendarTab,
    this.onOpenNotificationsSheet,
  });

  final EquiAprendeController controller;
  final GuardianTabMode mode;
  final VoidCallback? onOpenReportsTab;
  final VoidCallback? onOpenCalendarTab;
  final VoidCallback? onOpenNotificationsSheet;

  @override
  State<GuardianPanelScreen> createState() => _GuardianPanelScreenState();
}

class _GuardianPanelScreenState extends State<GuardianPanelScreen> {
  late DateTime _focusedMonth;
  DateTime? _selectedDay;

  EquiAprendeController get controller => widget.controller;

  static const List<String> _monthNames = <String>[
    'Enero',
    'Febrero',
    'Marzo',
    'Abril',
    'Mayo',
    'Junio',
    'Julio',
    'Agosto',
    'Septiembre',
    'Octubre',
    'Noviembre',
    'Diciembre',
  ];

  @override
  void initState() {
    super.initState();
    final appts = controller.guardianAppointments;
    final seed = appts.isNotEmpty
        ? appts.first.scheduledAt.toLocal()
        : DateTime.now();
    _focusedMonth = DateTime(seed.year, seed.month);
  }

  Future<void> _refreshData() async {
    if (controller.hasCloudSession) {
      await controller.syncWithCloud();
    } else {
      await controller.refreshAll();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (controller.viewState == DataViewState.loading) {
      return const LoadingStateView(
        message: 'Consultando informes, avisos y calendario escolar...',
      );
    }

    if (controller.viewState == DataViewState.error) {
      return ErrorStateView(
        cause: controller.errorMessage ??
            'No fue posible consultar los informes del establecimiento.',
        nextActionHint: 'Verifica tu conexion e intenta actualizar nuevamente.',
        onRetry: _refreshData,
      );
    }

    switch (widget.mode) {
      case GuardianTabMode.resumen:
        return _buildResumenView(context);
      case GuardianTabMode.informes:
        return _buildInformesView(context);
      case GuardianTabMode.calendario:
        return _buildCalendarioView(context);
    }
  }

  Widget _buildResumenView(BuildContext context) {
    final theme = Theme.of(context);
    final cases = controller.cases;
    final reports = controller.guardianReports;
    final appointments = controller.guardianAppointments;

    final reportsByCaseCode = <String, List<GuardianReport>>{};
    for (final r in reports) {
      reportsByCaseCode
          .putIfAbsent(r.caseCode, () => <GuardianReport>[])
          .add(r);
    }

    final nextApptByCaseCode = <String, GuardianAppointment>{};
    for (final a in appointments) {
      if (a.status != AppointmentStatus.cancelada &&
          !nextApptByCaseCode.containsKey(a.caseCode)) {
        nextApptByCaseCode[a.caseCode] = a;
      }
    }

    return RefreshIndicator(
      onRefresh: _refreshData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _buildGuardianWelcomeCard(context, reports.length),
                if (controller.unreadNotificationsCount > 0) ...<Widget>[
                  const SizedBox(height: 14),
                  _buildUnreadNotificationsSummaryCard(context),
                ],
                const SizedBox(height: 20),
                Text(
                  'Seguimiento de estudiante(s)',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                if (cases.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: AppTheme.lirmiCardDecoration(radius: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Aun no hay expedientes vinculados a tu correo',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Cuando el docente de ${controller.activeSchoolName} asocie tu correo (${controller.currentUser?.username ?? ''}) al seguimiento de tu pupilo, veras aqui informes, cambios y citas.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...cases.map((StudentCase studentCase) {
                    final caseReports =
                        reportsByCaseCode[studentCase.caseCode] ??
                            const <GuardianReport>[];
                    final nextAppt = nextApptByCaseCode[studentCase.caseCode];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _buildStudentStatusCard(
                        context,
                        studentCase,
                        caseReports,
                        nextAppt,
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUnreadNotificationsSummaryCard(BuildContext context) {
    final theme = Theme.of(context);
    final unread = controller.guardianNotifications
        .where((n) => !n.isRead)
        .toList();
    if (unread.isEmpty) return const SizedBox.shrink();
    final latest = unread.first;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.lirmiCardDecoration(
        color: AppTheme.softViolet,
        borderColor: AppTheme.primary.withValues(alpha: 0.25),
        withShadow: false,
        radius: 16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.notifications_active_rounded,
                size: 20,
                color: AppTheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Tienes ${unread.length} actualizacion(es) nueva(s) del docente',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: AppTheme.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            latest.title,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            latest.message,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: <Widget>[
              if (widget.onOpenNotificationsSheet != null)
                ElevatedButton.icon(
                  onPressed: widget.onOpenNotificationsSheet,
                  icon: const Icon(Icons.notifications_outlined, size: 17),
                  label: const Text('Revisar avisos'),
                ),
              OutlinedButton(
                onPressed: controller.markAllNotificationsRead,
                child: const Text('Marcar como leidos'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInformesView(BuildContext context) {
    final theme = Theme.of(context);
    final reports = controller.guardianReports;
    final caseByCode = <String, StudentCase>{
      for (final c in controller.cases) c.caseCode: c,
    };

    return RefreshIndicator(
      onRefresh: _refreshData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: AppTheme.lirmiCardDecoration(radius: 16),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Informes Docentes Publicados',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            reports.isEmpty
                                ? 'El docente aun no ha subido informes a tu bandeja.'
                                : '${reports.length} informe(s) disponible(s) en ${controller.activeSchoolName}.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      OutlinedButton.icon(
                        onPressed:
                            controller.syncPhase == CloudSyncPhase.syncing
                                ? null
                                : _refreshData,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Actualizar'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (reports.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(22),
                    decoration: AppTheme.lirmiCardDecoration(radius: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Container(
                              width: 40,
                              height: 40,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF7ED),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.schedule_outlined,
                                color: Color(0xFF92400E),
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Sin informes publicados por ahora',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: AppTheme.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Cuando el profesor o equipo PIE suba un informe desde su telefono, recibiras una notificacion y aparecera aqui.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...reports.map((GuardianReport report) {
                    final linkedCase = caseByCode[report.caseCode];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _buildReportDetailCard(
                        context,
                        report,
                        linkedCase,
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCalendarioView(BuildContext context) {
    final theme = Theme.of(context);
    final appointments = controller.guardianAppointments;
    final caseByCode = <String, StudentCase>{
      for (final c in controller.cases) c.caseCode: c,
    };

    final filteredAppointments = _selectedDay == null
        ? appointments
        : appointments.where((GuardianAppointment a) {
            final local = a.scheduledAt.toLocal();
            return DateUtils.isSameDay(local, _selectedDay);
          }).toList();

    return RefreshIndicator(
      onRefresh: _refreshData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: AppTheme.lirmiCardDecoration(radius: 16),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Calendario de Citas Siguientes',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            appointments.isEmpty
                                ? 'Aun no hay sesiones programadas por el equipo docente.'
                                : '${appointments.length} cita(s) registrada(s). Toca un dia marcado para filtrar.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      OutlinedButton.icon(
                        onPressed:
                            controller.syncPhase == CloudSyncPhase.syncing
                                ? null
                                : _refreshData,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Actualizar'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _buildMonthCalendarCard(context, appointments),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      _selectedDay == null
                          ? 'Proximas sesiones programadas (${filteredAppointments.length})'
                          : 'Sesiones del ${_formatDayOnly(_selectedDay!)} (${filteredAppointments.length})',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (_selectedDay != null)
                      OutlinedButton.icon(
                        onPressed: () {
                          setState(() {
                            _selectedDay = null;
                          });
                        },
                        icon: const Icon(Icons.filter_alt_off_outlined, size: 16),
                        label: const Text('Ver todas las fechas'),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                if (filteredAppointments.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: AppTheme.lirmiCardDecoration(radius: 16),
                    child: Text(
                      _selectedDay == null
                          ? 'Cuando el docente agende una entrevista o sesion PIE, recibiras una notificacion y veras aqui la fecha, el profesor a cargo y lo que se trabajara.'
                          : 'No hay sesiones programadas en el dia seleccionado.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  )
                else
                  ...filteredAppointments.map((GuardianAppointment appt) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _buildAppointmentDetailCard(
                        context,
                        appt,
                        caseByCode[appt.caseCode],
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMonthCalendarCard(
    BuildContext context,
    List<GuardianAppointment> appointments,
  ) {
    final theme = Theme.of(context);
    final year = _focusedMonth.year;
    final month = _focusedMonth.month;
    final daysInMonth = DateUtils.getDaysInMonth(year, month);
    // Lunes = 0 ... Domingo = 6
    final leadingEmpty = (DateTime(year, month, 1).weekday - 1) % 7;

    final appointmentDays = <int>{};
    for (final a in appointments) {
      if (a.status == AppointmentStatus.cancelada) continue;
      final local = a.scheduledAt.toLocal();
      if (local.year == year && local.month == month) {
        appointmentDays.add(local.day);
      }
    }

    final totalCells = ((leadingEmpty + daysInMonth + 6) ~/ 7) * 7;
    final weekRows = <Widget>[];

    for (int rowStart = 0; rowStart < totalCells; rowStart += 7) {
      final cells = <Widget>[];
      for (int col = 0; col < 7; col++) {
        final dayNum = rowStart + col - leadingEmpty + 1;
        if (dayNum < 1 || dayNum > daysInMonth) {
          cells.add(const Expanded(child: SizedBox(height: 44)));
          continue;
        }
        final cellDate = DateTime(year, month, dayNum);
        final hasAppt = appointmentDays.contains(dayNum);
        final isSelected =
            _selectedDay != null && DateUtils.isSameDay(_selectedDay, cellDate);

        cells.add(
          Expanded(
            child: Semantics(
              button: true,
              label: hasAppt
                  ? 'Dia $dayNum con cita agendada'
                  : 'Dia $dayNum',
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  setState(() {
                    if (isSelected) {
                      _selectedDay = null;
                    } else {
                      _selectedDay = cellDate;
                    }
                  });
                },
                child: Container(
                  height: 44,
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppTheme.primary
                        : (hasAppt ? AppTheme.softVioletAccent : Colors.transparent),
                    borderRadius: BorderRadius.circular(12),
                    border: hasAppt && !isSelected
                        ? Border.all(
                            color: AppTheme.primary.withValues(alpha: 0.35),
                          )
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Text(
                        '$dayNum',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: isSelected
                              ? Colors.white
                              : (hasAppt
                                  ? AppTheme.primary
                                  : AppTheme.textPrimary),
                          fontWeight: (hasAppt || isSelected)
                              ? FontWeight.w800
                              : FontWeight.w500,
                        ),
                      ),
                      if (hasAppt)
                        Container(
                          margin: const EdgeInsets.only(top: 2),
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: isSelected ? Colors.white : AppTheme.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }
      weekRows.add(Row(children: cells));
    }

    const weekHeaders = <String>['L', 'M', 'M', 'J', 'V', 'S', 'D'];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.lirmiCardDecoration(radius: 16),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              IconButton(
                tooltip: 'Mes anterior',
                onPressed: () {
                  setState(() {
                    _focusedMonth = DateTime(year, month - 1);
                    _selectedDay = null;
                  });
                },
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Text(
                  '${_monthNames[month - 1]} $year',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Mes siguiente',
                onPressed: () {
                  setState(() {
                    _focusedMonth = DateTime(year, month + 1);
                    _selectedDay = null;
                  });
                },
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: weekHeaders
                .map(
                  (String label) => Expanded(
                    child: Center(
                      child: Text(
                        label,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppTheme.textMuted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 6),
          ...weekRows,
        ],
      ),
    );
  }

  Widget _buildAppointmentDetailCard(
    BuildContext context,
    GuardianAppointment appt,
    StudentCase? linkedCase,
  ) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppTheme.softViolet,
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: Text(
                  linkedCase != null
                      ? '${linkedCase.studentInitials} · ${linkedCase.gradeLevel}'
                      : 'Caso ${appt.caseCode}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppTheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: appt.isConfirmedByGuardian
                      ? AppTheme.mintBg
                      : const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: Text(
                  appt.isConfirmedByGuardian
                      ? 'Asistencia confirmada'
                      : appt.status.label,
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
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              const Icon(
                Icons.event_rounded,
                size: 20,
                color: AppTheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${_formatDate(appt.scheduledAt)} hrs',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Profesor(a): ${appt.teacherName}',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppTheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Que se hara en la sesion:',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppTheme.textMuted,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            appt.sessionSummary,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppTheme.textPrimary,
              height: 1.4,
            ),
          ),
          if (appt.relevantInfo.trim().isNotEmpty) ...<Widget>[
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
                    'Informacion relevante',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    appt.relevantInfo,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (!appt.isConfirmedByGuardian &&
              appt.status != AppointmentStatus.cancelada) ...<Widget>[
            const SizedBox(height: 14),
            ElevatedButton.icon(
              key: Key('confirm_appt_${appt.remoteId}'),
              onPressed: () =>
                  controller.confirmGuardianAppointment(appt.remoteId),
              icon: const Icon(Icons.event_available_rounded, size: 18),
              label: const Text('Confirmar asistencia / lectura'),
            ),
          ] else if (appt.isConfirmedByGuardian) ...<Widget>[
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                const Icon(
                  Icons.verified_outlined,
                  size: 17,
                  color: AppTheme.secondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Confirmada el ${_formatDate(appt.guardianConfirmedAt!)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppTheme.secondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildGuardianWelcomeCard(BuildContext context, int totalReports) {
    final theme = Theme.of(context);
    final user = controller.currentUser;
    final isSyncing = controller.syncPhase == CloudSyncPhase.syncing;
    final unreadReports = controller.guardianReports
        .where((GuardianReport r) => !r.isReadByGuardian)
        .length;
    final totalAppts = controller.guardianAppointments
        .where((GuardianAppointment a) => a.status != AppointmentStatus.cancelada)
        .length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.lirmiCardDecoration(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.softViolet,
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Icon(
                      Icons.apartment_rounded,
                      size: 14,
                      color: AppTheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        controller.activeSchoolName,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppTheme.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SyncStatusChip(
                phase: controller.syncPhase,
                pendingCount: controller.pendingSyncCount,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Panel Familiar de Seguimiento',
            style: theme.textTheme.headlineSmall?.copyWith(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            user != null
                ? 'Bienvenido(a), ${user.displayName}'
                : 'Consulta de informes y citas docentes',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppTheme.textMuted,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              if (unreadReports > 0 && widget.onOpenReportsTab != null)
                ElevatedButton.icon(
                  onPressed: widget.onOpenReportsTab,
                  icon: const Icon(Icons.mark_email_unread_outlined, size: 18),
                  label: Text('Leer $unreadReports informe(s) nuevo(s)'),
                )
              else if (totalReports > 0 && widget.onOpenReportsTab != null)
                ElevatedButton.icon(
                  onPressed: widget.onOpenReportsTab,
                  icon: const Icon(Icons.description_outlined, size: 18),
                  label: Text('Ver informes ($totalReports)'),
                ),
              if (totalAppts > 0 && widget.onOpenCalendarTab != null)
                OutlinedButton.icon(
                  onPressed: widget.onOpenCalendarTab,
                  icon: const Icon(Icons.calendar_month_outlined, size: 18),
                  label: Text('Calendario ($totalAppts)'),
                ),
              OutlinedButton.icon(
                key: const Key('guardian_refresh_button'),
                onPressed: isSyncing ? null : _refreshData,
                icon: isSyncing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppTheme.primary,
                        ),
                      )
                    : const Icon(Icons.sync_rounded, size: 18),
                label: Text(
                  isSyncing ? 'Actualizando...' : 'Comprobar actualizaciones',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStudentStatusCard(
    BuildContext context,
    StudentCase studentCase,
    List<GuardianReport> caseReports,
    GuardianAppointment? nextAppointment,
  ) {
    final theme = Theme.of(context);
    final protocol = LegalProtocolsCatalog.byType(studentCase.profileType);
    final hasReport = caseReports.isNotEmpty || studentCase.hasPublishedReport;
    final latestReport = caseReports.isNotEmpty ? caseReports.first : null;
    final reportDate = latestReport?.publishedAt ?? studentCase.latestReportAt;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.lirmiCardDecoration(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                'Estudiante ${studentCase.studentInitials}',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              ProfileBadge(profileType: studentCase.profileType),
              StatusBadge(status: studentCase.status),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${studentCase.gradeLevel} · Folio ${studentCase.caseCode} · Docente: ${studentCase.teacherName}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: hasReport ? AppTheme.mintBg : const Color(0xFFFFF7ED),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: hasReport
                    ? AppTheme.secondary.withValues(alpha: 0.25)
                    : const Color(0xFF92400E).withValues(alpha: 0.22),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(
                      hasReport
                          ? Icons.check_circle_outline_rounded
                          : Icons.schedule_rounded,
                      size: 20,
                      color: hasReport
                          ? AppTheme.secondary
                          : const Color(0xFF92400E),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        hasReport
                            ? 'El docente subio un informe de seguimiento'
                            : 'El docente aun no ha subido el informe',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: hasReport
                              ? AppTheme.secondary
                              : const Color(0xFF92400E),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                if (hasReport && latestReport != null) ...<Widget>[
                  Text(
                    'Ultimo informe: "${latestReport.title}" (${_formatDate(latestReport.publishedAt)})',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    latestReport.summary,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  if (widget.onOpenReportsTab != null) ...<Widget>[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: widget.onOpenReportsTab,
                      icon: const Icon(Icons.visibility_outlined, size: 17),
                      label: const Text('Abrir informe completo'),
                    ),
                  ],
                ] else if (hasReport && reportDate != null) ...<Widget>[
                  Text(
                    'Publicado el ${_formatDate(reportDate)}. Abre la pestana Informes para leer el detalle.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ] else
                  Text(
                    'El expediente se encuentra activo bajo ${protocol.shortLabel}, pero todavia no registra un informe publicado para apoderados.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: const Color(0xFF92400E),
                    ),
                  ),
              ],
            ),
          ),
          if (nextAppointment != null) ...<Widget>[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.softViolet,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppTheme.primary.withValues(alpha: 0.22),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const Icon(
                        Icons.calendar_month_rounded,
                        size: 19,
                        color: AppTheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Proxima cita: ${_formatDate(nextAppointment.scheduledAt)} hrs',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: AppTheme.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Profesor(a): ${nextAppointment.teacherName} · ${nextAppointment.sessionSummary}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (widget.onOpenCalendarTab != null) ...<Widget>[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: widget.onOpenCalendarTab,
                      icon: const Icon(Icons.event_note_outlined, size: 16),
                      label: const Text('Ver en calendario'),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          Text(
            '${studentCase.completedStepsCount}/${studentCase.totalStepsCount} etapas del protocolo',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(9999),
            child: LinearProgressIndicator(
              value: studentCase.protocolProgressRatio,
              minHeight: 7,
              backgroundColor: AppTheme.softViolet,
              color: AppTheme.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportDetailCard(
    BuildContext context,
    GuardianReport report,
    StudentCase? linkedCase,
  ) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppTheme.softViolet,
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: Text(
                  linkedCase != null
                      ? '${linkedCase.studentInitials} · ${linkedCase.gradeLevel}'
                      : 'Caso ${report.caseCode}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppTheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              StatusBadge(status: report.caseStatus),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: report.isReadByGuardian
                      ? AppTheme.mintBg
                      : const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: Text(
                  report.isReadByGuardian
                      ? 'Lectura confirmada'
                      : 'Nuevo informe',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    color: report.isReadByGuardian
                        ? AppTheme.secondary
                        : const Color(0xFF92400E),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            report.title,
            style: theme.textTheme.titleLarge?.copyWith(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Publicado por ${report.teacherName} el ${_formatDate(report.publishedAt)}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppTheme.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            report.summary,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppTheme.textPrimary,
              height: 1.45,
            ),
          ),
          if (report.homeRecommendations.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 14),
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
                    'Recomendaciones de apoyo en casa',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    report.homeRecommendations,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          if (!report.isReadByGuardian)
            ElevatedButton.icon(
              key: Key('ack_report_${report.remoteId}'),
              onPressed: () =>
                  controller.acknowledgeGuardianReport(report.remoteId),
              icon: const Icon(Icons.done_all_rounded, size: 18),
              label: const Text('Confirmar lectura del informe'),
            )
          else
            Row(
              children: <Widget>[
                const Icon(
                  Icons.verified_outlined,
                  size: 17,
                  color: AppTheme.secondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Lectura registrada el ${_formatDate(report.guardianReadAt!)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppTheme.secondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) => formatDateTimeCl(dt);

  String _formatDayOnly(DateTime dt) => formatDateCl(dt);
}
