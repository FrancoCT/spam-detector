import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Elemento de destino para [CurvedBottomNavBar].
class CurvedNavItem {
  const CurvedNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
}

/// Barra de navegación inferior móvil con muesca circular concéntrica y botón elevado.
class CurvedBottomNavBar extends StatelessWidget {
  const CurvedBottomNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.accentColor = AppColors.navBarAccent,
  }) : assert(items.length >= 2, 'Se requieren al menos 2 secciones.');

  final List<CurvedNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final Color accentColor;

  static const double _barHeight = 68;
  static const double _fabSize = 48;
  static const double _fabGap = 6;
  static const double _topOverflow = 21;
  static const double _horizontalSlotInset = 18;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dockColor = isDark
        ? AppColors.navBarDarkBackground
        : AppColors.navBarBackground;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: SizedBox(
          height: _barHeight + _topOverflow,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: currentIndex.toDouble()),
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            builder: (BuildContext context, double animatedIndex, Widget? _) {
              return LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final width = constraints.maxWidth;
                  final usableWidth = width - (_horizontalSlotInset * 2);
                  final slotWidth = usableWidth / items.length;
                  final activeCenterX =
                      _horizontalSlotInset +
                      ((animatedIndex + 0.5) * slotWidth);
                  final circleCenterYInDock = (_fabSize / 2) - _topOverflow;

                  return Stack(
                    clipBehavior: Clip.none,
                    children: <Widget>[
                      // Dock oscuro con muesca circular exactamente concéntrica al botón
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: _barHeight,
                        child: CustomPaint(
                          painter: _CurvedDockPainter(
                            centerX: activeCenterX,
                            circleCenterY: circleCenterYInDock,
                            notchRadius: (_fabSize / 2) + _fabGap,
                            dockColor: dockColor,
                            shadowColor: AppColors.navBarShadow,
                          ),
                        ),
                      ),
                      // Botón circular elevado del ítem activo
                      Positioned(
                        left: activeCenterX - (_fabSize / 2),
                        top: 0,
                        width: _fabSize,
                        height: _fabSize,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: accentColor,
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color: accentColor.withValues(alpha: 0.30),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Icon(
                              items[currentIndex].activeIcon,
                              color: AppColors.onPrimary,
                              size: 23,
                            ),
                          ),
                        ),
                      ),
                      // Áreas táctiles, íconos inactivos y etiquetas alineadas con cada slot
                      Positioned(
                        left: _horizontalSlotInset,
                        right: _horizontalSlotInset,
                        bottom: 0,
                        height: _barHeight,
                        child: Row(
                          children: List<Widget>.generate(items.length, (index) {
                            final item = items[index];
                            final isSelected = index == currentIndex;
                            return Expanded(
                              child: Semantics(
                                button: true,
                                selected: isSelected,
                                label: item.label,
                                child: InkWell(
                                  onTap: () => onTap(index),
                                  borderRadius: BorderRadius.circular(20),
                                  splashColor: accentColor.withValues(alpha: 0.16),
                                  highlightColor: Colors.transparent,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: <Widget>[
                                      if (!isSelected) ...<Widget>[
                                        Icon(
                                          item.icon,
                                          color: AppColors.navBarInactiveIcon,
                                          size: 22,
                                        ),
                                        const SizedBox(height: 5),
                                      ],
                                      Padding(
                                        padding: const EdgeInsets.only(bottom: 9),
                                        child: Text(
                                          item.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: isSelected
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: isSelected
                                                ? AppColors.onPrimary
                                                : AppColors.navBarInactiveIcon,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CurvedDockPainter extends CustomPainter {
  const _CurvedDockPainter({
    required this.centerX,
    required this.circleCenterY,
    required this.notchRadius,
    required this.dockColor,
    required this.shadowColor,
  });

  final double centerX;
  final double circleCenterY;
  final double notchRadius;
  final Color dockColor;
  final Color shadowColor;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;
    const cornerRadius = 22.0;

    if (width <= cornerRadius * 2 || height <= cornerRadius) {
      return;
    }

    // Radio de las esquinas tangentes (filetes) que unen el borde superior con el arco circular
    var filletRadius = 11.0;
    final maxSideRoom = math.min(
      centerX - cornerRadius,
      width - cornerRadius - centerX,
    );

    // Calculamos la tangencia exacta entre el arco del hueco (notchRadius) y el filete (filletRadius)
    double computeDx(double r) {
      final sumR = notchRadius + r;
      final dy = r - circleCenterY;
      final radicand = (sumR * sumR) - (dy * dy);
      return radicand > 0 ? math.sqrt(radicand) : notchRadius;
    }

    var dx = computeDx(filletRadius);
    if (dx > maxSideRoom && maxSideRoom > notchRadius) {
      // Ajusta suavemente el radio del filete si la pantalla es muy angosta
      filletRadius = 4.0;
      dx = math.min(computeDx(filletRadius), maxSideRoom);
    }

    final sumR = notchRadius + filletRadius;
    final dy = filletRadius - circleCenterY;
    final t = notchRadius / sumR;

    final p1 = Offset(centerX - (dx * t), circleCenterY + (dy * t));
    final p2 = Offset(centerX + (dx * t), circleCenterY + (dy * t));
    final notchStartX = (centerX - dx).clamp(cornerRadius, width - cornerRadius);
    final notchEndX = (centerX + dx).clamp(cornerRadius, width - cornerRadius);

    final path = Path()
      ..moveTo(0, cornerRadius)
      ..quadraticBezierTo(0, 0, cornerRadius, 0)
      ..lineTo(notchStartX, 0)
      // Curva tangente izquierda entrando al hueco
      ..arcToPoint(
        p1,
        radius: Radius.circular(filletRadius),
        clockwise: true,
      )
      // Arco circular exacto concéntrico al botón elevado
      ..arcToPoint(
        p2,
        radius: Radius.circular(notchRadius),
        clockwise: false,
      )
      // Curva tangente derecha saliendo hacia el borde superior
      ..arcToPoint(
        Offset(notchEndX, 0),
        radius: Radius.circular(filletRadius),
        clockwise: true,
      )
      ..lineTo(width - cornerRadius, 0)
      ..quadraticBezierTo(width, 0, width, cornerRadius)
      ..lineTo(width, height - cornerRadius)
      ..quadraticBezierTo(width, height, width - cornerRadius, height)
      ..lineTo(cornerRadius, height)
      ..quadraticBezierTo(0, height, 0, height - cornerRadius)
      ..close();

    canvas.drawShadow(path, shadowColor, 12, true);
    final paint = Paint()
      ..color = dockColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CurvedDockPainter oldDelegate) {
    return oldDelegate.centerX != centerX ||
        oldDelegate.circleCenterY != circleCenterY ||
        oldDelegate.notchRadius != notchRadius ||
        oldDelegate.dockColor != dockColor;
  }
}
