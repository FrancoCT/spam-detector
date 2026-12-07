import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_surface_card.dart';
import '../models/spam_analysis_result.dart';

/// Gráfico de barras divergentes centrado en 0 que compara las palabras que
/// más empujaron hacia Spam (derecha, rojo) vs. No Spam (izquierda, verde).
class WordContributionChart extends StatelessWidget {
  const WordContributionChart({
    super.key,
    required this.spamWords,
    required this.hamWords,
  });

  final List<WordContribution> spamWords;
  final List<WordContribution> hamWords;

  @override
  Widget build(BuildContext context) {
    final combined = <WordContribution>[
      ...spamWords.take(5),
      ...hamWords.take(5),
    ]..sort(
      (a, b) => b.contribucion.abs().compareTo(a.contribucion.abs()),
    );

    final items = combined.take(8).toList(growable: false);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Impacto por palabra clave',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Cada barra muestra el aporte exacto (TF-IDF × peso SVM) hacia No Spam o Spam.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),
          const Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.xs,
            children: <Widget>[
              _LegendDot(color: AppColors.safeSuccess, label: 'Empuja a No Spam'),
              _LegendDot(color: AppColors.spamDanger, label: 'Empuja a Spam'),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (items.isEmpty)
            Text(
              'No se encontraron palabras con peso significativo en el vocabulario.',
              style: Theme.of(context).textTheme.bodyMedium,
            )
          else
            ..._buildBars(context, items, isDark),
        ],
      ),
    );
  }

  List<Widget> _buildBars(
    BuildContext context,
    List<WordContribution> items,
    bool isDark,
  ) {
    final maxMagnitude = items.fold<double>(
      0.01,
      (prev, item) => math.max(prev, item.contribucion.abs()),
    );
    final trackColor = isDark
        ? AppColors.darkInputFill
        : AppColors.scaffoldBackground;
    final axisColor = isDark ? AppColors.darkInputBorder : AppColors.inputBorder;

    return items.map((item) {
      final isSpam = item.isSpamDirection;
      final ratio = (item.contribucion.abs() / maxMagnitude).clamp(0.06, 1.0);
      final barColor = isSpam ? AppColors.spamDanger : AppColors.safeSuccess;
      final formatted =
          '${item.contribucion >= 0 ? '+' : ''}${item.contribucion.toStringAsFixed(2)}';

      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: <Widget>[
            SizedBox(
              width: 82,
              child: Text(
                item.palabra,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SizedBox(
                height: 18,
                child: LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    final halfWidth = constraints.maxWidth / 2;
                    final barWidth = halfWidth * ratio;

                    return Stack(
                      alignment: Alignment.center,
                      children: <Widget>[
                        Container(
                          height: 12,
                          decoration: BoxDecoration(
                            color: trackColor,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        // Eje central en 0
                        Container(
                          width: 1.5,
                          height: 18,
                          color: axisColor,
                        ),
                        if (isSpam)
                          Positioned(
                            left: halfWidth,
                            child: Container(
                              width: barWidth,
                              height: 12,
                              decoration: BoxDecoration(
                                color: barColor,
                                borderRadius: const BorderRadius.horizontal(
                                  right: Radius.circular(6),
                                ),
                              ),
                            ),
                          )
                        else
                          Positioned(
                            right: halfWidth,
                            child: Container(
                              width: barWidth,
                              height: 12,
                              decoration: BoxDecoration(
                                color: barColor,
                                borderRadius: const BorderRadius.horizontal(
                                  left: Radius.circular(6),
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 48,
              child: Text(
                formatted,
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: barColor,
                ),
              ),
            ),
          ],
        ),
      );
    }).toList(growable: false);
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
