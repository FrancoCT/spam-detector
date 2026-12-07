import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Contenedor tipo tarjeta reutilizable adaptable a modo claro y modo oscuro.
class AppSurfaceCard extends StatelessWidget {
  const AppSurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.xl),
    this.backgroundColor,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final resolvedBackground = backgroundColor ??
        (isDark ? AppColors.darkCardSurface : AppColors.cardSurface);
    final resolvedBorder = borderColor ??
        (isDark ? AppColors.darkCardBorder : AppColors.cardBorder);
    final resolvedShadow = isDark
        ? AppColors.darkCardShadow
        : AppColors.cardShadow;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: resolvedBackground,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: resolvedBorder),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: resolvedShadow,
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: padding,
        child: child,
      ),
    );
  }
}
