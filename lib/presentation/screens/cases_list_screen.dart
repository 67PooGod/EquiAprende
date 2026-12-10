import 'dart:async';

import 'package:flutter/material.dart';
import 'package:equiaprende/core/constants/legal_protocols.dart';
import 'package:equiaprende/core/theme/app_theme.dart';
import 'package:equiaprende/domain/models/inclusion_profile.dart';
import 'package:equiaprende/domain/models/student_case.dart';
import 'package:equiaprende/presentation/controllers/equiaprende_controller.dart';
import 'package:equiaprende/presentation/screens/case_detail_screen.dart';
import 'package:equiaprende/presentation/widgets/profile_badge.dart';
import 'package:equiaprende/presentation/widgets/state_views.dart';

class CasesListScreen extends StatefulWidget {
  const CasesListScreen({
    super.key,
    required this.controller,
    required this.onOpenCreateCase,
  });

  final EquiAprendeController controller;
  final VoidCallback onOpenCreateCase;

  @override
  State<CasesListScreen> createState() => _CasesListScreenState();
}

class _CasesListScreenState extends State<CasesListScreen> {
  late final TextEditingController _searchController;
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: widget.controller.searchQuery,
    );
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openCaseDetail(StudentCase studentCase) async {
    if (studentCase.id == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => CaseDetailScreen(
          controller: widget.controller,
          caseId: studentCase.id!,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final hasActiveFilters = controller.profileFilter != null ||
        controller.statusFilter != null ||
        controller.searchQuery.trim().isNotEmpty;

    return Column(
      children: <Widget>[
        _buildFiltersHeader(context, hasActiveFilters),
        Expanded(
          child: _buildBody(context, hasActiveFilters),
        ),
      ],
    );
  }

  Widget _buildFiltersHeader(BuildContext context, bool hasActiveFilters) {
    final theme = Theme.of(context);
    final controller = widget.controller;

    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        border: Border(
          bottom: BorderSide(color: AppTheme.hairline, width: 1),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              LayoutBuilder(
                builder: (BuildContext context, BoxConstraints box) {
                  final pillOutline = OutlineInputBorder(
                    borderRadius: BorderRadius.circular(9999),
                    borderSide: BorderSide.none,
                  );
                  final searchField = TextField(
                    controller: _searchController,
                    onChanged: (String value) {
                      _searchDebounce?.cancel();
                      _searchDebounce = Timer(
                        const Duration(milliseconds: 220),
                        () => controller.setFilters(search: value),
                      );
                    },
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: AppTheme.searchFill,
                      labelText: 'Buscar por codigo, iniciales o curso',
                      hintText: 'CPA-2026-2B-01, M.A.R.',
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      border: pillOutline,
                      enabledBorder: pillOutline,
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(9999),
                        borderSide: const BorderSide(
                          color: AppTheme.primary,
                          width: 1.8,
                        ),
                      ),
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              tooltip: 'Limpiar texto de busqueda',
                              onPressed: () {
                                _searchController.clear();
                                controller.setFilters(search: '');
                              },
                              icon: const Icon(Icons.clear),
                            )
                          : null,
                    ),
                  );

                  final clearButton = OutlinedButton.icon(
                    onPressed: () {
                      _searchController.clear();
                      controller.clearAllFilters();
                    },
                    icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                    label: const Text('Quitar filtros'),
                  );

                  if (!hasActiveFilters) {
                    return searchField;
                  }

                  if (box.maxWidth < 520) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        searchField,
                        const SizedBox(height: 8),
                        clearButton,
                      ],
                    );
                  }

                  return Row(
                    children: <Widget>[
                      Expanded(child: searchField),
                      const SizedBox(width: 10),
                      clearButton,
                    ],
                  );
                },
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: <Widget>[
                    Text(
                      'Perfil:',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Todos'),
                      selected: controller.profileFilter == null,
                      onSelected: (_) {
                        controller.setFilters(clearProfile: true);
                      },
                    ),
                    const SizedBox(width: 8),
                    ...InclusionProfileType.values.map(
                      (InclusionProfileType type) {
                        final proto = LegalProtocolsCatalog.byType(type);
                        final isSelected = controller.profileFilter == type;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(proto.shortLabel),
                            selected: isSelected,
                            onSelected: (bool selected) {
                              if (selected) {
                                controller.setFilters(profile: type);
                              } else {
                                controller.setFilters(clearProfile: true);
                              }
                            },
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: <Widget>[
                    Text(
                      'Estado:',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Todos'),
                      selected: controller.statusFilter == null,
                      onSelected: (_) {
                        controller.setFilters(clearStatus: true);
                      },
                    ),
                    const SizedBox(width: 8),
                    ...CaseStatus.values.map((CaseStatus status) {
                      final isSelected = controller.statusFilter == status;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(status.label),
                          selected: isSelected,
                          onSelected: (bool selected) {
                            if (selected) {
                              controller.setFilters(status: status);
                            } else {
                              controller.setFilters(clearStatus: true);
                            }
                          },
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, bool hasActiveFilters) {
    final controller = widget.controller;

    if (controller.viewState == DataViewState.loading) {
      return const LoadingStateView(
        message: 'Cargando casos registrados...',
      );
    }

    if (controller.viewState == DataViewState.error) {
      return ErrorStateView(
        cause: controller.errorMessage ??
            'No se pudieron cargar los casos registrados.',
        nextActionHint: 'Intente recargar la lista nuevamente.',
        onRetry: controller.refreshAll,
      );
    }

    if (controller.cases.isEmpty) {
      if (hasActiveFilters) {
        return EmptyStateView(
          icon: Icons.search_off,
          title: 'Sin coincidencias',
          explanation:
              'Ningun caso coincide con los filtros o la busqueda actual.',
          primaryActionLabel: 'Mostrar todos los casos',
          onPrimaryAction: () {
            _searchController.clear();
            controller.clearAllFilters();
          },
        );
      }

      return EmptyStateView(
        icon: Icons.assignment_outlined,
        title: 'No hay casos registrados',
        explanation:
            'Registra el primer caso del establecimiento para iniciar el seguimiento.',
        primaryActionLabel: 'Registrar caso ahora',
        onPrimaryAction: widget.onOpenCreateCase,
      );
    }

    final isCompact = controller.preferences.compactMode;

    return ListView.separated(
      padding: EdgeInsets.fromLTRB(16, 14, 16, isCompact ? 84 : 96),
      itemCount: controller.cases.length,
      separatorBuilder: (_, __) => SizedBox(height: isCompact ? 8 : 12),
      itemBuilder: (BuildContext context, int index) {
        final item = controller.cases[index];
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: _buildCaseCard(context, item, isCompact: isCompact),
          ),
        );
      },
    );
  }

  Widget _buildCaseCard(
    BuildContext context,
    StudentCase item, {
    required bool isCompact,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final enableAnimations =
        widget.controller.enableAnimations &&
        !MediaQuery.disableAnimationsOf(context);
    final avatarLetters = item.studentInitials.replaceAll('.', '').trim();
    final shortAvatar = avatarLetters.isEmpty
        ? 'EQ'
        : (avatarLetters.length > 2
            ? avatarLetters.substring(0, 2).toUpperCase()
            : avatarLetters.toUpperCase());

    final categoryPalette = AppTheme.categoryPalette(item.profileType);

    return Semantics(
      button: true,
      label:
          'Caso ${item.studentInitials}, ${item.caseCode}, ${item.status.label}, ${item.completedStepsCount} de ${item.totalStepsCount} pasos completados',
      child: Container(
        decoration: AppTheme.lirmiCardDecoration(radius: 16),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _openCaseDetail(item),
            child: Padding(
              padding: EdgeInsets.all(isCompact ? 14 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      Container(
                        width: 42,
                        height: 42,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: categoryPalette.pastelBg,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          shortAvatar,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: categoryPalette.labelColor,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              '${item.studentInitials} (${item.caseCode})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium,
                            ),
                            Text(
                              '${item.gradeLevel} · ${item.schoolName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: scheme.onSurfaceVariant,
                        size: 20,
                      ),
                    ],
                  ),
                  SizedBox(height: isCompact ? 8 : 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      ProfileBadge(profileType: item.profileType),
                      StatusBadge(status: item.status),
                      ReportStatusBadge(
                        hasReport: item.hasPublishedReport,
                        reportsCount: item.publishedReportsCount,
                      ),
                      if (item.isDemoData) _buildExampleBadge(context),
                      if (item.syncStatus == 'pending' ||
                          item.syncStatus == 'error')
                        _buildSyncStatusBadge(context, item.syncStatus),
                    ],
                  ),
                  if (!isCompact) ...<Widget>[
                    const SizedBox(height: 8),
                    Text(
                      item.initialSituation,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  SizedBox(height: isCompact ? 8 : 10),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TweenAnimationBuilder<double>(
                          tween: Tween<double>(
                            begin: 0,
                            end: item.protocolProgressRatio,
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
                            return ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: animatedValue.clamp(0.0, 1.0),
                                minHeight: 6,
                                backgroundColor: AppTheme.softViolet,
                                color: AppTheme.primary,
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '${item.completedStepsCount}/${item.totalStepsCount} pasos',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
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

  Widget _buildSyncStatusBadge(BuildContext context, String syncStatus) {
    final theme = Theme.of(context);
    final isError = syncStatus == 'error';
    final accentColor =
        isError ? AppTheme.errorText : const Color(0xFF92400E);
    final fillColor = isError ? AppTheme.errorBg : const Color(0xFFFFF7ED);
    final iconColor = accentColor;
    final label = isError ? 'Error al subir' : 'Pendiente de subir';
    final icon =
        isError ? Icons.cloud_off_outlined : Icons.cloud_upload_outlined;

    return Semantics(
      label: 'Estado de sincronizacion: $label',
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
            Flexible(
              child: Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 12,
                  color: accentColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
