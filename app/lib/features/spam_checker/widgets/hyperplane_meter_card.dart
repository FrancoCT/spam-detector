import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_surface_card.dart';
import '../models/spam_analysis_result.dart';

/// Visualizador de la distancia al hiperplano lineal f(x) = w·x + b del SVM.
class HyperplaneMeterCard extends StatelessWidget {
  const HyperplaneMeterCard({
    super.key,
    required this.breakdown,
  });

  final SvmBreakdown breakdown;

  @override
  Widget build(BuildContext context) {
    final isSpamSide = breakdown.distanciaHiperplano >= 0;
    final pointColor = isSpamSide
        ? AppColors.spamDanger
        : AppColors.safeSuccess;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Normaliza la posición del punto en un rango visual de [-2.5, +2.5]
    final normalized = ((breakdown.distanciaHiperplano + 2.5) / 5.0).clamp(
      0.04,
      0.96,
    );

    return AppSurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Cálculo del hiperplano SVM',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Posición del correo respecto a la frontera de decisión (0.0). Negativo = No Spam, Positivo = Spam.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            height: 56,
            child: CustomPaint(
              painter: _HyperplaneAxisPainter(
                normalizedPosition: normalized,
                pointColor: pointColor,
                isDark: isDark,
              ),
            ),
          ),
          const Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '−2.5 Seguro',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.safeSuccess,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  '0.0 Frontera',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ),
              Expanded(
                child: Text(
                  '+2.5 Spam',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.spamDanger,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: <Widget>[
              Expanded(
                child: _FormulaMetricTile(
                  label: 'Sesgo base (b)',
                  value: _formatSigned(breakdown.sesgoIntercept),
                  accent: AppColors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _FormulaMetricTile(
                  label: 'Aporte Spam (+)',
                  value: _formatSigned(breakdown.sumaProSpam),
                  accent: AppColors.spamDanger,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: <Widget>[
              Expanded(
                child: _FormulaMetricTile(
                  label: 'Aporte No Spam (−)',
                  value: _formatSigned(breakdown.sumaProNoSpam),
                  accent: AppColors.safeSuccess,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _FormulaMetricTile(
                  label: 'Distancia f(x)',
                  value: _formatSigned(breakdown.distanciaHiperplano),
                  accent: pointColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _formatSigned(double value) {
    final prefix = value > 0 ? '+' : '';
    return '$prefix${value.toStringAsFixed(3)}';
  }
}

class _FormulaMetricTile extends StatelessWidget {
  const _FormulaMetricTile({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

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
            style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11.5),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _HyperplaneAxisPainter extends CustomPainter {
  const _HyperplaneAxisPainter({
    required this.normalizedPosition,
    required this.pointColor,
    required this.isDark,
  });

  final double normalizedPosition;
  final Color pointColor;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final centerY = size.height / 2;
    final barHeight = 14.0;
    final fullRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, centerY - barHeight / 2, size.width, barHeight),
      const Radius.circular(7),
    );

    // Gradiente de zona segura -> margen -> zona spam
    final bgPaint = Paint()
      ..shader = LinearGradient(
        colors: <Color>[
          AppColors.safeSuccess.withValues(alpha: isDark ? 0.45 : 0.28),
          AppColors.warning.withValues(alpha: isDark ? 0.35 : 0.22),
          AppColors.spamDanger.withValues(alpha: isDark ? 0.45 : 0.28),
        ],
        stops: const <double>[0.0, 0.5, 1.0],
      ).createShader(fullRect.outerRect);
    canvas.drawRRect(fullRect, bgPaint);

    // Marcas de margen (-1 y +1) en 30 % y 70 %
    final marginPaint = Paint()
      ..color = (isDark ? AppColors.darkTextHint : AppColors.textHint)
          .withValues(alpha: 0.45)
      ..strokeWidth = 1.2;
    for (final factor in const <double>[0.3, 0.7]) {
      final x = size.width * factor;
      canvas.drawLine(
        Offset(x, centerY - 12),
        Offset(x, centerY + 12),
        marginPaint,
      );
    }

    // Línea central del hiperplano (0.0)
    final zeroX = size.width / 2;
    final zeroPaint = Paint()
      ..color = isDark ? AppColors.darkTextPrimary : AppColors.textPrimary
      ..strokeWidth = 2.0;
    canvas.drawLine(
      Offset(zeroX, centerY - 18),
      Offset(zeroX, centerY + 18),
      zeroPaint,
    );

    // Punto del correo analizado
    final pointX = size.width * normalizedPosition;
    canvas.drawCircle(
      Offset(pointX, centerY),
      13,
      Paint()..color = pointColor.withValues(alpha: 0.25),
    );
    canvas.drawCircle(
      Offset(pointX, centerY),
      8,
      Paint()..color = pointColor,
    );
    canvas.drawCircle(
      Offset(pointX, centerY),
      3.5,
      Paint()..color = AppColors.onPrimary,
    );
  }

  @override
  bool shouldRepaint(covariant _HyperplaneAxisPainter oldDelegate) {
    return oldDelegate.normalizedPosition != normalizedPosition ||
        oldDelegate.pointColor != pointColor ||
        oldDelegate.isDark != isDark;
  }
}
