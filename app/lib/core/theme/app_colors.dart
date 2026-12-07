import 'package:flutter/material.dart';

/// Paleta de colores centralizada de la aplicación (Modo Claro y Modo Oscuro).
///
/// Todos los widgets y temas consumen estos tokens para mantener coherencia
/// visual con el azul de marca principal.
abstract final class AppColors {
  // Marca / Acento principal
  static const Color primary = Color(0xFF1E5CE6);
  static const Color primaryPressed = Color(0xFF1749BD);
  static const Color primaryDisabled = Color(0xFF93B4F5);
  static const Color primarySoft = Color(0xFFEFF4FF);
  static const Color primarySoftDark = Color(0xFF172554);
  static const Color onPrimary = Color(0xFFFFFFFF);

  // Superficies y fondos (Modo Claro)
  static const Color scaffoldBackground = Color(0xFFF7F9FC);
  static const Color cardSurface = Color(0xFFFFFFFF);
  static const Color inputFill = Color(0xFFF8FAFC);

  // Superficies y fondos (Modo Oscuro)
  static const Color darkScaffoldBackground = Color(0xFF0B1120);
  static const Color darkCardSurface = Color(0xFF111827);
  static const Color darkInputFill = Color(0xFF1E293B);
  static const Color darkCardBorder = Color(0xFF1F2937);
  static const Color darkInputBorder = Color(0xFF334155);

  // Bordes y sombras
  static const Color cardBorder = Color(0xFFE5E7EB);
  static const Color inputBorder = Color(0xFFCBD5E1);
  static const Color inputBorderFocused = primary;
  static const Color cardShadow = Color(0x0D0F172A);
  static const Color darkCardShadow = Color(0x40000000);

  // Barra de navegación inferior curva (dock oscuro flotante + acento índigo)
  static const Color navBarBackground = Color(0xFF11131C);
  static const Color navBarDarkBackground = Color(0xFF171E33);
  static const Color navBarAccent = Color(0xFF4F46E5);
  static const Color navBarInactiveIcon = Color(0xFF94A3B8);
  static const Color navBarShadow = Color(0x330F172A);

  // Tipografía (Modo Claro)
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF4B5563);
  static const Color textHint = Color(0xFF6B7280);

  // Tipografía (Modo Oscuro)
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFFCBD5E1);
  static const Color darkTextHint = Color(0xFF94A3B8);

  // Estados semánticos (resultados de análisis y alertas)
  static const Color spamDanger = Color(0xFFDC2626);
  static const Color spamDangerBackground = Color(0xFFFEF2F2);
  static const Color spamDangerBackgroundDark = Color(0xFF2B1419);
  static const Color spamDangerBorder = Color(0xFFFECACA);
  static const Color spamDangerBorderDark = Color(0xFF7F1D1D);

  static const Color highRiskOrange = Color(0xFFEA580C);
  static const Color highRiskBackground = Color(0xFFFFF7ED);
  static const Color highRiskBackgroundDark = Color(0xFF2B190E);

  static const Color safeSuccess = Color(0xFF16A34A);
  static const Color safeSuccessBackground = Color(0xFFF0FDF4);
  static const Color safeSuccessBackgroundDark = Color(0xFF0F241A);
  static const Color safeSuccessBorder = Color(0xFFBBF7D0);
  static const Color safeSuccessBorderDark = Color(0xFF166534);

  static const Color warning = Color(0xFFD97706);
  static const Color warningBackground = Color(0xFFFFFBEB);
  static const Color warningBackgroundDark = Color(0xFF2B210E);
  static const Color warningBorder = Color(0xFFFDE68A);
  static const Color warningBorderDark = Color(0xFF92400E);
}
