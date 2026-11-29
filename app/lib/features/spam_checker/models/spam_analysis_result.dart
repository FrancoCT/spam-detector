import '../../../core/network/api_exception.dart';

/// Resultado tipado del análisis de correo retornado por `/predecir`.
class SpamAnalysisResult {
  const SpamAnalysisResult({
    required this.resultado,
    required this.probabilidadSpam,
  });

  /// Etiqueta devuelta por el modelo (`Spam` o `No Spam`).
  final String resultado;

  /// Probabilidad de spam en porcentaje (`0.0` a `100.0`).
  final double probabilidadSpam;

  /// Indica si el correo fue clasificado como spam.
  bool get isSpam => resultado.trim().toLowerCase() == 'spam';

  /// Probabilidad normalizada en rango `0.0..1.0` para indicadores visuales.
  double get normalizedProbability => (probabilidadSpam / 100).clamp(0.0, 1.0);

  factory SpamAnalysisResult.fromJson(Map<String, dynamic> json) {
    final rawResult = json['resultado'];
    final rawProbability = json['probabilidad_spam'];

    if (rawResult is! String || rawProbability is! num) {
      throw const ApiException(
        message: 'La respuesta del análisis llegó incompleta o con tipos inválidos.',
        type: ApiErrorType.parsing,
      );
    }

    return SpamAnalysisResult(
      resultado: rawResult,
      probabilidadSpam: rawProbability.toDouble(),
    );
  }
}
