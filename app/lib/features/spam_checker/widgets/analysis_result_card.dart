import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_surface_card.dart';
import '../models/spam_analysis_result.dart';

/// Tarjeta que muestra el veredicto del análisis o un error de conexión.
class AnalysisResultCard extends StatelessWidget {
  const AnalysisResultCard({
    super.key,
    this.result,
    this.errorMessage,
    this.onClear,
  }) : assert(
         result != null || errorMessage != null,
         'Debes proporcionar un resultado o un mensaje de error.',
       );

  final SpamAnalysisResult? result;
  final String? errorMessage;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    if (errorMessage != null) {
      return _buildErrorCard(context, errorMessage!);
    }
    return _buildResultCard(context, result!);
  }

  Widget _buildResultCard(BuildContext context, SpamAnalysisResult data) {
    final isSpam = data.isSpam;
    final accentColor = isSpam ? AppColors.spamDanger : AppColors.safeSuccess;
    final backgroundColor = isSpam
        ? AppColors.spamDangerBackground
        : AppColors.safeSuccessBackground;
    final borderColor = isSpam
        ? AppColors.spamDangerBorder
        : AppColors.safeSuccessBorder;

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
                  isSpam
                      ? 'Resultado: ${data.resultado}'
                      : 'Resultado: ${data.resultado}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: accentColor,
                  ),
                ),
              ),
              if (onClear != null)
                TextButton(
                  onPressed: onClear,
                  child: const Text('Limpiar'),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Probabilidad de spam: ${data.probabilidadSpam.toStringAsFixed(1)} %',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            child: LinearProgressIndicator(
              value: data.normalizedProbability,
              minHeight: 8,
              backgroundColor: AppColors.cardSurface,
              valueColor: AlwaysStoppedAnimation<Color>(accentColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard(BuildContext context, String message) {
    return AppSurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      backgroundColor: AppColors.warningBackground,
      borderColor: AppColors.warningBorder,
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
                color: AppColors.textPrimary,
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
}
