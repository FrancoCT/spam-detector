/// Motor de inferencia SVM lineal + TF-IDF en Dart puro (100% offline).
///
/// Replica la lógica de `backend/analyzer.py` cargando el vocabulario, pesos
/// IDF, coeficientes SVM, calibración Platt y ficha técnica desde JSON.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import '../../models/model_info.dart';
import '../../models/spam_analysis_result.dart';
import 'python_compat.dart';
import 'text_normalizer.dart';

class LocalSpamAnalyzer {
  LocalSpamAnalyzer._({
    required List<String> featureNames,
    required Map<String, int> vocabulary,
    required Float64List idf,
    required Float64List coef,
    required double intercept,
    required double probA,
    required double probB,
    required double minProb,
    required ModelInfo modelInfo,
    required TextNormalizer normalizer,
  }) : _featureNames = featureNames,
       _vocabulary = vocabulary,
       _idf = idf,
       _coef = coef,
       _intercept = intercept,
       _probA = probA,
       _probB = probB,
       _minProb = minProb,
       _modelInfo = modelInfo,
       _normalizer = normalizer;

  /// Carga el motor de inferencia a partir del JSON generado por `ml/exportar_modelo_dart.py`.
  factory LocalSpamAnalyzer.fromJsonString(String rawJson) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    return LocalSpamAnalyzer.fromJson(decoded);
  }

  /// Carga el motor de inferencia a partir de un mapa JSON ya decodificado.
  factory LocalSpamAnalyzer.fromJson(Map<String, dynamic> json) {
    final vec = json['vectorizador'] as Map<String, dynamic>;
    final svm = json['svm'] as Map<String, dynamic>;
    final info = json['info'] as Map<String, dynamic>;
    final texto = json['texto'] as Map<String, dynamic>;

    final rawVocab = vec['vocabulario'] as List<dynamic>;
    final featureNames = List<String>.generate(
      rawVocab.length,
      (int i) => rawVocab[i] as String,
      growable: false,
    );
    final vocabulary = <String, int>{
      for (var i = 0; i < featureNames.length; i++) featureNames[i]: i,
    };

    final idf = _toFloat64List(vec['idf'] as List<dynamic>);
    final coef = _toFloat64List(svm['coef'] as List<dynamic>);

    return LocalSpamAnalyzer._(
      featureNames: featureNames,
      vocabulary: vocabulary,
      idf: idf,
      coef: coef,
      intercept: (svm['intercept'] as num).toDouble(),
      probA: (svm['prob_a'] as num).toDouble(),
      probB: (svm['prob_b'] as num).toDouble(),
      minProb: (svm['min_prob'] as num).toDouble(),
      modelInfo: ModelInfo.fromJson(info),
      normalizer: TextNormalizer.fromJson(texto),
    );
  }

  final List<String> _featureNames;
  final Map<String, int> _vocabulary;
  final Float64List _idf;
  final Float64List _coef;
  final double _intercept;
  final double _probA;
  final double _probB;
  final double _minProb;
  final ModelInfo _modelInfo;
  final TextNormalizer _normalizer;

  static final RegExp _tokenPattern = pyRegex(
    '(?:<[a-z]+>|$pyB$pyW{2,}$pyB)',
  );

  static final RegExp _urlPattern = pyRegex(
    'https?://$pyNotS+|www\\.$pyNotS+',
    ignoreCase: true,
  );
  static final RegExp _insecureHttpPattern = pyRegex(
    'http://$pyNotS+',
    ignoreCase: true,
  );
  static final RegExp _shortenerPattern = pyRegex(
    '$pyB(?:bit\\.ly|tinyurl\\.com|t\\.co|goo\\.gl|cutt\\.ly|ow\\.ly|rb\\.gy|shorturl\\.at)$pyB',
    ignoreCase: true,
  );
  static final RegExp _urgencyPattern = pyRegex(
    '$pyB(?:urgente|inmediato|bloquead[oa]|suspendid[oa]|verifica(?:r|ción)?|'
    'actualiza(?:r)?|últim[oa]$pyS+aviso|ultima$pyS+alerta|premio|ganaste|ganador|'
    'urgent|immediately|suspended|blocked|verify|winner|claim$pyS+your|prize|free)$pyB',
    ignoreCase: true,
  );
  static final RegExp _moneyPattern = pyRegex(
    r'(?:\$' '$pyS?' r'\p{Nd}+|€' '$pyS?' r'\p{Nd}+|S/' '$pyS?' r'\p{Nd}+|'
    '$pyB(?:usd|dólares|dolares|euros|transferencia|'
    'banco|bancari[oa]|cuenta|factura|reembolso|bitcoin|cripto|payment|invoice|bank)$pyB)',
    ignoreCase: true,
  );
  static final RegExp _letterPattern = pyRegex(r'\p{L}');

  static const Set<String> _spanishMarkers = <String>{
    'el', 'la', 'los', 'las', 'de', 'del', 'que', 'en', 'por', 'para', 'con',
    'una', 'uno', 'su', 'sus', 'tu', 'tus', 'hola', 'gracias', 'cuenta',
    'correo', 'haz', 'aqui', 'favor', 'este', 'esta', 'como', 'mas', 'pero',
  };

  static const Set<String> _englishMarkers = <String>{
    'the', 'and', 'for', 'that', 'with', 'you', 'your', 'this', 'from', 'have',
    'will', 'please', 'click', 'here', 'account', 'hello', 'thanks', 'meeting',
    'free', 'won', 'are', 'not', 'but', 'our', 'can', 'has',
  };

  /// Retorna la ficha técnica real del modelo cargado.
  ModelInfo get modelInfo => _modelInfo;

  /// Analiza un correo y retorna predicción, explicabilidad SVM y alertas.
  SpamAnalysisResult analyze(String texto) {
    final stopwatch = Stopwatch()..start();

    final textoNorm = _normalizer.normalize(texto);
    final unigramsNorm = _tokenizeUnigrams(textoNorm);
    final tfidfVector = _vectorize(unigramsNorm);

    var dotProduct = 0.0;
    final contribuciones = <WordContribution>[];
    tfidfVector.forEach((int colIdx, double tfidfVal) {
      final peso = _coef[colIdx];
      final aporte = tfidfVal * peso;
      dotProduct += aporte;
      if (aporte.abs() < 1e-6) {
        return;
      }
      contribuciones.add(
        WordContribution(
          palabra: _featureNames[colIdx],
          tfidf: pyRound(tfidfVal, 4),
          pesoSvm: pyRound(peso, 4),
          contribucion: pyRound(aporte, 4),
          direccion: aporte > 0 ? 'spam' : 'no_spam',
        ),
      );
    });

    final distancia = _intercept + dotProduct;
    final probabilidad = _spamProbability(distancia);
    final probabilidadPct = pyRound(probabilidad * 100.0, 1);
    final resultado = probabilidad >= 0.5 ? 'Spam' : 'No Spam';

    final palabrasSpam = contribuciones
        .where((WordContribution item) => item.contribucion > 0)
        .toList()
      ..sort(
        (WordContribution a, WordContribution b) =>
            b.contribucion.compareTo(a.contribucion),
      );

    final palabrasNoSpam = contribuciones
        .where((WordContribution item) => item.contribucion < 0)
        .toList()
      ..sort(
        (WordContribution a, WordContribution b) =>
            a.contribucion.compareTo(b.contribucion),
      );

    var sumaProSpam = 0.0;
    for (final item in palabrasSpam) {
      sumaProSpam += item.contribucion;
    }
    var sumaProNoSpam = 0.0;
    for (final item in palabrasNoSpam) {
      sumaProNoSpam += item.contribucion;
    }
    final puntajeTotal = _intercept + sumaProSpam + sumaProNoSpam;

    final cobertura = _calcularCobertura(unigramsNorm);
    final idioma = _estimarIdioma(texto);
    final alertas = _detectarAlertas(texto, cobertura);
    final nivelRiesgo = _clasificarNivelRiesgo(probabilidadPct);

    final palabrasResaltado = List<WordContribution>.of(contribuciones)
      ..sort(
        (WordContribution a, WordContribution b) =>
            b.contribucion.abs().compareTo(a.contribucion.abs()),
      );

    stopwatch.stop();
    final tiempoMs = pyRound(stopwatch.elapsedMicroseconds / 1000.0, 2);

    return SpamAnalysisResult(
      resultado: resultado,
      probabilidadSpam: probabilidadPct,
      nivelRiesgo: nivelRiesgo,
      idiomaEstimado: idioma,
      tiempoMs: tiempoMs,
      desgloseSvm: SvmBreakdown(
        distanciaHiperplano: pyRound(distancia, 4),
        sesgoIntercept: pyRound(_intercept, 4),
        sumaProSpam: pyRound(sumaProSpam, 4),
        sumaProNoSpam: pyRound(sumaProNoSpam, 4),
        puntajeTotal: pyRound(puntajeTotal, 4),
      ),
      palabrasSpam: palabrasSpam.take(8).toList(growable: false),
      palabrasNoSpam: palabrasNoSpam.take(8).toList(growable: false),
      palabrasResaltado: palabrasResaltado.take(40).toList(growable: false),
      cobertura: cobertura,
      alertas: alertas,
      analyzedText: texto,
    );
  }

  List<String> _tokenizeUnigrams(String text) {
    final lower = text.toLowerCase();
    return _tokenPattern
        .allMatches(lower)
        .map((RegExpMatch m) => m.group(0)!)
        .toList(growable: false);
  }

  Map<int, double> _vectorize(List<String> unigrams) {
    final counts = <int, int>{};

    for (var i = 0; i < unigrams.length; i++) {
      final token = unigrams[i];
      final uniIdx = _vocabulary[token];
      if (uniIdx != null) {
        counts[uniIdx] = (counts[uniIdx] ?? 0) + 1;
      }
      if (i + 1 < unigrams.length) {
        final bigram = '$token ${unigrams[i + 1]}';
        final biIdx = _vocabulary[bigram];
        if (biIdx != null) {
          counts[biIdx] = (counts[biIdx] ?? 0) + 1;
        }
      }
    }

    if (counts.isEmpty) {
      return const <int, double>{};
    }

    final weights = <int, double>{};
    var normSq = 0.0;
    counts.forEach((int colIdx, int count) {
      final tf = 1.0 + math.log(count);
      final val = tf * _idf[colIdx];
      weights[colIdx] = val;
      normSq += val * val;
    });

    if (normSq > 0.0) {
      final invNorm = 1.0 / math.sqrt(normSq);
      weights.updateAll((int _, double val) => val * invNorm);
    }
    return weights;
  }

  double _spamProbability(double decision) {
    var r01 = _sigmoidPredict(-decision, _probA, _probB);
    if (r01 < _minProb) {
      r01 = _minProb;
    } else if (r01 > 1.0 - _minProb) {
      r01 = 1.0 - _minProb;
    }
    return _multiclassProbabilityK2(r01);
  }

  static double _sigmoidPredict(double decValue, double probA, double probB) {
    final fApB = decValue * probA + probB;
    if (fApB >= 0) {
      final expVal = math.exp(-fApB);
      return expVal / (1.0 + expVal);
    }
    return 1.0 / (1.0 + math.exp(fApB));
  }

  /// Port exacto de `multiclass_probability()` de libsvm para k = 2.
  static double _multiclassProbabilityK2(double r01) {
    const k = 2;
    final r10 = 1.0 - r01;
    final q00 = r10 * r10;
    final q11 = r01 * r01;
    final q01 = -r10 * r01;
    final q = <List<double>>[
      <double>[q00, q01],
      <double>[q01, q11],
    ];
    final p = <double>[0.5, 0.5];
    final qp = <double>[0.0, 0.0];
    const eps = 0.005 / k;

    for (var iter = 0; iter < 100; iter++) {
      var pQp = 0.0;
      for (var t = 0; t < k; t++) {
        qp[t] = q[t][0] * p[0] + q[t][1] * p[1];
        pQp += p[t] * qp[t];
      }
      final maxErr = math.max((qp[0] - pQp).abs(), (qp[1] - pQp).abs());
      if (maxErr < eps) {
        break;
      }
      for (var t = 0; t < k; t++) {
        final diff = (-qp[t] + pQp) / q[t][t];
        p[t] += diff;
        pQp = (pQp + diff * (diff * q[t][t] + 2.0 * qp[t])) /
            (1.0 + diff) /
            (1.0 + diff);
        for (var j = 0; j < k; j++) {
          qp[j] = (qp[j] + diff * q[t][j]) / (1.0 + diff);
          p[j] /= 1.0 + diff;
        }
      }
    }
    return p[1];
  }

  TextCoverage _calcularCobertura(List<String> unigrams) {
    final total = unigrams.length;
    var conocidas = 0;
    for (final token in unigrams) {
      if (_vocabulary.containsKey(token)) {
        conocidas++;
      }
    }
    final conocidasClamped = conocidas;
    final desconocidas = math.max(0, total - conocidasClamped);
    final porcentaje = total > 0 ? pyRound((conocidas / total) * 100.0, 1) : 0.0;
    final confianzaLimitada = conocidas < 3 || porcentaje < 40.0;

    return TextCoverage(
      totalPalabras: total,
      palabrasConocidas: conocidas,
      palabrasDesconocidas: desconocidas,
      porcentajeCobertura: porcentaje,
      confianzaLimitada: confianzaLimitada,
    );
  }

  String _estimarIdioma(String texto) {
    final tokens = _tokenizeUnigrams(texto);
    var esHits = 0;
    var enHits = 0;
    for (final token in tokens) {
      if (_spanishMarkers.contains(token)) esHits++;
      if (_englishMarkers.contains(token)) enHits++;
    }

    if (esHits == 0 && enHits == 0) return 'es';
    if (esHits > enHits * 1.5) return 'es';
    if (enHits > esHits * 1.5) return 'en';
    return 'mixto';
  }

  static String _clasificarNivelRiesgo(double probabilidadPct) {
    if (probabilidadPct < 30.0) return 'bajo';
    if (probabilidadPct < 55.0) return 'medio';
    if (probabilidadPct < 85.0) return 'alto';
    return 'critico';
  }

  static List<RiskAlert> _detectarAlertas(
    String texto,
    TextCoverage cobertura,
  ) {
    final alertas = <RiskAlert>[];

    final urls = _urlPattern.allMatches(texto).toList(growable: false);
    if (_shortenerPattern.hasMatch(texto)) {
      alertas.add(
        const RiskAlert(
          codigo: 'url_acortada',
          titulo: 'Enlace acortado detectado',
          detalle: 'Los enlaces acortados ocultan el dominio real de destino.',
          severidad: 'alta',
        ),
      );
    } else if (_insecureHttpPattern.hasMatch(texto)) {
      alertas.add(
        const RiskAlert(
          codigo: 'http_inseguro',
          titulo: 'Enlace HTTP sin cifrado',
          detalle: 'Contiene una dirección http:// que no usa HTTPS.',
          severidad: 'media',
        ),
      );
    } else if (urls.length >= 2) {
      alertas.add(
        RiskAlert(
          codigo: 'multiples_enlaces',
          titulo: 'Múltiples enlaces (${urls.length})',
          detalle: 'El mensaje incluye varios enlaces externos.',
          severidad: 'baja',
        ),
      );
    }

    final letras = _letterPattern
        .allMatches(texto)
        .map((RegExpMatch m) => m.group(0)!)
        .toList(growable: false);
    if (letras.length >= 20) {
      var mayusCount = 0;
      for (final ch in letras) {
        if (ch == ch.toUpperCase() && ch != ch.toLowerCase()) {
          mayusCount++;
        }
      }
      final mayusRatio = mayusCount / letras.length;
      if (mayusRatio >= 0.35) {
        alertas.add(
          RiskAlert(
            codigo: 'exceso_mayusculas',
            titulo: 'Uso excesivo de mayúsculas',
            detalle:
                'El ${pyRoundToInt(mayusRatio * 100)} % de las letras está en mayúsculas.',
            severidad: 'media',
          ),
        );
      }
    }

    final bangCount = '!'.allMatches(texto).length;
    final invBangCount = '¡'.allMatches(texto).length;
    if (bangCount >= 3 || invBangCount >= 2) {
      alertas.add(
        const RiskAlert(
          codigo: 'exclamaciones',
          titulo: 'Tono enfático o alarmista',
          detalle: 'Abundancia de signos de exclamación frecuentes en spam.',
          severidad: 'baja',
        ),
      );
    }

    final urgencia = _urgencyPattern.allMatches(texto).length;
    if (urgencia > 0) {
      alertas.add(
        RiskAlert(
          codigo: 'urgencia_phishing',
          titulo: 'Lenguaje de urgencia o premio',
          detalle: 'Usa términos típicos de presión o reclamo de premios.',
          severidad: urgencia >= 2 ? 'alta' : 'media',
        ),
      );
    }

    if (_moneyPattern.hasMatch(texto)) {
      alertas.add(
        const RiskAlert(
          codigo: 'senales_financieras',
          titulo: 'Mención financiera o bancaria',
          detalle: 'Contiene referencias a pagos, cuentas bancarias o dinero.',
          severidad: 'media',
        ),
      );
    }

    if (cobertura.confianzaLimitada) {
      alertas.add(
        RiskAlert(
          codigo: 'cobertura_baja',
          titulo: 'Confianza limitada por texto breve',
          detalle:
              'Solo ${cobertura.palabrasConocidas} de '
              '${cobertura.totalPalabras} palabras están en el vocabulario.',
          severidad: 'baja',
        ),
      );
    }

    return alertas;
  }

  static Float64List _toFloat64List(List<dynamic> raw) {
    final result = Float64List(raw.length);
    for (var i = 0; i < raw.length; i++) {
      result[i] = (raw[i] as num).toDouble();
    }
    return result;
  }
}
