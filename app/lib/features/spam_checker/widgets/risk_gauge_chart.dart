import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Medidor semicircular animado (0 % a 100 %) para visualizar el riesgo de spam.
class RiskGaugeChart extends StatelessWidget {
  const RiskGaugeChart({
    super.key,
    required this.probabilityPercent,
    required this.riskLevelLabel,
    required this.accentColor,
  });

  final double probabilityPercent;
  final String riskLevelLabel;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final trackColor = isDark
        ? AppColors.darkInputBorder.withValues(alpha: 0.45)
        : AppColors.cardBorder;
    final normalized = (probabilityPercent / 100).clamp(0.0, 1.0);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: normalized),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (BuildContext context, double animatedValue, Widget? _) {
        final animatedPct = (animatedValue * 100).clamp(0.0, 100.0);
        return SizedBox(
          height: 152,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: <Widget>[
              Positioned.fill(
                child: CustomPaint(
                  painter: _RiskGaugePainter(
                    progress: animatedValue,
                    trackColor: trackColor,
                    accentColor: accentColor,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      '${animatedPct.toStringAsFixed(1)} %',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        color: accentColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        riskLevelLabel,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: accentColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RiskGaugePainter extends CustomPainter {
  const _RiskGaugePainter({
    required this.progress,
    required this.trackColor,
    required this.accentColor,
  });

  final double progress;
  final Color trackColor;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 14.0;
    final radius = math.min(size.width / 2 - strokeWidth, size.height - 20);
    final center = Offset(size.width / 2, size.height - 14);
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Arco de fondo
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, math.pi, math.pi, false, trackPaint);

    if (progress <= 0.001) {
      return;
    }

    // Arco de progreso con gradiente semántico verde -> ámbar -> naranja -> rojo
    final gradient = SweepGradient(
      startAngle: math.pi,
      endAngle: math.pi * 2,
      colors: const <Color>[
        AppColors.safeSuccess,
        AppColors.warning,
        AppColors.highRiskOrange,
        AppColors.spamDanger,
      ],
      stops: const <double>[0.0, 0.45, 0.72, 1.0],
    );

    final progressPaint = Paint()
      ..shader = gradient.createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final sweepAngle = math.pi * progress;
    canvas.drawArc(rect, math.pi, sweepAngle, false, progressPaint);

    // Marcador circular brillante al final del progreso
    final tipAngle = math.pi + sweepAngle;
    final tipCenter = Offset(
      center.dx + radius * math.cos(tipAngle),
      center.dy + radius * math.sin(tipAngle),
    );
    canvas.drawCircle(
      tipCenter,
      strokeWidth * 0.56,
      Paint()..color = accentColor,
    );
    canvas.drawCircle(
      tipCenter,
      strokeWidth * 0.28,
      Paint()..color = AppColors.onPrimary,
    );
  }

  @override
  bool shouldRepaint(covariant _RiskGaugePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.accentColor != accentColor;
  }
}
