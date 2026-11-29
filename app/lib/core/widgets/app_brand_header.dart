import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Cabecera de marca reutilizable con insignia de correo y título.
///
/// Acepta un widget [trailing] opcional para incorporar acciones futuras
/// (por ejemplo: historial, cambio de tema o ajustes de servidor).
class AppBrandHeader extends StatelessWidget {
  const AppBrandHeader({
    super.key,
    this.title = 'Verificador de Correo',
    this.trailing,
  });

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: <Widget>[
        Container(
          width: AppSpacing.brandBadgeSize,
          height: AppSpacing.brandBadgeSize,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          ),
          alignment: Alignment.center,
          child: const Icon(
            Icons.mark_email_read_rounded,
            color: AppColors.onPrimary,
            size: 22,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            title,
            style: textTheme.titleMedium,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        ?trailing,
      ],
    );
  }
}
