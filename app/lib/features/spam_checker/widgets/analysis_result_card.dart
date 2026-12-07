import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_surface_card.dart';
import '../models/spam_analysis_result.dart';
import 'risk_gauge_chart.dart';

/// Tarjeta que muestra el veredicto del análisis con Gauge animado o un error.
class AnalysisResultCard extends StatelessWidget {
  const AnalysisResultCard({
    super.key,
    this.result,
    this.errorMessage,
    this.onClear,
    this.onInspectDetails,
  }) : assert(
         result != null || errorMessage != null,
         'Debes proporcionar un resultado o un mensaje de error.',
       );

  final SpamAnalysisResult? result;
  final String? errorMessage;
  final VoidCallback? onClear;
  final VoidCallback? onInspectDetails;

  @override
  Widget build(BuildContext context) {
    if (errorMessage != null) {
      return _buildErrorCard(context, errorMessage!);
    }
    return _buildResultCard(context, result!);
  }

  Widget _buildResultCard(BuildContext context, SpamAnalysisResult data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSpam = data.isSpam;
    final accentColor = _resolveAccentColor(data);
    final backgroundColor = isSpam
        ? (isDark
            ? AppColors.spamDangerBackgroundDark
            : AppColors.spamDangerBackground)
        : (isDark
            ? AppColors.safeSuccessBackgroundDark
            : AppColors.safeSuccessBackground);
    final borderColor = isSpam
        ? (isDark ? AppColors.spamDangerBorderDark : AppColors.spamDangerBorder)
        : (isDark
            ? AppColors.safeSuccessBorderDark
            : AppColors.safeSuccessBorder);

    return AppSurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      backgroundColor: backgroundColor,
      borderColor: borderColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                isSpam ? Icons.warning_amber_rounded : Icons.verified_rounded,
                color: accentColor,
                size: 24,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Resultado: ${data.resultado}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: accentColor,
                  ),
                ),
              ),
              if (onClear != null)
                TextButton(
                  onPressed: onClear,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text('Limpiar'),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          RiskGaugeChart(
            probabilityPercent: data.probabilidadSpam,
            riskLevelLabel: data.riskLevelLabel,
            accentColor: accentColor,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Probabilidad de spam: ${data.probabilidadSpam.toStringAsFixed(1)} %',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (data.alertas.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: data.alertas.take(3).map((alert) {
                final chipColor = _severityColor(alert.severidad);
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: chipColor.withValues(alpha: isDark ? 0.22 : 0.12),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: chipColor.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(Icons.flag_rounded, size: 13, color: chipColor),
                      const SizedBox(width: 5),
                      Text(
                        alert.titulo,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: isDark ? AppColors.darkTextPrimary : chipColor,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(growable: false),
            ),
          ],
          if (onInspectDetails != null) ...<Widget>[
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton.icon(
              onPressed: onInspectDetails,
              icon: const Icon(Icons.pie_chart_outline_rounded, size: 18),
              label: const Text('Ver gráficos y cálculo SVM'),
              style: OutlinedButton.styleFrom(
                foregroundColor: accentColor,
                side: BorderSide(color: accentColor.withValues(alpha: 0.5)),
                minimumSize: const Size(double.infinity, 44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildErrorCard(BuildContext context, String message) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AppSurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      backgroundColor: isDark
          ? AppColors.warningBackgroundDark
          : AppColors.warningBackground,
      borderColor: isDark ? AppColors.warningBorderDark : AppColors.warningBorder,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.warning,
            size: 22,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
          if (onClear != null)
            IconButton(
              onPressed: onClear,
              icon: const Icon(Icons.close_rounded, size: 18),
              tooltip: 'Cerrar aviso',
              visualDensity: VisualDensity.compact,
            ),
        ],
      ),
    );
  }

  static Color _resolveAccentColor(SpamAnalysisResult data) {
    return switch (data.effectiveRiskLevel) {
      'bajo' => AppColors.safeSuccess,
      'medio' => AppColors.warning,
      'alto' => AppColors.highRiskOrange,
      'critico' => AppColors.spamDanger,
      _ => data.isSpam ? AppColors.spamDanger : AppColors.safeSuccess,
    };
  }

  static Color _severityColor(String severidad) {
    return switch (severidad) {
      'alta' => AppColors.spamDanger,
      'media' => AppColors.highRiskOrange,
      _ => AppColors.warning,
    };
  }
}
