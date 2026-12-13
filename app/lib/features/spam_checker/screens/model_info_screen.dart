import 'package:flutter/material.dart';

import '../../../core/controllers/theme_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_brand_header.dart';
import '../../../core/widgets/app_surface_card.dart';
import '../controllers/spam_checker_controller.dart';
import '../models/model_info.dart';
import '../widgets/confusion_matrix_card.dart';

/// Sección 3: Ficha técnica del SVM, matriz de confusión, comparativa y tema.
class ModelInfoScreen extends StatelessWidget {
  const ModelInfoScreen({
    super.key,
    required this.controller,
    required this.themeController,
  });

  final SpamCheckerController controller;
  final ThemeController themeController;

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
            listenable: Listenable.merge(<Listenable>[
              controller,
              themeController,
            ]),
            builder: (BuildContext context, Widget? _) {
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
                    AppBrandHeader(
                      title: 'Modelo IA (SVM)',
                      trailing: IconButton(
                        onPressed: controller.isLoadingModelInfo
                            ? null
                            : () {
                                controller.checkServerHealth();
                                controller.loadModelInfo(forceRefresh: true);
                              },
                        tooltip: 'Actualizar métricas',
                        icon: const Icon(Icons.refresh_rounded),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    _buildModelBody(context),
                    const SizedBox(height: AppSpacing.lg),
                    _AppearanceCard(themeController: themeController),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildModelBody(BuildContext context) {
    if (controller.isLoadingModelInfo && controller.modelInfo == null) {
      return const AppSurfaceCard(
        padding: EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          children: <Widget>[
            CircularProgressIndicator(),
            SizedBox(height: AppSpacing.md),
            Text('Cargando métricas reales del modelo SVM...'),
          ],
        ),
      );
    }

    if (controller.modelInfoError != null && controller.modelInfo == null) {
      return AppSurfaceCard(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          children: <Widget>[
            const Icon(
              Icons.cloud_off_rounded,
              color: AppColors.warning,
              size: 36,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              controller.modelInfoError!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: () => controller.loadModelInfo(forceRefresh: true),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Reintentar conexión'),
            ),
          ],
        ),
      );
    }

    final info = controller.modelInfo;
    if (info == null) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _TechnicalSpecsCard(info: info),
        const SizedBox(height: AppSpacing.lg),
        ConfusionMatrixCard(matrix: info.matrizConfusion),
        const SizedBox(height: AppSpacing.lg),
        _BilingualAccuracyCard(info: info),
        const SizedBox(height: AppSpacing.lg),
        if (info.comparativaModelos.isNotEmpty) ...<Widget>[
          _AlgorithmComparisonCard(items: info.comparativaModelos),
          const SizedBox(height: AppSpacing.lg),
        ],
        _GlobalVocabularyCard(
          spamWords: info.topPalabrasSpam,
          hamWords: info.topPalabrasNoSpam,
        ),
      ],
    );
  }
}

class _AppearanceCard extends StatelessWidget {
  const _AppearanceCard({
    required this.themeController,
  });

  final ThemeController themeController;

  @override
  Widget build(BuildContext context) {
    return AppSurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: <Widget>[
          Icon(
            themeController.isDarkMode
                ? Icons.dark_mode_rounded
                : Icons.light_mode_rounded,
            color: AppColors.primary,
            size: 22,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  themeController.isDarkMode ? 'Modo oscuro' : 'Modo claro',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontSize: 15,
                  ),
                ),
                Text(
                  'Cambia la apariencia visual de la aplicación',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: themeController.isDarkMode,
            activeTrackColor: AppColors.primary,
            onChanged: themeController.setDarkMode,
          ),
        ],
      ),
    );
  }
}

class _TechnicalSpecsCard extends StatelessWidget {
  const _TechnicalSpecsCard({required this.info});

  final ModelInfo info;

  @override
  Widget build(BuildContext context) {
    return AppSurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Ficha técnica del modelo',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Parámetros reales extraídos del modelo entrenado (${info.tipoModelo}, kernel ${info.kernel}).',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: AppSpacing.sm,
            crossAxisSpacing: AppSpacing.sm,
            childAspectRatio: 2.2,
            children: <Widget>[
              _StatBox(
                label: 'Vocabulario TF-IDF',
                value: '${info.tamanoVocabulario}',
                color: AppColors.primary,
              ),
              _StatBox(
                label: 'Vectores de soporte',
                value: '${info.totalVectoresSoporte}',
                color: AppColors.primary,
              ),
              _StatBox(
                label: 'Soporte No Spam / Spam',
                value:
                    '${info.vectoresSoporteNoSpam} / ${info.vectoresSoporteSpam}',
                color: AppColors.safeSuccess,
              ),
              _StatBox(
                label: 'Sesgo (intercept)',
                value: info.intercept.toStringAsFixed(4),
                color: AppColors.warning,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkInputFill : AppColors.inputFill,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(
          color: isDark ? AppColors.darkCardBorder : AppColors.cardBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _BilingualAccuracyCard extends StatelessWidget {
  const _BilingualAccuracyCard({required this.info});

  final ModelInfo info;

  @override
  Widget build(BuildContext context) {
    return AppSurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Precisión bilingüe del SVM',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          _HorizontalBarRow(
            label: 'General',
            percent: info.accuracyGeneral,
            color: AppColors.primary,
          ),
          const SizedBox(height: AppSpacing.sm),
          _HorizontalBarRow(
            label: 'Inglés (Enron)',
            percent: info.accuracyIngles,
            color: AppColors.safeSuccess,
          ),
          const SizedBox(height: AppSpacing.sm),
          _HorizontalBarRow(
            label: 'Español (SpaPhish + Ham)',
            percent: info.accuracyEspanol,
            color: AppColors.warning,
          ),
        ],
      ),
    );
  }
}

class _AlgorithmComparisonCard extends StatelessWidget {
  const _AlgorithmComparisonCard({required this.items});

  final List<ModelComparisonItem> items;

  @override
  Widget build(BuildContext context) {
    return AppSurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Comparativa de algoritmos',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Evaluados con el mismo conjunto bilingüe de prueba.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),
          ...items.asMap().entries.map((entry) {
            final isTop = entry.key == 0;
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _HorizontalBarRow(
                label: entry.value.modelo,
                percent: entry.value.accuracy,
                color: isTop ? AppColors.primary : AppColors.textHint,
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _HorizontalBarRow extends StatelessWidget {
  const _HorizontalBarRow({
    required this.label,
    required this.percent,
    required this.color,
  });

  final String label;
  final double percent;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final normalized = (percent / 100).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              '${percent.toStringAsFixed(1)} %',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: normalized),
            duration: const Duration(milliseconds: 550),
            curve: Curves.easeOutCubic,
            builder: (BuildContext context, double value, Widget? _) {
              return LinearProgressIndicator(
                value: value,
                minHeight: 8,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _GlobalVocabularyCard extends StatelessWidget {
  const _GlobalVocabularyCard({
    required this.spamWords,
    required this.hamWords,
  });

  final List<GlobalWordWeight> spamWords;
  final List<GlobalWordWeight> hamWords;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AppSurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Palabras más influyentes del modelo',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Mayor peso hacia Spam',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.spamDanger,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: spamWords.take(8).map((word) {
              return _WordWeightPill(
                label: '${word.palabra} (+${word.peso.toStringAsFixed(1)})',
                color: AppColors.spamDanger,
                isDark: isDark,
              );
            }).toList(growable: false),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Mayor peso hacia No Spam',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.safeSuccess,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: hamWords.take(8).map((word) {
              return _WordWeightPill(
                label: '${word.palabra} (${word.peso.toStringAsFixed(1)})',
                color: AppColors.safeSuccess,
                isDark: isDark,
              );
            }).toList(growable: false),
          ),
        ],
      ),
    );
  }
}

class _WordWeightPill extends StatelessWidget {
  const _WordWeightPill({
    required this.label,
    required this.color,
    required this.isDark,
  });

  final String label;
  final Color color;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.2 : 0.1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isDark ? AppColors.darkTextPrimary : color,
        ),
      ),
    );
  }
}
