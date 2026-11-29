import 'package:flutter/material.dart';

/// Paleta de colores centralizada de la aplicación.
///
/// Todos los widgets y temas deben consumir estos tokens en lugar de definir
/// colores literales, facilitando cambios de marca y soporte futuro de modo oscuro.
abstract final class AppColors {
  // Marca / Acento principal
  static const Color primary = Color(0xFF1E5CE6);
  static const Color primaryPressed = Color(0xFF1749BD);
  static const Color primaryDisabled = Color(0xFF93B4F5);
  static const Color onPrimary = Color(0xFFFFFFFF);

  // Superficies y fondos (Modo Claro)
  static const Color scaffoldBackground = Color(0xFFF7F9FC);
  static const Color cardSurface = Color(0xFFFFFFFF);
  static const Color inputFill = Color(0xFFF8FAFC);

  // Bordes y sombras
  static const Color cardBorder = Color(0xFFE5E7EB);
  static const Color inputBorder = Color(0xFFCBD5E1);
  static const Color inputBorderFocused = primary;
  static const Color cardShadow = Color(0x0D0F172A);

  // Tipografía
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF4B5563);
  static const Color textHint = Color(0xFF6B7280);

  // Estados semánticos (resultados de análisis y errores)
  static const Color spamDanger = Color(0xFFDC2626);
  static const Color spamDangerBackground = Color(0xFFFEF2F2);
  static const Color spamDangerBorder = Color(0xFFFECACA);

  static const Color safeSuccess = Color(0xFF16A34A);
  static const Color safeSuccessBackground = Color(0xFFF0FDF4);
  static const Color safeSuccessBorder = Color(0xFFBBF7D0);

  static const Color warning = Color(0xFFD97706);
  static const Color warningBackground = Color(0xFFFFFBEB);
  static const Color warningBorder = Color(0xFFFDE68A);
}
