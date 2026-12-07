import '../models/model_info.dart';
import '../models/spam_analysis_result.dart';

/// Contrato abstracto para analizar correos y consultar métricas del modelo.
abstract interface class SpamAnalyzerRepository {
  /// Envía el texto de un correo y retorna la clasificación + explicabilidad SVM.
  Future<SpamAnalysisResult> analyzeEmail(String emailText);

  /// Envía varios correos en lote y retorna sus análisis ordenados.
  Future<List<SpamAnalysisResult>> analyzeBatch(List<String> emailTexts);

  /// Obtiene la ficha técnica, matriz de confusión y comparativa del modelo.
  Future<ModelInfo> fetchModelInfo();

  /// Verifica si el servicio de análisis responde correctamente.
  Future<bool> checkHealth();
}
