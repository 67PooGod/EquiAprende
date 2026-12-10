import 'package:flutter/material.dart';
import 'package:equiaprende/core/theme/app_theme.dart';

class KpiCard extends StatelessWidget {
  const KpiCard({
    super.key,
    required this.label,
    required this.valueText,
    required this.supportingText,
    required this.icon,
    this.isHighlighted = false,
    this.enableAnimations = true,
    this.onTap,
    this.accentColor,
  });

  final String label;
  final String valueText;
  final String supportingText;
  final IconData icon;
  final bool isHighlighted;
  final bool enableAnimations;
  final VoidCallback? onTap;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final disableMotion =
        !enableAnimations || MediaQuery.disableAnimationsOf(context);
    final animDuration =
        disableMotion ? Duration.zero : const Duration(milliseconds: 220);
    final effectiveAccent = accentColor ?? scheme.primary;
    final squircleTint = isHighlighted
        ? AppTheme.primary
        : effectiveAccent;

    return Semantics(
      container: true,
      button: onTap != null,
      label: '$label: $valueText. $supportingText',
      child: AnimatedContainer(
        duration: animDuration,
        curve: Curves.easeOutCubic,
        decoration: AppTheme.lirmiCardDecoration(
          color: isHighlighted ? AppTheme.softViolet : AppTheme.surface,
          borderColor: isHighlighted
              ? AppTheme.primary.withValues(alpha: 0.22)
              : AppTheme.hairline,
          radius: 16,
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isHighlighted
                              ? AppTheme.primary
                              : squircleTint.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          icon,
                          size: 18,
                          color: isHighlighted ? Colors.white : effectiveAccent,
                        ),
                      ),
                      const Spacer(),
                      if (onTap != null)
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: AppTheme.textMuted,
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TweenAnimationBuilder<double>(
                    key: ValueKey<String>('$label-$valueText'),
                    tween: Tween<double>(begin: 0.96, end: 1.0),
                    duration: disableMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    builder: (
                      BuildContext context,
                      double scaleValue,
                      Widget? child,
                    ) {
                      final normalized = ((scaleValue - 0.96) / 0.04)
                          .clamp(0.0, 1.0);
                      return Opacity(
                        opacity: 0.72 + (0.28 * normalized),
                        child: Transform.scale(
                          scale: scaleValue,
                          alignment: Alignment.centerLeft,
                          child: child,
                        ),
                      );
                    },
                    child: Text(
                      valueText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        height: 1.08,
                        letterSpacing: -0.5,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                        color: isHighlighted
                            ? AppTheme.primary
                            : AppTheme.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    supportingText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      color: AppTheme.textMuted,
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
}
