import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

/// Correo de ejemplo listo para cargar con un toque.
class SampleEmailPreset {
  const SampleEmailPreset({
    required this.label,
    required this.icon,
    required this.content,
  });

  final String label;
  final IconData icon;
  final String content;
}

/// Barra horizontal de ejemplos rápidos en español e inglés.
class SampleEmailChips extends StatelessWidget {
  const SampleEmailChips({
    super.key,
    required this.onSelectSample,
    this.enabled = true,
  });

  final ValueChanged<String> onSelectSample;
  final bool enabled;

  static const List<SampleEmailPreset> presets = <SampleEmailPreset>[
    SampleEmailPreset(
      label: 'Phishing bancario',
      icon: Icons.account_balance_outlined,
      content:
          'URGENTE: Su cuenta bancaria será bloqueada en 24 horas. '
          'Verifique su identidad de inmediato haciendo clic aquí: http://bit.ly/verificar-cuenta',
    ),
    SampleEmailPreset(
      label: 'Premio falso',
      icon: Icons.card_giftcard_outlined,
      content:
          '¡Felicidades! Has ganado un iPhone gratis. Haz clic aquí ahora mismo '
          'para reclamar tu premio exclusivo antes de que expire la oferta.',
    ),
    SampleEmailPreset(
      label: 'Correo laboral',
      icon: Icons.work_outline_rounded,
      content:
          'Hola equipo, mañana a las 10:00 revisaremos el avance del proyecto '
          'de inteligencia artificial. Gracias por enviar sus comentarios.',
    ),
    SampleEmailPreset(
      label: 'Spam en inglés',
      icon: Icons.language_rounded,
      content:
          'Congratulations! You have won a FREE cruise and \$500 gift card. '
          'Click here immediately to claim your prize now!',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Prueba rápida con ejemplos',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: presets.map((preset) {
              return Padding(
                padding: const EdgeInsets.only(right: AppSpacing.sm),
                child: ActionChip(
                  onPressed: enabled ? () => onSelectSample(preset.content) : null,
                  avatar: Icon(
                    preset.icon,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  label: Text(
                    preset.label,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  backgroundColor: isDark
                      ? AppColors.darkInputFill
                      : AppColors.primarySoft,
                  side: BorderSide(
                    color: isDark
                        ? AppColors.darkInputBorder
                        : AppColors.primary.withValues(alpha: 0.2),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              );
            }).toList(growable: false),
          ),
        ),
      ],
    );
  }
}
