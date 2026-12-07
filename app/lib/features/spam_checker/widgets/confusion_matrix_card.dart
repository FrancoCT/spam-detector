import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_surface_card.dart';
import '../models/model_info.dart';

/// Matriz de confusión 2×2 interactiva tipo mapa de calor con métricas por clase.
class ConfusionMatrixCard extends StatefulWidget {
  const ConfusionMatrixCard({
    super.key,
    required this.matrix,
  });

  final ConfusionMatrixData matrix;

  @override
  State<ConfusionMatrixCard> createState() => _ConfusionMatrixCardState();
}

enum _MatrixQuadrant { vn, fp, fn, vp }

class _ConfusionMatrixCardState extends State<ConfusionMatrixCard> {
  _MatrixQuadrant _selected = _MatrixQuadrant.vp;

  @override
  Widget build(BuildContext context) {
    final m = widget.matrix;
    final total = m.totalPruebas > 0 ? m.totalPruebas : 1;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Matriz de confusión (${m.totalPruebas} pruebas)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Toca cualquier cuadrante para ver qué significa en la clasificación real vs. predicha.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),
          // Encabezados de columna (Predicho)
          Row(
            children: <Widget>[
              const SizedBox(width: 68),
              Expanded(
                child: Text(
                  'Pred: No Spam',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Pred: Spam',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          // Fila 1: Real No Spam
          Row(
            children: <Widget>[
              SizedBox(
                width: 68,
                child: Text(
                  'Real:\nNo Spam',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Expanded(
                child: _MatrixCell(
                  code: 'VN',
                  count: m.verdaderosNegativos,
                  percent: (m.verdaderosNegativos / total) * 100,
                  baseColor: AppColors.safeSuccess,
                  isHighlight: true,
                  isSelected: _selected == _MatrixQuadrant.vn,
                  onTap: () => setState(() => _selected = _MatrixQuadrant.vn),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _MatrixCell(
                  code: 'FP',
                  count: m.falsosPositivos,
                  percent: (m.falsosPositivos / total) * 100,
                  baseColor: AppColors.warning,
                  isHighlight: false,
                  isSelected: _selected == _MatrixQuadrant.fp,
                  onTap: () => setState(() => _selected = _MatrixQuadrant.fp),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          // Fila 2: Real Spam
          Row(
            children: <Widget>[
              SizedBox(
                width: 68,
                child: Text(
                  'Real:\nSpam',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Expanded(
                child: _MatrixCell(
                  code: 'FN',
                  count: m.falsosNegativos,
                  percent: (m.falsosNegativos / total) * 100,
                  baseColor: AppColors.spamDanger,
                  isHighlight: false,
                  isSelected: _selected == _MatrixQuadrant.fn,
                  onTap: () => setState(() => _selected = _MatrixQuadrant.fn),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _MatrixCell(
                  code: 'VP',
                  count: m.verdaderosPositivos,
                  percent: (m.verdaderosPositivos / total) * 100,
                  baseColor: AppColors.primary,
                  isHighlight: true,
                  isSelected: _selected == _MatrixQuadrant.vp,
                  onTap: () => setState(() => _selected = _MatrixQuadrant.vp),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _buildSelectedExplanation(context, m),
          const SizedBox(height: AppSpacing.md),
          // Métricas derivadas por clase
          Row(
            children: <Widget>[
              Expanded(
                child: _ClassMetricSummary(
                  title: 'Clase No Spam',
                  metrics: m.metricasNoSpam,
                  accent: AppColors.safeSuccess,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _ClassMetricSummary(
                  title: 'Clase Spam',
                  metrics: m.metricasSpam,
                  accent: AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedExplanation(
    BuildContext context,
    ConfusionMatrixData m,
  ) {
    final (String title, String desc, Color color) = switch (_selected) {
      _MatrixQuadrant.vn => (
        'Verdaderos Negativos (${m.verdaderosNegativos})',
        'Correos legítimos correctamente identificados como No Spam.',
        AppColors.safeSuccess,
      ),
      _MatrixQuadrant.fp => (
        'Falsos Positivos (${m.falsosPositivos})',
        'Correos legítimos marcados por error como Spam (falsas alarmas).',
        AppColors.warning,
      ),
      _MatrixQuadrant.fn => (
        'Falsos Negativos (${m.falsosNegativos})',
        'Correos de Spam que el modelo no logró detener y clasificó como seguros.',
        AppColors.spamDanger,
      ),
      _MatrixQuadrant.vp => (
        'Verdaderos Positivos (${m.verdaderosPositivos})',
        'Correos de Spam detectados y bloqueados correctamente por el SVM.',
        AppColors.primary,
      ),
    };

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(desc, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _MatrixCell extends StatelessWidget {
  const _MatrixCell({
    required this.code,
    required this.count,
    required this.percent,
    required this.baseColor,
    required this.isHighlight,
    required this.isSelected,
    required this.onTap,
  });

  final String code;
  final int count;
  final double percent;
  final Color baseColor;
  final bool isHighlight;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fillAlpha = isHighlight
        ? (isDark ? 0.32 : 0.18)
        : (isDark ? 0.18 : 0.10);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: baseColor.withValues(alpha: fillAlpha),
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          border: Border.all(
            color: isSelected ? baseColor : baseColor.withValues(alpha: 0.3),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: <Widget>[
            Text(
              code,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: baseColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              ),
            ),
            Text(
              '${percent.toStringAsFixed(1)} %',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _ClassMetricSummary extends StatelessWidget {
  const _ClassMetricSummary({
    required this.title,
    required this.metrics,
    required this.accent,
  });

  final String title;
  final ClassMetrics metrics;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkInputFill : AppColors.inputFill,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(
          color: isDark ? AppColors.darkCardBorder : AppColors.cardBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Precision: ${metrics.precision.toStringAsFixed(0)} %\n'
            'Recall: ${metrics.recall.toStringAsFixed(0)} %\n'
            'F1-Score: ${metrics.f1Score.toStringAsFixed(0)} %',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.5),
          ),
        ],
      ),
    );
  }
}
