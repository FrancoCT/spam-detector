import '../../../core/network/api_exception.dart';

/// Métricas por clase (Precision, Recall, F1-Score y soporte).
class ClassMetrics {
  const ClassMetrics({
    required this.precision,
    required this.recall,
    required this.f1Score,
    required this.soporte,
  });

  final double precision;
  final double recall;
  final double f1Score;
  final int soporte;

  factory ClassMetrics.fromJson(Map<String, dynamic> json) {
    return ClassMetrics(
      precision: _asDouble(json['precision']),
      recall: _asDouble(json['recall']),
      f1Score: _asDouble(json['f1_score']),
      soporte: _asInt(json['soporte']),
    );
  }
}

/// Matriz de confusión 2x2 real evaluada sobre el conjunto de prueba.
class ConfusionMatrixData {
  const ConfusionMatrixData({
    required this.verdaderosNegativos,
    required this.falsosPositivos,
    required this.falsosNegativos,
    required this.verdaderosPositivos,
    required this.totalPruebas,
    required this.metricasNoSpam,
    required this.metricasSpam,
  });

  final int verdaderosNegativos;
  final int falsosPositivos;
  final int falsosNegativos;
  final int verdaderosPositivos;
  final int totalPruebas;
  final ClassMetrics metricasNoSpam;
  final ClassMetrics metricasSpam;

  int get totalAciertos => verdaderosNegativos + verdaderosPositivos;

  int get totalErrores => falsosPositivos + falsosNegativos;

  factory ConfusionMatrixData.fromJson(Map<String, dynamic> json) {
    final noSpam = json['metricas_no_spam'];
    final spam = json['metricas_spam'];

    return ConfusionMatrixData(
      verdaderosNegativos: _asInt(json['verdaderos_negativos']),
      falsosPositivos: _asInt(json['falsos_positivos']),
      falsosNegativos: _asInt(json['falsos_negativos']),
      verdaderosPositivos: _asInt(json['verdaderos_positivos']),
      totalPruebas: _asInt(json['total_pruebas']),
      metricasNoSpam: noSpam is Map<String, dynamic>
          ? ClassMetrics.fromJson(noSpam)
          : const ClassMetrics(precision: 0, recall: 0, f1Score: 0, soporte: 0),
      metricasSpam: spam is Map<String, dynamic>
          ? ClassMetrics.fromJson(spam)
          : const ClassMetrics(precision: 0, recall: 0, f1Score: 0, soporte: 0),
    );
  }
}

/// Elemento de comparativa de accuracy entre algoritmos evaluados.
class ModelComparisonItem {
  const ModelComparisonItem({
    required this.modelo,
    required this.accuracy,
  });

  final String modelo;
  final double accuracy;

  factory ModelComparisonItem.fromJson(Map<String, dynamic> json) {
    return ModelComparisonItem(
      modelo: (json['modelo'] ?? '').toString(),
      accuracy: _asDouble(json['accuracy']),
    );
  }
}

/// Palabra con peso global aprendido por el hiperplano SVM.
class GlobalWordWeight {
  const GlobalWordWeight({
    required this.palabra,
    required this.peso,
  });

  final String palabra;
  final double peso;

  factory GlobalWordWeight.fromJson(Map<String, dynamic> json) {
    return GlobalWordWeight(
      palabra: (json['palabra'] ?? '').toString(),
      peso: _asDouble(json['peso']),
    );
  }
}

/// Ficha técnica completa del modelo SVM retornada por `GET /modelo/info`.
class ModelInfo {
  const ModelInfo({
    required this.nombre,
    required this.tipoModelo,
    required this.kernel,
    required this.tamanoVocabulario,
    required this.vectoresSoporteNoSpam,
    required this.vectoresSoporteSpam,
    required this.totalVectoresSoporte,
    required this.intercept,
    required this.accuracyGeneral,
    required this.accuracyEspanol,
    required this.accuracyIngles,
    required this.matrizConfusion,
    required this.comparativaModelos,
    required this.topPalabrasSpam,
    required this.topPalabrasNoSpam,
  });

  final String nombre;
  final String tipoModelo;
  final String kernel;
  final int tamanoVocabulario;
  final int vectoresSoporteNoSpam;
  final int vectoresSoporteSpam;
  final int totalVectoresSoporte;
  final double intercept;
  final double accuracyGeneral;
  final double accuracyEspanol;
  final double accuracyIngles;
  final ConfusionMatrixData matrizConfusion;
  final List<ModelComparisonItem> comparativaModelos;
  final List<GlobalWordWeight> topPalabrasSpam;
  final List<GlobalWordWeight> topPalabrasNoSpam;

  factory ModelInfo.fromJson(Map<String, dynamic> json) {
    final rawMatrix = json['matriz_confusion'];
    if (json['tipo_modelo'] is! String || rawMatrix is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'La información del modelo llegó con un formato inesperado.',
        type: ApiErrorType.parsing,
      );
    }

    return ModelInfo(
      nombre: (json['nombre'] ?? 'Detector de Spam Bilingüe (SVM)').toString(),
      tipoModelo: json['tipo_modelo'] as String,
      kernel: (json['kernel'] ?? 'linear').toString(),
      tamanoVocabulario: _asInt(json['tamano_vocabulario']),
      vectoresSoporteNoSpam: _asInt(json['vectores_soporte_no_spam']),
      vectoresSoporteSpam: _asInt(json['vectores_soporte_spam']),
      totalVectoresSoporte: _asInt(json['total_vectores_soporte']),
      intercept: _asDouble(json['intercept']),
      accuracyGeneral: _asDouble(json['accuracy_general']),
      accuracyEspanol: _asDouble(json['accuracy_espanol']),
      accuracyIngles: _asDouble(json['accuracy_ingles']),
      matrizConfusion: ConfusionMatrixData.fromJson(rawMatrix),
      comparativaModelos: _parseList(
        json['comparativa_modelos'],
        ModelComparisonItem.fromJson,
      ),
      topPalabrasSpam: _parseList(
        json['top_palabras_spam'],
        GlobalWordWeight.fromJson,
      ),
      topPalabrasNoSpam: _parseList(
        json['top_palabras_no_spam'],
        GlobalWordWeight.fromJson,
      ),
    );
  }
}

List<T> _parseList<T>(
  Object? raw,
  T Function(Map<String, dynamic>) mapper,
) {
  if (raw is! List) return const [];
  return raw
      .whereType<Map<String, dynamic>>()
      .map(mapper)
      .toList(growable: false);
}

double _asDouble(Object? value) => value is num ? value.toDouble() : 0.0;

int _asInt(Object? value) => value is num ? value.toInt() : 0;
