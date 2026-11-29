/// Funciones puras para limpiar y validar el texto de un correo antes de
/// enviarlo a la API.
abstract final class EmailValidator {
  /// Longitud máxima permitida para evitar cargas excesivas en la API.
  static const int maxLength = 20000;

  /// Limpia espacios iniciales/finales y normaliza saltos de línea.
  static String sanitize(String rawText) {
    return rawText.replaceAll('\r\n', '\n').trim();
  }

  /// Valida el contenido del correo y devuelve un mensaje de error amigable
  /// o `null` si el texto es válido.
  static String? validate(String rawText) {
    final cleaned = sanitize(rawText);
    if (cleaned.isEmpty) {
      return 'Pega el contenido de un correo antes de analizarlo.';
    }
    if (cleaned.length > maxLength) {
      return 'El correo excede el límite permitido de $maxLength caracteres.';
    }
    return null;
  }
}
