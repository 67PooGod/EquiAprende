import 'package:flutter/material.dart';
import 'package:equiaprende/core/theme/app_theme.dart';
import 'package:equiaprende/core/utils/date_formatters.dart';
import 'package:equiaprende/domain/models/guardian_notification.dart';
import 'package:equiaprende/domain/models/guardian_report.dart';
import 'package:equiaprende/presentation/controllers/equiaprende_controller.dart';
import 'package:equiaprende/presentation/screens/case_form_screen.dart';
import 'package:equiaprende/presentation/screens/cases_list_screen.dart';
import 'package:equiaprende/presentation/screens/dashboard_screen.dart';
import 'package:equiaprende/presentation/screens/data_sync_screen.dart';
import 'package:equiaprende/presentation/screens/guardian_panel_screen.dart';
import 'package:equiaprende/presentation/screens/protocols_catalog_screen.dart';
import 'package:equiaprende/presentation/widgets/lirmi_brand_mark.dart';
import 'package:equiaprende/presentation/widgets/profile_badge.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.controller,
  });

  final EquiAprendeController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  void _navigateToTab(int index) {
    if (!mounted) return;
    setState(() {
      _selectedIndex = index;
    });
  }

  Future<void> _openCreateCaseSheet() async {
    if (!widget.controller.isDocente) return;
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (BuildContext context) => CaseFormScreen(
          controller: widget.controller,
        ),
      ),
    );
    if (created == true && mounted) {
      setState(() {
        _selectedIndex = 1;
      });
    }
  }

  void _openNotificationTarget(GuardianNotification notif) {
    widget.controller.markNotificationRead(notif.remoteId);
    switch (notif.changeType) {
      case GuardianChangeType.nuevoInforme:
        _navigateToTab(1);
        break;
      case GuardianChangeType.nuevaCita:
      case GuardianChangeType.actualizacionCita:
        _navigateToTab(2);
        break;
      case GuardianChangeType.avanceProtocolo:
      case GuardianChangeType.actualizacionCaso:
        _navigateToTab(0);
        break;
    }
  }

  Future<void> _openNotificationsSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (BuildContext sheetContext) {
        return AnimatedBuilder(
          animation: widget.controller,
          builder: (BuildContext context, Widget? _) {
            final theme = Theme.of(context);
            final list = widget.controller.guardianNotifications;
            return SafeArea(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.78,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            'Avisos de Cambios Docentes',
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (widget.controller.unreadNotificationsCount > 0)
                            TextButton(
                              onPressed:
                                  widget.controller.markAllNotificationsRead,
                              child: const Text('Marcar todo leido'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (list.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Text(
                            'Aun no registras notificaciones. Cada vez que el docente suba un informe, agende una cita o actualice el expediente, aparecera aqui.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        )
                      else
                        Expanded(
                          child: ListView.separated(
                            itemCount: list.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (BuildContext context, int index) {
                              final item = list[index];
                              return InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () {
                                  Navigator.of(sheetContext).pop();
                                  _openNotificationTarget(item);
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: AppTheme.lirmiCardDecoration(
                                    color: item.isRead
                                        ? AppTheme.surface
                                        : AppTheme.softViolet,
                                    borderColor: item.isRead
                                        ? AppTheme.hairline
                                        : AppTheme.primary
                                            .withValues(alpha: 0.25),
                                    withShadow: false,
                                    radius: 14,
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Icon(
                                        _iconForChange(item.changeType),
                                        color: AppTheme.primary,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: <Widget>[
                                            Text(
                                              item.title,
                                              style: theme.textTheme.titleSmall
                                                  ?.copyWith(
                                                color: AppTheme.textPrimary,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              item.message,
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                color: AppTheme.textSecondary,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              _formatShortDate(item.createdAt),
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                fontSize: 11,
                                                color: AppTheme.textMuted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  IconData _iconForChange(GuardianChangeType type) {
    switch (type) {
      case GuardianChangeType.nuevoInforme:
        return Icons.description_outlined;
      case GuardianChangeType.nuevaCita:
      case GuardianChangeType.actualizacionCita:
        return Icons.calendar_month_outlined;
      case GuardianChangeType.avanceProtocolo:
        return Icons.checklist_rtl_rounded;
      case GuardianChangeType.actualizacionCaso:
        return Icons.info_outline_rounded;
    }
  }

  String _formatShortDate(DateTime dt) => formatDateTimeCl(dt);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentUser = widget.controller.currentUser;
    final isApoderado = widget.controller.isApoderado;
    final unreadReports = widget.controller.guardianReports
        .where((GuardianReport r) => !r.isReadByGuardian)
        .length;
    final unconfirmedAppts = widget.controller.unconfirmedAppointmentsCount;
    final unreadNotifs = widget.controller.unreadNotificationsCount;
    final liveAlert = widget.controller.activeInAppAlert;

    final List<Widget> pages = isApoderado
        ? <Widget>[
            GuardianPanelScreen(
              controller: widget.controller,
              mode: GuardianTabMode.resumen,
              onOpenReportsTab: () => _navigateToTab(1),
              onOpenCalendarTab: () => _navigateToTab(2),
              onOpenNotificationsSheet: () => _openNotificationsSheet(context),
            ),
            GuardianPanelScreen(
              controller: widget.controller,
              mode: GuardianTabMode.informes,
            ),
            GuardianPanelScreen(
              controller: widget.controller,
              mode: GuardianTabMode.calendario,
            ),
            const ProtocolsCatalogScreen(),
            DataSyncScreen(controller: widget.controller),
          ]
        : <Widget>[
            DashboardScreen(
              controller: widget.controller,
              onOpenCreateCase: _openCreateCaseSheet,
              onNavigateToCases: () => _navigateToTab(1),
              onNavigateToProtocols: () => _navigateToTab(2),
              onNavigateToCloud: () => _navigateToTab(3),
            ),
            CasesListScreen(
              controller: widget.controller,
              onOpenCreateCase: _openCreateCaseSheet,
            ),
            const ProtocolsCatalogScreen(),
            DataSyncScreen(controller: widget.controller),
          ];

    final safeIndex = _selectedIndex >= pages.length ? 0 : _selectedIndex;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final width = constraints.maxWidth;
        final useRail = width >= 600;
        final extendedRail = width >= 1024;
        final showAppBarSubtitle = width >= 640;
        final showWideLogoutButton = width >= 840;

        return Scaffold(
          appBar: AppBar(
            titleSpacing: width < 400 ? 12 : 16,
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const LirmiBrandMark(size: 28),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    'EquiAprende',
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                if (showAppBarSubtitle) ...<Widget>[
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      widget.controller.activeSchoolName,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            actions: <Widget>[
              if (isApoderado)
                IconButton(
                  key: const Key('guardian_notifications_bell'),
                  tooltip: 'Avisos del docente',
                  onPressed: () => _openNotificationsSheet(context),
                  icon: _buildCountBadge(
                    unreadNotifs,
                    Icon(
                      unreadNotifs > 0
                          ? Icons.notifications_active_rounded
                          : Icons.notifications_none_rounded,
                    ),
                  ),
                ),
              if (currentUser != null && width >= 380)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: width < 480 ? 104 : 170,
                    ),
                    child: Center(
                      child: RoleBadge(
                        role: currentUser.role,
                        compact: width < 720,
                      ),
                    ),
                  ),
                ),
              if (showWideLogoutButton)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: TextButton.icon(
                    onPressed: widget.controller.logout,
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text('Cerrar sesion'),
                  ),
                )
              else
                Semantics(
                  button: true,
                  label: 'Cerrar sesion',
                  child: IconButton(
                    tooltip: 'Cerrar sesion',
                    onPressed: widget.controller.logout,
                    icon: const Icon(Icons.logout_rounded),
                  ),
                ),
              if (useRail && !isApoderado)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: ElevatedButton.icon(
                    onPressed: _openCreateCaseSheet,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Registrar caso'),
                  ),
                ),
            ],
          ),
          floatingActionButton: (useRail || isApoderado)
              ? null
              : FloatingActionButton.extended(
                  onPressed: _openCreateCaseSheet,
                  icon: const Icon(Icons.add),
                  label: const Text('Registrar caso'),
                ),
          body: SafeArea(
            child: Column(
              children: <Widget>[
                if (isApoderado && liveAlert != null)
                  Container(
                    key: const Key('live_in_app_notification_banner'),
                    width: double.infinity,
                    margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.softVioletAccent,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppTheme.primary.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        const Icon(
                          Icons.notifications_active_rounded,
                          color: AppTheme.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                liveAlert.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: AppTheme.textPrimary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                liveAlert.message,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () => _openNotificationTarget(liveAlert),
                          child: const Text('Ver'),
                        ),
                        IconButton(
                          tooltip: 'Cerrar aviso',
                          visualDensity: VisualDensity.compact,
                          onPressed: widget.controller.dismissInAppAlert,
                          icon: const Icon(Icons.close_rounded, size: 18),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      if (useRail) ...<Widget>[
                        NavigationRail(
                          selectedIndex: safeIndex,
                          extended: extendedRail,
                          onDestinationSelected: _navigateToTab,
                          labelType: extendedRail
                              ? NavigationRailLabelType.none
                              : NavigationRailLabelType.all,
                          destinations: isApoderado
                              ? <NavigationRailDestination>[
                                  const NavigationRailDestination(
                                    icon: Icon(Icons.family_restroom_outlined),
                                    selectedIcon:
                                        Icon(Icons.family_restroom_rounded),
                                    label: Text('Resumen'),
                                  ),
                                  NavigationRailDestination(
                                    icon: _buildCountBadge(
                                      unreadReports,
                                      const Icon(Icons.description_outlined),
                                    ),
                                    selectedIcon: _buildCountBadge(
                                      unreadReports,
                                      const Icon(Icons.description_rounded),
                                    ),
                                    label: const Text('Informes'),
                                  ),
                                  NavigationRailDestination(
                                    icon: _buildCountBadge(
                                      unconfirmedAppts,
                                      const Icon(Icons.calendar_month_outlined),
                                    ),
                                    selectedIcon: _buildCountBadge(
                                      unconfirmedAppts,
                                      const Icon(Icons.calendar_month_rounded),
                                    ),
                                    label: const Text('Calendario'),
                                  ),
                                  const NavigationRailDestination(
                                    icon: Icon(Icons.gavel_outlined),
                                    selectedIcon: Icon(Icons.gavel_rounded),
                                    label: Text('Derechos'),
                                  ),
                                  const NavigationRailDestination(
                                    icon: Icon(Icons.person_outline_rounded),
                                    selectedIcon: Icon(Icons.person_rounded),
                                    label: Text('Cuenta'),
                                  ),
                                ]
                              : const <NavigationRailDestination>[
                                  NavigationRailDestination(
                                    icon: Icon(Icons.home_outlined),
                                    selectedIcon: Icon(Icons.home_rounded),
                                    label: Text('Inicio'),
                                  ),
                                  NavigationRailDestination(
                                    icon: Icon(Icons.assignment_outlined),
                                    selectedIcon: Icon(Icons.assignment_rounded),
                                    label: Text('Casos'),
                                  ),
                                  NavigationRailDestination(
                                    icon: Icon(Icons.gavel_outlined),
                                    selectedIcon: Icon(Icons.gavel_rounded),
                                    label: Text('Protocolos'),
                                  ),
                                  NavigationRailDestination(
                                    icon: Icon(Icons.settings_outlined),
                                    selectedIcon: Icon(Icons.settings_rounded),
                                    label: Text('Ajustes'),
                                  ),
                                ],
                        ),
                        Container(width: 1, color: AppTheme.hairline),
                      ],
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: (widget.controller.enableAnimations &&
                                  !MediaQuery.disableAnimationsOf(context))
                              ? const Duration(milliseconds: 220)
                              : Duration.zero,
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder:
                              (Widget child, Animation<double> animation) {
                            final slide = Tween<Offset>(
                              begin: const Offset(0, 0.015),
                              end: Offset.zero,
                            ).animate(animation);
                            return FadeTransition(
                              opacity: animation,
                              child: SlideTransition(
                                position: slide,
                                child: child,
                              ),
                            );
                          },
                          child: KeyedSubtree(
                            key: ValueKey<String>(
                              '${isApoderado ? "apo" : "doc"}_$safeIndex',
                            ),
                            child: pages[safeIndex],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: useRail
              ? null
              : Container(
                  decoration: const BoxDecoration(
                    color: AppTheme.surface,
                    border: Border(
                      top: BorderSide(color: AppTheme.hairline, width: 1),
                    ),
                  ),
                  child: NavigationBar(
                    selectedIndex: safeIndex,
                    onDestinationSelected: _navigateToTab,
                    destinations: isApoderado
                        ? <NavigationDestination>[
                            const NavigationDestination(
                              icon: Icon(Icons.family_restroom_outlined),
                              selectedIcon: Icon(Icons.family_restroom_rounded),
                              label: 'Resumen',
                            ),
                            NavigationDestination(
                              icon: _buildCountBadge(
                                unreadReports,
                                const Icon(Icons.description_outlined),
                              ),
                              selectedIcon: _buildCountBadge(
                                unreadReports,
                                const Icon(Icons.description_rounded),
                              ),
                              label: 'Informes',
                            ),
                            NavigationDestination(
                              icon: _buildCountBadge(
                                unconfirmedAppts,
                                const Icon(Icons.calendar_month_outlined),
                              ),
                              selectedIcon: _buildCountBadge(
                                unconfirmedAppts,
                                const Icon(Icons.calendar_month_rounded),
                              ),
                              label: 'Calendario',
                            ),
                            const NavigationDestination(
                              icon: Icon(Icons.gavel_outlined),
                              selectedIcon: Icon(Icons.gavel_rounded),
                              label: 'Derechos',
                            ),
                            const NavigationDestination(
                              icon: Icon(Icons.person_outline_rounded),
                              selectedIcon: Icon(Icons.person_rounded),
                              label: 'Cuenta',
                            ),
                          ]
                        : const <NavigationDestination>[
                            NavigationDestination(
                              icon: Icon(Icons.home_outlined),
                              selectedIcon: Icon(Icons.home_rounded),
                              label: 'Inicio',
                            ),
                            NavigationDestination(
                              icon: Icon(Icons.assignment_outlined),
                              selectedIcon: Icon(Icons.assignment_rounded),
                              label: 'Casos',
                            ),
                            NavigationDestination(
                              icon: Icon(Icons.gavel_outlined),
                              selectedIcon: Icon(Icons.gavel_rounded),
                              label: 'Protocolos',
                            ),
                            NavigationDestination(
                              icon: Icon(Icons.settings_outlined),
                              selectedIcon: Icon(Icons.settings_rounded),
                              label: 'Ajustes',
                            ),
                          ],
                  ),
                ),
        );
      },
    );
  }

  Widget _buildCountBadge(int count, Widget icon) {
    if (count <= 0) return icon;
    return Badge(
      backgroundColor: AppTheme.coralUnread,
      textColor: Colors.white,
      label: Text('$count'),
      child: icon,
    );
  }
}
