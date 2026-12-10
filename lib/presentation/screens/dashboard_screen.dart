import 'package:flutter/material.dart';
import 'package:equiaprende/core/constants/legal_protocols.dart';
import 'package:equiaprende/core/theme/app_theme.dart';
import 'package:equiaprende/domain/models/inclusion_profile.dart';
import 'package:equiaprende/domain/models/kpi_summary.dart';
import 'package:equiaprende/domain/models/student_case.dart';
import 'package:equiaprende/presentation/controllers/equiaprende_controller.dart';
import 'package:equiaprende/presentation/widgets/kpi_card.dart';
import 'package:equiaprende/presentation/widgets/profile_badge.dart';
import 'package:equiaprende/presentation/widgets/state_views.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.controller,
    required this.onOpenCreateCase,
    required this.onNavigateToCases,
    required this.onNavigateToProtocols,
    this.onNavigateToCloud,
  });

  final EquiAprendeController controller;
  final VoidCallback onOpenCreateCase;
  final VoidCallback onNavigateToCases;
  final VoidCallback onNavigateToProtocols;
  final VoidCallback? onNavigateToCloud;

  @override
  Widget build(BuildContext context) {
    if (controller.viewState == DataViewState.loading) {
      return const LoadingStateView(
        message: 'Cargando indicadores de inclusion...',
      );
    }

    if (controller.viewState == DataViewState.error) {
      return ErrorStateView(
        cause: controller.errorMessage ??
            'No fue posible leer los indicadores del establecimiento.',
        nextActionHint:
            'Verifica el almacenamiento disponible del dispositivo e intenta nuevamente.',
        onRetry: controller.refreshAll,
      );
    }

    final summary = controller.kpiSummary;
    final enableAnimations =
        controller.enableAnimations &&
        !MediaQuery.disableAnimationsOf(context);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final width = constraints.maxWidth;
        final isDesktop = width >= 1024;
        final horizontalPadding = width < 600 ? 16.0 : 24.0;
        final highTextScale = MediaQuery.textScalerOf(context).scale(16) > 22;

        final int gridColumns;
        if (isDesktop && !highTextScale) {
          gridColumns = 4;
        } else if (width >= 340 && !highTextScale) {
          gridColumns = 2;
        } else {
          gridColumns = 1;
        }

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            16,
            horizontalPadding,
            96,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _buildHeroWelcomeBanner(context),
                  if (summary.totalCases == 0) ...<Widget>[
                    const SizedBox(height: 12),
                    _buildZeroCasesCallout(context),
                  ],
                  const SizedBox(height: 26),
                  Text(
                    'Resumen operativo',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  _buildKpiGrid(context, summary, gridColumns, enableAnimations),
                  const SizedBox(height: 24),
                  _buildProfileDistributionAndStatusCard(
                    context,
                    summary,
                    enableAnimations,
                  ),
                  const SizedBox(height: 24),
                  if (isDesktop)
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Expanded(
                            child: _buildRecentActivityCard(context),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildCleanProductionCard(context, summary),
                          ),
                        ],
                      ),
                    )
                  else ...<Widget>[
                    _buildRecentActivityCard(context),
                    const SizedBox(height: 16),
                    _buildCleanProductionCard(context, summary),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeroWelcomeBanner(BuildContext context) {
    final theme = Theme.of(context);
    final currentUser = controller.currentUser;
    final isSyncing = controller.syncPhase == CloudSyncPhase.syncing;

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
            'Panel de Inclusion Escolar',
            style: theme.textTheme.headlineSmall?.copyWith(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            currentUser != null
                ? 'Sesion: ${currentUser.displayName}'
                : 'Gestion de casos y protocolos DUA',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppTheme.textMuted,
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              ElevatedButton.icon(
                onPressed: onOpenCreateCase,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Registrar primer caso'),
              ),
              if (controller.hasCloudSession)
                OutlinedButton.icon(
                  onPressed: isSyncing ? null : controller.syncWithCloud,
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
                  label: Text(isSyncing ? 'Sincronizando...' : 'Sincronizar'),
                ),
              OutlinedButton.icon(
                onPressed: onNavigateToProtocols,
                icon: const Icon(Icons.gavel_outlined, size: 18),
                label: const Text('Protocolos'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildZeroCasesCallout(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.lirmiCardDecoration(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Aun no hay casos registrados',
            style: theme.textTheme.titleMedium?.copyWith(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Registra el primer caso del establecimiento para comenzar el seguimiento.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppTheme.textMuted,
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: onOpenCreateCase,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Registrar caso ahora'),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiGrid(
    BuildContext context,
    KpiSummary summary,
    int columns,
    bool enableAnimations,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final resolvedAccent = scheme.secondary;

    final cards = <Widget>[
      KpiCard(
        label: 'Casos registrados',
        valueText: '${summary.totalCases}',
        supportingText: '${summary.totalFollowupEntries} en bitacora',
        icon: Icons.folder_shared_outlined,
        accentColor: scheme.primary,
        enableAnimations: enableAnimations,
        onTap: () async {
          await controller.clearAllFilters();
          onNavigateToCases();
        },
      ),
      KpiCard(
        label: 'Casos activos',
        valueText: '${summary.activeCasesCount}',
        supportingText:
            '${summary.openCases} abiertos · ${summary.inFollowupCases} seg.',
        icon: Icons.pending_actions_outlined,
        isHighlighted: summary.openCases > 0,
        accentColor: scheme.secondary,
        enableAnimations: enableAnimations,
        onTap: () async {
          await controller.setFilters(
            status: CaseStatus.abierto,
            clearProfile: true,
          );
          onNavigateToCases();
        },
      ),
      KpiCard(
        label: 'Tasa de resolucion',
        valueText: '${summary.resolutionRatePercent.toStringAsFixed(0)}%',
        supportingText:
            '${summary.resolvedCases} de ${summary.totalCases} resueltos',
        icon: Icons.task_alt_outlined,
        accentColor: resolvedAccent,
        enableAnimations: enableAnimations,
        onTap: () async {
          await controller.setFilters(
            status: CaseStatus.resuelto,
            clearProfile: true,
          );
          onNavigateToCases();
        },
      ),
      KpiCard(
        label: 'Cobertura de protocolo legal',
        valueText: '${summary.protocolCoveragePercent.toStringAsFixed(0)}%',
        supportingText: '${summary.casesWithActiveProtocol} con ruta activa',
        icon: Icons.gavel_outlined,
        accentColor: scheme.primary,
        enableAnimations: enableAnimations,
        onTap: onNavigateToProtocols,
      ),
    ];

    if (columns <= 1) {
      return Column(
        children: cards
            .map(
              (Widget c) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SizedBox(width: double.infinity, child: c),
              ),
            )
            .toList(),
      );
    }

    final rows = <Widget>[];
    for (int i = 0; i < cards.length; i += columns) {
      final rowChildren = <Widget>[];
      for (int col = 0; col < columns; col++) {
        final index = i + col;
        if (col > 0) {
          rowChildren.add(const SizedBox(width: 10));
        }
        rowChildren.add(
          Expanded(
            child: index < cards.length ? cards[index] : const SizedBox(),
          ),
        );
      }
      if (rows.isNotEmpty) {
        rows.add(const SizedBox(height: 10));
      }
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: rowChildren,
          ),
        ),
      );
    }

    return Column(children: rows);
  }

  Widget _buildProfileDistributionAndStatusCard(
    BuildContext context,
    KpiSummary summary,
    bool enableAnimations,
  ) {
    final theme = Theme.of(context);
    final animDuration =
        enableAnimations ? const Duration(milliseconds: 360) : Duration.zero;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.lirmiCardDecoration(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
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
                  Icons.pie_chart_outline_rounded,
                  size: 18,
                  color: AppTheme.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Estado y perfiles',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              _buildStatusSummaryPill(
                context: context,
                label: 'Abiertos',
                count: summary.openCases,
                dotColor: AppTheme.emeraldDot,
                bgColor: AppTheme.mintBg,
                textColor: AppTheme.secondary,
                onTap: () async {
                  await controller.setFilters(
                    status: CaseStatus.abierto,
                    clearProfile: true,
                  );
                  onNavigateToCases();
                },
              ),
              _buildStatusSummaryPill(
                context: context,
                label: 'Seguimiento',
                count: summary.inFollowupCases,
                dotColor: AppTheme.primary,
                bgColor: AppTheme.softViolet,
                textColor: AppTheme.primary,
                onTap: () async {
                  await controller.setFilters(
                    status: CaseStatus.enSeguimiento,
                    clearProfile: true,
                  );
                  onNavigateToCases();
                },
              ),
              _buildStatusSummaryPill(
                context: context,
                label: 'Resueltos',
                count: summary.resolvedCases,
                dotColor: const Color(0xFF3B82F6),
                bgColor: AppTheme.softBlueChip,
                textColor: const Color(0xFF1D4ED8),
                onTap: () async {
                  await controller.setFilters(
                    status: CaseStatus.resuelto,
                    clearProfile: true,
                  );
                  onNavigateToCases();
                },
              ),
              _buildStatusSummaryPill(
                context: context,
                label: 'Pendientes',
                count: controller.pendingSyncCount,
                dotColor: const Color(0xFFF97316),
                bgColor: const Color(0xFFFFF7ED),
                textColor: const Color(0xFF92400E),
                onTap: onNavigateToCloud,
              ),
            ],
          ),
          const SizedBox(height: 18),
          ...InclusionProfileType.values.map((InclusionProfileType type) {
            final protocol = LegalProtocolsCatalog.byType(type);
            final palette = AppTheme.categoryPalette(type);
            final count = summary.profileDistribution[type] ?? 0;
            final ratio =
                summary.totalCases > 0 ? count / summary.totalCases : 0.0;
            final pctText = (ratio * 100).toStringAsFixed(0);

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () async {
                  await controller.setFilters(
                    profile: type,
                    clearStatus: true,
                  );
                  onNavigateToCases();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 6,
                    horizontal: 6,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Container(
                            width: 28,
                            height: 28,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: palette.squircleColor,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              protocol.icon,
                              size: 15,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              protocol.shortLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: AppTheme.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '$count ($pctText%)',
                            textAlign: TextAlign.end,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      TweenAnimationBuilder<double>(
                        key: ValueKey<String>('${type.dbKey}-$count'),
                        tween: Tween<double>(begin: 0.0, end: ratio),
                        duration: animDuration,
                        curve: Curves.easeOutCubic,
                        builder: (
                          BuildContext context,
                          double animatedValue,
                          Widget? _,
                        ) {
                          return ClipRRect(
                            borderRadius: BorderRadius.circular(9999),
                            child: LinearProgressIndicator(
                              value: animatedValue.clamp(0.0, 1.0),
                              minHeight: 7,
                              backgroundColor: AppTheme.softViolet,
                              color: palette.squircleColor,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildStatusSummaryPill({
    required BuildContext context,
    required String label,
    required int count,
    required Color dotColor,
    required Color bgColor,
    required Color textColor,
    required VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(9999),
      child: InkWell(
        borderRadius: BorderRadius.circular(9999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                '$label: $count',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: textColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentActivityCard(BuildContext context) {
    final theme = Theme.of(context);
    final recentLogs = controller.auditLogs.take(3).toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.lirmiCardDecoration(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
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
                  Icons.history_rounded,
                  color: AppTheme.primary,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Actividad reciente',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (recentLogs.isEmpty)
            Text(
              'Sin movimientos recientes.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppTheme.textMuted,
              ),
            )
          else
            ...recentLogs.map((Map<String, Object?> log) {
              final detail = (log['detail'] as String?) ?? '';
              final created =
                  ((log['created_at'] as String?) ?? '').replaceAll('T', ' ');
              final shortDate =
                  created.length > 16 ? created.substring(5, 16) : created;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.background,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.softVioletAccent,
                          borderRadius: BorderRadius.circular(9999),
                        ),
                        child: Text(
                          shortDate,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 11,
                            color: AppTheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          detail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildCleanProductionCard(BuildContext context, KpiSummary summary) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.lirmiCardDecoration(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppTheme.mintBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.eco_outlined,
                  color: AppTheme.secondary,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Impacto sin papel (ODS 4, 10, 16)',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              _buildMetricTag(
                context,
                Icons.description_outlined,
                '${summary.estimatedPaperSheetsSaved} hojas A4 ahorradas',
              ),
              _buildMetricTag(
                context,
                Icons.co2_outlined,
                '${summary.estimatedCo2GramsSaved.toStringAsFixed(0)} g CO2 evitados',
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: <Widget>[
              OutlinedButton.icon(
                onPressed: onNavigateToCases,
                icon: const Icon(Icons.list_alt, size: 18),
                label: const Text('Ver casos'),
              ),
              OutlinedButton.icon(
                onPressed: onNavigateToProtocols,
                icon: const Icon(Icons.menu_book_outlined, size: 18),
                label: const Text('Ver marco legal'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTag(BuildContext context, IconData icon, String label) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppTheme.softBlueChip,
        borderRadius: BorderRadius.circular(9999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 15, color: const Color(0xFF1D4ED8)),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: const Color(0xFF1D4ED8),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
