import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_surface_card.dart';
import '../models/spam_analysis_result.dart';

/// Mapa de calor interactivo sobre el correo original.
///
/// Resalta las palabras que influyeron en la decisión del SVM y permite tocar
/// cualquiera de ellas para inspeccionar su TF-IDF, peso y contribución exacta.
class HighlightedEmailCard extends StatefulWidget {
  const HighlightedEmailCard({
    super.key,
    required this.emailText,
    required this.highlightedWords,
  });

  final String emailText;
  final List<WordContribution> highlightedWords;

  @override
  State<HighlightedEmailCard> createState() => _HighlightedEmailCardState();
}

class _HighlightedEmailCardState extends State<HighlightedEmailCard> {
  WordContribution? _selectedWord;

  static final RegExp _tokenSplitter = RegExp(
    r'([A-Za-zÁÉÍÓÚÜÑáéíóúüñ0-9_]+|[^A-Za-zÁÉÍÓÚÜÑáéíóúüñ0-9_]+)',
  );

  @override
  void didUpdateWidget(covariant HighlightedEmailCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.emailText != widget.emailText) {
      _selectedWord = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final wordMap = <String, WordContribution>{
      for (final word in widget.highlightedWords)
        _normalizeToken(word.palabra): word,
    };
    final maxMagnitude = widget.highlightedWords.fold<double>(
      0.01,
      (prev, item) => math.max(prev, item.contribucion.abs()),
    );

    final matches = _tokenSplitter.allMatches(widget.emailText).toList();
    final spans = <InlineSpan>[];

    for (final match in matches) {
      final token = match.group(0) ?? '';
      final normalized = _normalizeToken(token);
      final contribution = wordMap[normalized];

      if (contribution == null || token.trim().length < 2) {
        spans.add(
          TextSpan(
            text: token,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.7),
          ),
        );
        continue;
      }

      final isSpam = contribution.isSpamDirection;
      final baseColor = isSpam ? AppColors.spamDanger : AppColors.safeSuccess;
      final intensity = (contribution.contribucion.abs() / maxMagnitude).clamp(
        0.2,
        1.0,
      );
      final isSelected = _selectedWord?.palabra == contribution.palabra;

      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: GestureDetector(
            onTap: () => setState(() {
              _selectedWord = isSelected ? null : contribution;
            }),
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 1.5),
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
              decoration: BoxDecoration(
                color: baseColor.withValues(
                  alpha: isDark ? 0.18 + (intensity * 0.28) : 0.12 + (intensity * 0.22),
                ),
                borderRadius: BorderRadius.circular(6),
                border: isSelected
                    ? Border.all(color: baseColor, width: 1.5)
                    : null,
              ),
              child: Text(
                token,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: isDark
                      ? AppColors.darkTextPrimary
                      : (isSpam ? AppColors.spamDanger : AppColors.safeSuccess),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return AppSurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Mapa de calor del correo',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Toca una palabra resaltada para inspeccionar su peso en el modelo.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkInputFill : AppColors.inputFill,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              border: Border.all(
                color: isDark ? AppColors.darkCardBorder : AppColors.cardBorder,
              ),
            ),
            child: widget.emailText.trim().isEmpty
                ? Text(
                    'Sin texto disponible para resaltar.',
                    style: Theme.of(context).textTheme.bodySmall,
                  )
                : RichText(text: TextSpan(children: spans)),
          ),
          if (_selectedWord != null) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            _WordInspectorBanner(word: _selectedWord!),
          ],
        ],
      ),
    );
  }

  /// Normaliza tildes y mayúsculas igual que `TfidfVectorizer(strip_accents='unicode')`.
  static String _normalizeToken(String input) {
    return input
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('ñ', 'n');
  }
}

class _WordInspectorBanner extends StatelessWidget {
  const _WordInspectorBanner({required this.word});

  final WordContribution word;

  @override
  Widget build(BuildContext context) {
    final isSpam = word.isSpamDirection;
    final accent = isSpam ? AppColors.spamDanger : AppColors.safeSuccess;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            isSpam ? Icons.trending_up_rounded : Icons.trending_down_rounded,
            color: accent,
            size: 20,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Palabra "${word.palabra}" → ${isSpam ? 'Empuja a Spam' : 'Empuja a No Spam'}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'TF-IDF: ${word.tfidf.toStringAsFixed(3)} · Peso SVM: ${word.pesoSvm.toStringAsFixed(3)} · Aporte: ${word.contribucion >= 0 ? '+' : ''}${word.contribucion.toStringAsFixed(3)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
