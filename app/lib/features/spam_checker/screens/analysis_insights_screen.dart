import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_brand_header.dart';
import '../../../core/widgets/app_surface_card.dart';
import '../controllers/spam_checker_controller.dart';
import '../models/spam_analysis_result.dart';
import '../widgets/highlighted_email_card.dart';
import '../widgets/hyperplane_meter_card.dart';
import '../widgets/word_contribution_chart.dart';

/// Sección 2: Explicabilidad profunda, mapa de calor y cálculos SVM del correo.
class AnalysisInsightsScreen extends StatelessWidget {
  const AnalysisInsightsScreen({
    super.key,
    required this.controller,
    required this.onGoToAnalyze,
  });

  final SpamCheckerController controller;
  final VoidCallback onGoToAnalyze;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.maxContentWidth,
          ),
          child: ListenableBuilder(
            listenable: controller,
            builder: (BuildContext context, Widget? _) {
              final result = controller.result;
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  120,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const AppBrandHeader(title: 'Análisis del Correo'),
                    const SizedBox(height: AppSpacing.xl),
                    if (result == null)
                      _EmptyInsightsState(onGoToAnalyze: onGoToAnalyze)
                    else
                      ..._buildInsightsContent(context, result),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  List<Widget> _buildInsightsContent(
    BuildContext context,
    SpamAnalysisResult result,
  ) {
    final accent = result.isSpam ? AppColors.spamDanger : AppColors.safeSuccess;

    return <Widget>[
      // Resumen ejecutivo del correo analizado
      AppSurfaceCard(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    result.isSpam
                        ? Icons.gpp_bad_rounded
                        : Icons.verified_user_rounded,
                    color: accent,
                    size: 24,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '${result.resultado} · ${result.probabilidadSpam.toStringAsFixed(1)} %',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: accent,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${result.riskLevelLabel} · ${result.languageLabel}'
                        '${result.tiempoMs > 0 ? ' · ${result.tiempoMs.toStringAsFixed(1)} ms' : ''}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (result.cobertura != null) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              _CoverageRow(coverage: result.cobertura!),
            ],
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.lg),
      // Mapa de calor del texto
      HighlightedEmailCard(
        emailText: result.analyzedText,
        highlightedWords: result.palabrasResaltado.isNotEmpty
            ? result.palabrasResaltado
            : <WordContribution>[
                ...result.palabrasSpam,
                ...result.palabrasNoSpam,
              ],
      ),
      const SizedBox(height: AppSpacing.lg),
      // Barras divergentes por palabra
      WordContributionChart(
        spamWords: result.palabrasSpam,
        hamWords: result.palabrasNoSpam,
      ),
      if (result.desgloseSvm != null) ...<Widget>[
        const SizedBox(height: AppSpacing.lg),
        HyperplaneMeterCard(breakdown: result.desgloseSvm!),
      ],
      const SizedBox(height: AppSpacing.lg),
      _AlertsCard(alerts: result.alertas),
    ];
  }
}

class _EmptyInsightsState extends StatelessWidget {
  const _EmptyInsightsState({required this.onGoToAnalyze});

  final VoidCallback onGoToAnalyze;

  @override
  Widget build(BuildContext context) {
    return AppSurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      child: Column(
        children: <Widget>[
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.pie_chart_outline_rounded,
              color: AppColors.primary,
              size: 30,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Aún no hay un correo analizado',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Analiza un mensaje en la pestaña principal para ver el mapa de calor, el impacto de cada palabra y la distancia al hiperplano SVM.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.xl),
          FilledButton.icon(
            onPressed: onGoToAnalyze,
            icon: const Icon(Icons.shield_outlined, size: 18),
            label: const Text('Ir a Analizar correo'),
          ),
        ],
      ),
    );
  }
}

class _CoverageRow extends StatelessWidget {
  const _CoverageRow({required this.coverage});

  final TextCoverage coverage;

  @override
  Widget build(BuildContext context) {
    final progress = (coverage.porcentajeCobertura / 100).clamp(0.0, 1.0);
    final barColor = coverage.confianzaLimitada
        ? AppColors.warning
        : AppColors.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Cobertura vocabulario TF-IDF',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              '${coverage.palabrasConocidas}/${coverage.totalPalabras} (${coverage.porcentajeCobertura.toStringAsFixed(0)} %)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: barColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 7,
            valueColor: AlwaysStoppedAnimation<Color>(barColor),
          ),
        ),
      ],
    );
  }
}

class _AlertsCard extends StatelessWidget {
  const _AlertsCard({required this.alerts});

  final List<RiskAlert> alerts;

  @override
  Widget build(BuildContext context) {
    return AppSurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Señales estructurales detectadas',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          if (alerts.isEmpty)
            Row(
              children: <Widget>[
                const Icon(
                  Icons.check_circle_outline_rounded,
                  color: AppColors.safeSuccess,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'No se detectaron enlaces acortados, exceso de mayúsculas ni lenguaje de urgencia.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ],
            )
          else
            ...alerts.map((alert) {
              final color = switch (alert.severidad) {
                'alta' => AppColors.spamDanger,
                'media' => AppColors.highRiskOrange,
                _ => AppColors.warning,
              };
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(Icons.flag_rounded, color: color, size: 18),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            alert.titulo,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: color,
                            ),
                          ),
                          Text(
                            alert.detalle,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}
