import '../../../core/network/api_exception.dart';

/// Aporte individual de una palabra al puntaje lineal del SVM.
class WordContribution {
  const WordContribution({
    required this.palabra,
    required this.tfidf,
    required this.pesoSvm,
    required this.contribucion,
    required this.direccion,
  });

  final String palabra;
  final double tfidf;
  final double pesoSvm;
  final double contribucion;
  final String direccion;

  bool get isSpamDirection => direccion == 'spam' || contribucion > 0;

  factory WordContribution.fromJson(Map<String, dynamic> json) {
    return WordContribution(
      palabra: (json['palabra'] ?? '').toString(),
      tfidf: _asDouble(json['tfidf']),
      pesoSvm: _asDouble(json['peso_svm']),
      contribucion: _asDouble(json['contribucion']),
      direccion: (json['direccion'] ?? 'no_spam').toString(),
    );
  }
}

/// Desglose numérico de la función de decisión f(x) = w·x + b del SVM lineal.
class SvmBreakdown {
  const SvmBreakdown({
    required this.distanciaHiperplano,
    required this.sesgoIntercept,
    required this.sumaProSpam,
    required this.sumaProNoSpam,
    required this.puntajeTotal,
  });

  final double distanciaHiperplano;
  final double sesgoIntercept;
  final double sumaProSpam;
  final double sumaProNoSpam;
  final double puntajeTotal;

  factory SvmBreakdown.fromJson(Map<String, dynamic> json) {
    return SvmBreakdown(
      distanciaHiperplano: _asDouble(json['distancia_hiperplano']),
      sesgoIntercept: _asDouble(json['sesgo_intercept']),
      sumaProSpam: _asDouble(json['suma_pro_spam']),
      sumaProNoSpam: _asDouble(json['suma_pro_no_spam']),
      puntajeTotal: _asDouble(json['puntaje_total']),
    );
  }
}

/// Cobertura del vocabulario TF-IDF sobre las palabras del correo analizado.
class TextCoverage {
  const TextCoverage({
    required this.totalPalabras,
    required this.palabrasConocidas,
    required this.palabrasDesconocidas,
    required this.porcentajeCobertura,
    required this.confianzaLimitada,
  });

  final int totalPalabras;
  final int palabrasConocidas;
  final int palabrasDesconocidas;
  final double porcentajeCobertura;
  final bool confianzaLimitada;

  factory TextCoverage.fromJson(Map<String, dynamic> json) {
    return TextCoverage(
      totalPalabras: _asInt(json['total_palabras']),
      palabrasConocidas: _asInt(json['palabras_conocidas']),
      palabrasDesconocidas: _asInt(json['palabras_desconocidas']),
      porcentajeCobertura: _asDouble(json['porcentaje_cobertura']),
      confianzaLimitada: json['confianza_limitada'] == true,
    );
  }
}

/// Alerta heurística o bandera roja complementaria detectada en el correo.
class RiskAlert {
  const RiskAlert({
    required this.codigo,
    required this.titulo,
    required this.detalle,
    required this.severidad,
  });

  final String codigo;
  final String titulo;
  final String detalle;
  final String severidad;

  factory RiskAlert.fromJson(Map<String, dynamic> json) {
    return RiskAlert(
      codigo: (json['codigo'] ?? '').toString(),
      titulo: (json['titulo'] ?? '').toString(),
      detalle: (json['detalle'] ?? '').toString(),
      severidad: (json['severidad'] ?? 'baja').toString(),
    );
  }
}

/// Resultado tipado y completo del análisis de correo retornado por `/predecir`.
class SpamAnalysisResult {
  const SpamAnalysisResult({
    required this.resultado,
    required this.probabilidadSpam,
    this.nivelRiesgo,
    this.idiomaEstimado = 'es',
    this.tiempoMs = 0.0,
    this.desgloseSvm,
    this.palabrasSpam = const <WordContribution>[],
    this.palabrasNoSpam = const <WordContribution>[],
    this.palabrasResaltado = const <WordContribution>[],
    this.cobertura,
    this.alertas = const <RiskAlert>[],
    this.analyzedText = '',
  });

  /// Etiqueta devuelta por el modelo (`Spam` o `No Spam`).
  final String resultado;

  /// Probabilidad de spam en porcentaje (`0.0` a `100.0`).
  final double probabilidadSpam;

  /// Tramo de riesgo (`bajo`, `medio`, `alto`, `critico`).
  final String? nivelRiesgo;

  /// Idioma estimado del mensaje (`es`, `en`, `mixto`).
  final String idiomaEstimado;

  /// Tiempo de inferencia en el servidor en milisegundos.
  final double tiempoMs;

  /// Desglose matemático del hiperplano lineal del SVM.
  final SvmBreakdown? desgloseSvm;

  /// Top palabras que empujaron la predicción hacia Spam.
  final List<WordContribution> palabrasSpam;

  /// Top palabras que empujaron la predicción hacia No Spam.
  final List<WordContribution> palabrasNoSpam;

  /// Palabras relevantes presentes en el texto para mapa de calor.
  final List<WordContribution> palabrasResaltado;

  /// Cobertura del vocabulario TF-IDF sobre el correo.
  final TextCoverage? cobertura;

  /// Banderas rojas estructurales detectadas en el texto.
  final List<RiskAlert> alertas;

  /// Texto original enviado al análisis (usado en el mapa de calor en UI).
  final String analyzedText;

  /// Indica si el correo fue clasificado como spam.
  bool get isSpam => resultado.trim().toLowerCase() == 'spam';

  /// Probabilidad normalizada en rango `0.0..1.0` para indicadores visuales.
  double get normalizedProbability => (probabilidadSpam / 100).clamp(0.0, 1.0);

  /// Nivel de riesgo efectivo (calculado como respaldo si el backend no lo envía).
  String get effectiveRiskLevel {
    if (nivelRiesgo != null && nivelRiesgo!.isNotEmpty) {
      return nivelRiesgo!;
    }
    if (probabilidadSpam < 30) return 'bajo';
    if (probabilidadSpam < 55) return 'medio';
    if (probabilidadSpam < 85) return 'alto';
    return 'critico';
  }

  String get riskLevelLabel {
    return switch (effectiveRiskLevel) {
      'bajo' => 'Riesgo bajo',
      'medio' => 'Zona dudosa',
      'alto' => 'Riesgo alto',
      'critico' => 'Riesgo crítico',
      _ => isSpam ? 'Riesgo alto' : 'Riesgo bajo',
    };
  }

  String get languageLabel {
    return switch (idiomaEstimado) {
      'en' => 'Inglés',
      'mixto' => 'Bilingüe (ES/EN)',
      _ => 'Español',
    };
  }

  bool get hasExplainability =>
      desgloseSvm != null ||
      palabrasSpam.isNotEmpty ||
      palabrasNoSpam.isNotEmpty;

  SpamAnalysisResult copyWith({String? analyzedText}) {
    return SpamAnalysisResult(
      resultado: resultado,
      probabilidadSpam: probabilidadSpam,
      nivelRiesgo: nivelRiesgo,
      idiomaEstimado: idiomaEstimado,
      tiempoMs: tiempoMs,
      desgloseSvm: desgloseSvm,
      palabrasSpam: palabrasSpam,
      palabrasNoSpam: palabrasNoSpam,
      palabrasResaltado: palabrasResaltado,
      cobertura: cobertura,
      alertas: alertas,
      analyzedText: analyzedText ?? this.analyzedText,
    );
  }

  factory SpamAnalysisResult.fromJson(
    Map<String, dynamic> json, {
    String analyzedText = '',
  }) {
    final rawResult = json['resultado'];
    final rawProbability = json['probabilidad_spam'];

    if (rawResult is! String || rawProbability is! num) {
      throw const ApiException(
        message: 'La respuesta del análisis llegó incompleta o con tipos inválidos.',
        type: ApiErrorType.parsing,
      );
    }

    final rawDesglose = json['desglose_svm'];
    final rawCobertura = json['cobertura'];

    return SpamAnalysisResult(
      resultado: rawResult,
      probabilidadSpam: rawProbability.toDouble(),
      nivelRiesgo: json['nivel_riesgo'] is String
          ? json['nivel_riesgo'] as String
          : null,
      idiomaEstimado: json['idioma_estimado'] is String
          ? json['idioma_estimado'] as String
          : 'es',
      tiempoMs: _asDouble(json['tiempo_ms']),
      desgloseSvm: rawDesglose is Map<String, dynamic>
          ? SvmBreakdown.fromJson(rawDesglose)
          : null,
      palabrasSpam: _parseWordList(json['palabras_spam']),
      palabrasNoSpam: _parseWordList(json['palabras_no_spam']),
      palabrasResaltado: _parseWordList(json['palabras_resaltado']),
      cobertura: rawCobertura is Map<String, dynamic>
          ? TextCoverage.fromJson(rawCobertura)
          : null,
      alertas: _parseAlertList(json['alertas']),
      analyzedText: analyzedText,
    );
  }
}

List<WordContribution> _parseWordList(Object? raw) {
  if (raw is! List) return const <WordContribution>[];
  return raw
      .whereType<Map<String, dynamic>>()
      .map(WordContribution.fromJson)
      .toList(growable: false);
}

List<RiskAlert> _parseAlertList(Object? raw) {
  if (raw is! List) return const <RiskAlert>[];
  return raw
      .whereType<Map<String, dynamic>>()
      .map(RiskAlert.fromJson)
      .toList(growable: false);
}

double _asDouble(Object? value) => value is num ? value.toDouble() : 0.0;

int _asInt(Object? value) => value is num ? value.toInt() : 0;
