import '../models/spam_analysis_result.dart';

/// Contrato abstracto para analizar correos electrónicos.
///
/// Permite intercambiar la implementación (API FastAPI, otra API futura o
/// repositorio mock para pruebas) sin modificar controladores ni widgets.
abstract interface class SpamAnalyzerRepository {
  /// Envía el texto de un correo y retorna la clasificación de spam.
  Future<SpamAnalysisResult> analyzeEmail(String emailText);

  /// Verifica si el servicio de análisis responde correctamente.
  Future<bool> checkHealth();
}
