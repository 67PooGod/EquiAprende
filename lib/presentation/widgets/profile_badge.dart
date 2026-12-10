import 'package:flutter/material.dart';
import 'package:equiaprende/core/constants/legal_protocols.dart';
import 'package:equiaprende/core/theme/app_theme.dart';
import 'package:equiaprende/domain/models/inclusion_profile.dart';
import 'package:equiaprende/domain/models/student_case.dart';
import 'package:equiaprende/domain/models/user_account.dart';
import 'package:equiaprende/presentation/controllers/equiaprende_controller.dart';

class ProfileBadge extends StatelessWidget {
  const ProfileBadge({
    super.key,
    required this.profileType,
  });

  final InclusionProfileType profileType;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final protocol = LegalProtocolsCatalog.byType(profileType);
    final palette = AppTheme.categoryPalette(profileType);

    return Semantics(
      label: 'Perfil: ${protocol.title}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: palette.pastelBg,
          borderRadius: BorderRadius.circular(9999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              protocol.icon,
              size: 14,
              color: palette.labelColor,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                protocol.shortLabel,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 12,
                  color: palette.labelColor,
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

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.status,
  });

  final CaseStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final Color dotColor;
    final Color labelColor;
    final Color fillColor;
    switch (status) {
      case CaseStatus.abierto:
        dotColor = AppTheme.emeraldDot;
        labelColor = AppTheme.secondary;
        fillColor = AppTheme.mintBg;
        break;
      case CaseStatus.enSeguimiento:
        dotColor = AppTheme.primary;
        labelColor = AppTheme.primary;
        fillColor = AppTheme.softViolet;
        break;
      case CaseStatus.resuelto:
        dotColor = const Color(0xFF3B82F6);
        labelColor = const Color(0xFF1D4ED8);
        fillColor = AppTheme.softBlueChip;
        break;
    }

    return Semantics(
      label: 'Estado del caso: ${status.label}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: BorderRadius.circular(9999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                status.label,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 12,
                  color: labelColor,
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

class ReportStatusBadge extends StatelessWidget {
  const ReportStatusBadge({
    super.key,
    required this.hasReport,
    this.reportsCount = 0,
  });

  final bool hasReport;
  final int reportsCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fillColor = hasReport ? AppTheme.mintBg : const Color(0xFFFFF7ED);
    final textColor = hasReport ? AppTheme.secondary : const Color(0xFF92400E);
    final icon = hasReport
        ? Icons.mark_email_read_outlined
        : Icons.schedule_outlined;
    final label = hasReport
        ? (reportsCount > 1 ? '$reportsCount informes subidos' : 'Informe subido')
        : 'Sin informe familiar';

    return Semantics(
      label: 'Estado de informe para apoderado: $label',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: BorderRadius.circular(9999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 14, color: textColor),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 12,
                  color: textColor,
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

class RoleBadge extends StatelessWidget {
  const RoleBadge({
    super.key,
    required this.role,
    this.compact = false,
  });

  final UserRole role;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isApoderado = role.isApoderado;

    final accent = isApoderado ? AppTheme.secondary : const Color(0xFF1D4ED8);
    final fillColor = isApoderado ? AppTheme.mintBg : AppTheme.softBlueChip;
    final icon = isApoderado
        ? Icons.family_restroom_outlined
        : Icons.school_outlined;
    final displayText = compact ? role.badgeLabel : role.label;

    return Semantics(
      label: 'Rol de usuario: ${role.label}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: BorderRadius.circular(9999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              icon,
              size: 14,
              color: accent,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                displayText,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 12,
                  color: accent,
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

class SyncStatusChip extends StatelessWidget {
  const SyncStatusChip({
    super.key,
    required this.phase,
    this.pendingCount = 0,
  });

  final CloudSyncPhase phase;
  final int pendingCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final String label;
    final IconData icon;
    final Color iconColor;
    final Color textColor;
    final Color fillColor;

    switch (phase) {
      case CloudSyncPhase.localOnly:
        label = 'Respaldo local';
        icon = Icons.smartphone_rounded;
        iconColor = AppTheme.textMuted;
        textColor = AppTheme.textPrimary;
        fillColor = AppTheme.softViolet;
        break;
      case CloudSyncPhase.syncing:
        label = 'Sincronizando...';
        icon = Icons.sync_rounded;
        iconColor = AppTheme.primary;
        textColor = AppTheme.primary;
        fillColor = AppTheme.softVioletAccent;
        break;
      case CloudSyncPhase.synced:
        if (pendingCount > 0) {
          label = 'Pendiente ($pendingCount)';
          icon = Icons.cloud_upload_outlined;
          iconColor = const Color(0xFFF97316);
          textColor = const Color(0xFF92400E);
          fillColor = const Color(0xFFFFF7ED);
        } else {
          label = 'Nube al dia';
          icon = Icons.cloud_done_outlined;
          iconColor = AppTheme.emeraldDot;
          textColor = AppTheme.secondary;
          fillColor = AppTheme.mintBg;
        }
        break;
      case CloudSyncPhase.offlineError:
        label =
            pendingCount > 0 ? 'Sin conexion ($pendingCount)' : 'Sin conexion';
        icon = Icons.cloud_off_outlined;
        iconColor = AppTheme.errorText;
        textColor = AppTheme.errorText;
        fillColor = AppTheme.errorBg;
        break;
    }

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
                  color: textColor,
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
