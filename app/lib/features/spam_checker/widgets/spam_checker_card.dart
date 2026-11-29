import 'package:flutter/material.dart';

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
    this.errorText,
    this.isLoading = false,
  });

  final TextEditingController textController;
  final VoidCallback onAnalyze;
  final ValueChanged<String>? onTextChanged;
  final String? errorText;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AppSurfaceCard(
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
          const SizedBox(height: AppSpacing.xl),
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
