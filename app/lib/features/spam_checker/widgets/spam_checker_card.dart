import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_primary_button.dart';
import '../../../core/widgets/app_surface_card.dart';
import 'email_input_field.dart';

/// Tarjeta principal del formulario para ingresar y analizar un correo.
class SpamCheckerCard extends StatelessWidget {
  const SpamCheckerCard({
    super.key,
    required this.textController,
    required this.onAnalyze,
    this.onTextChanged,
    this.onPasteClipboard,
    this.onClearText,
    this.errorText,
    this.isLoading = false,
  });

  final TextEditingController textController;
  final VoidCallback onAnalyze;
  final ValueChanged<String>? onTextChanged;
  final VoidCallback? onPasteClipboard;
  final VoidCallback? onClearText;
  final String? errorText;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            '¿Recibiste un correo sospechoso?',
            style: textTheme.headlineMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Pega el contenido del mensaje abajo para analizarlo al instante.',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.xl),
          EmailInputField(
            controller: textController,
            enabled: !isLoading,
            errorText: errorText,
            onChanged: onTextChanged,
          ),
          const SizedBox(height: AppSpacing.sm),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: textController,
            builder: (BuildContext context, TextEditingValue value, Widget? _) {
              final trimmed = value.text.trim();
              final words = trimmed.isEmpty
                  ? 0
                  : trimmed.split(RegExp(r'\s+')).length;
              return Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      '$words ${words == 1 ? 'palabra' : 'palabras'} · ${value.text.length} car.',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall,
                    ),
                  ),
                  if (onPasteClipboard != null)
                    TextButton.icon(
                      onPressed: isLoading ? null : onPasteClipboard,
                      icon: const Icon(Icons.content_paste_rounded, size: 16),
                      label: const Text('Pegar'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  if (trimmed.isNotEmpty && onClearText != null)
                    TextButton(
                      onPressed: isLoading ? null : onClearText,
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      child: const Text('Borrar'),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          AppPrimaryButton(
            label: 'Analizar correo',
            loadingLabel: 'Analizando correo...',
            isLoading: isLoading,
            onPressed: onAnalyze,
          ),
        ],
      ),
    );
  }
}
