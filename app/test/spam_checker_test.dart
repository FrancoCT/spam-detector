import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spam_detector/app.dart';
import 'package:spam_detector/core/network/api_exception.dart';
import 'package:spam_detector/features/spam_checker/models/model_info.dart';
import 'package:spam_detector/features/spam_checker/models/spam_analysis_result.dart';
import 'package:spam_detector/features/spam_checker/services/spam_analyzer_repository.dart';
import 'package:spam_detector/features/spam_checker/utils/email_validator.dart';

class _FakeSpamAnalyzerRepository implements SpamAnalyzerRepository {
  _FakeSpamAnalyzerRepository({
    required this.resultToReturn,
    ModelInfo? modelInfoToReturn,
  }) : _modelInfoToReturn = modelInfoToReturn ?? _defaultModelInfo;

  final SpamAnalysisResult resultToReturn;
  final ModelInfo _modelInfoToReturn;
  String? lastAnalyzedText;

  static const ModelInfo _defaultModelInfo = ModelInfo(
    nombre: 'Detector de Spam Bilingüe (SVM)',
    tipoModelo: 'SVC',
    kernel: 'linear',
    tamanoVocabulario: 20000,
    vectoresSoporteNoSpam: 859,
    vectoresSoporteSpam: 836,
    totalVectoresSoporte: 1695,
    intercept: 0.1566,
    accuracyGeneral: 93.4,
    accuracyEspanol: 91.0,
    accuracyIngles: 97.1,
    matrizConfusion: ConfusionMatrixData(
      verdaderosNegativos: 355,
      falsosPositivos: 26,
      falsosNegativos: 26,
      verdaderosPositivos: 382,
      totalPruebas: 789,
      metricasNoSpam: ClassMetrics(
        precision: 93.0,
        recall: 93.0,
        f1Score: 93.0,
        soporte: 381,
      ),
      metricasSpam: ClassMetrics(
        precision: 94.0,
        recall: 94.0,
        f1Score: 94.0,
        soporte: 408,
      ),
    ),
    comparativaModelos: <ModelComparisonItem>[
      ModelComparisonItem(modelo: 'SVM (Lineal)', accuracy: 93.4),
      ModelComparisonItem(modelo: 'Random Forest', accuracy: 92.9),
      ModelComparisonItem(modelo: 'Perceptrón', accuracy: 91.9),
    ],
    topPalabrasSpam: <GlobalWordWeight>[
      GlobalWordWeight(palabra: 'gana', peso: 2.1),
      GlobalWordWeight(palabra: 'gratis', peso: 1.9),
    ],
    topPalabrasNoSpam: <GlobalWordWeight>[
      GlobalWordWeight(palabra: 'gracias', peso: -1.7),
      GlobalWordWeight(palabra: 'comentarios', peso: -1.4),
    ],
  );

  @override
  Future<SpamAnalysisResult> analyzeEmail(String emailText) async {
    lastAnalyzedText = emailText;
    return resultToReturn.copyWith(analyzedText: emailText);
  }

  @override
  Future<List<SpamAnalysisResult>> analyzeBatch(List<String> emailTexts) async {
    return emailTexts
        .map((text) => resultToReturn.copyWith(analyzedText: text))
        .toList(growable: false);
  }

  @override
  Future<ModelInfo> fetchModelInfo() async => _modelInfoToReturn;

  @override
  Future<bool> checkHealth() async => true;
}

void main() {
  group('EmailValidator', () {
    test('rechaza texto vacío o solo espacios', () {
      expect(EmailValidator.validate(''), isNotNull);
      expect(EmailValidator.validate('   \n\t  '), isNotNull);
    });

    test('acepta y limpia texto válido', () {
      expect(EmailValidator.validate('  Hola mundo \r\n '), isNull);
      expect(EmailValidator.sanitize('  Hola\r\nmundo  '), 'Hola\nmundo');
    });
  });

  group('SpamAnalysisResult', () {
    test('parsea respuesta mínima retrocompatible', () {
      final result = SpamAnalysisResult.fromJson(const <String, dynamic>{
        'resultado': 'Spam',
        'probabilidad_spam': 92.5,
      });

      expect(result.isSpam, isTrue);
      expect(result.probabilidadSpam, 92.5);
      expect(result.normalizedProbability, closeTo(0.925, 0.001));
      expect(result.effectiveRiskLevel, 'critico');
    });

    test('parsea respuesta enriquecida con explicabilidad SVM', () {
      final result = SpamAnalysisResult.fromJson(const <String, dynamic>{
        'resultado': 'Spam',
        'probabilidad_spam': 98.4,
        'nivel_riesgo': 'critico',
        'idioma_estimado': 'es',
        'tiempo_ms': 4.2,
        'desglose_svm': <String, dynamic>{
          'distancia_hiperplano': 1.85,
          'sesgo_intercept': 0.1566,
          'suma_pro_spam': 1.9,
          'suma_pro_no_spam': -0.2066,
          'puntaje_total': 1.85,
        },
        'palabras_spam': <Map<String, dynamic>>[
          <String, dynamic>{
            'palabra': 'premio',
            'tfidf': 0.45,
            'peso_svm': 1.8,
            'contribucion': 0.81,
            'direccion': 'spam',
          },
        ],
        'palabras_no_spam': <Map<String, dynamic>>[],
        'palabras_resaltado': <Map<String, dynamic>>[
          <String, dynamic>{
            'palabra': 'premio',
            'tfidf': 0.45,
            'peso_svm': 1.8,
            'contribucion': 0.81,
            'direccion': 'spam',
          },
        ],
        'cobertura': <String, dynamic>{
          'total_palabras': 8,
          'palabras_conocidas': 7,
          'palabras_desconocidas': 1,
          'porcentaje_cobertura': 87.5,
          'confianza_limitada': false,
        },
        'alertas': <Map<String, dynamic>>[
          <String, dynamic>{
            'codigo': 'urgencia_phishing',
            'titulo': 'Lenguaje de urgencia o premio',
            'detalle': 'Usa términos típicos de presión.',
            'severidad': 'alta',
          },
        ],
      });

      expect(result.hasExplainability, isTrue);
      expect(result.desgloseSvm?.distanciaHiperplano, 1.85);
      expect(result.palabrasSpam.first.palabra, 'premio');
      expect(result.cobertura?.porcentajeCobertura, 87.5);
      expect(result.alertas.length, 1);
    });

    test('lanza ApiException cuando faltan campos requeridos', () {
      expect(
        () => SpamAnalysisResult.fromJson(const <String, dynamic>{
          'resultado': 'Spam',
        }),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('ModelInfo', () {
    test('parsea ficha técnica y matriz de confusión correctamente', () {
      final info = ModelInfo.fromJson(const <String, dynamic>{
        'nombre': 'Detector de Spam Bilingüe (SVM)',
        'tipo_modelo': 'SVC',
        'kernel': 'linear',
        'tamano_vocabulario': 20000,
        'vectores_soporte_no_spam': 859,
        'vectores_soporte_spam': 836,
        'total_vectores_soporte': 1695,
        'intercept': 0.1566,
        'accuracy_general': 93.4,
        'accuracy_espanol': 91.0,
        'accuracy_ingles': 97.1,
        'matriz_confusion': <String, dynamic>{
          'verdaderos_negativos': 355,
          'falsos_positivos': 26,
          'falsos_negativos': 26,
          'verdaderos_positivos': 382,
          'total_pruebas': 789,
          'metricas_no_spam': <String, dynamic>{
            'precision': 93.0,
            'recall': 93.0,
            'f1_score': 93.0,
            'soporte': 381,
          },
          'metricas_spam': <String, dynamic>{
            'precision': 94.0,
            'recall': 94.0,
            'f1_score': 94.0,
            'soporte': 408,
          },
        },
        'comparativa_modelos': <Map<String, dynamic>>[
          <String, dynamic>{'modelo': 'SVM (Lineal)', 'accuracy': 93.4},
        ],
        'top_palabras_spam': <Map<String, dynamic>>[
          <String, dynamic>{'palabra': 'gana', 'peso': 2.1},
        ],
        'top_palabras_no_spam': <Map<String, dynamic>>[
          <String, dynamic>{'palabra': 'gracias', 'peso': -1.7},
        ],
      });

      expect(info.tamanoVocabulario, 20000);
      expect(info.matrizConfusion.verdaderosNegativos, 355);
      expect(info.matrizConfusion.verdaderosPositivos, 382);
      expect(info.matrizConfusion.totalAciertos, 737);
    });
  });

  group('SpamDetectorApp UI y navegación', () {
    testWidgets('analiza un correo y navega entre Analizar y Análisis', (
      WidgetTester tester,
    ) async {
      final fakeRepository = _FakeSpamAnalyzerRepository(
        resultToReturn: const SpamAnalysisResult(
          resultado: 'Spam',
          probabilidadSpam: 92.5,
          nivelRiesgo: 'critico',
          idiomaEstimado: 'es',
          tiempoMs: 3.8,
          desgloseSvm: SvmBreakdown(
            distanciaHiperplano: 1.92,
            sesgoIntercept: 0.1566,
            sumaProSpam: 2.05,
            sumaProNoSpam: -0.2866,
            puntajeTotal: 1.92,
          ),
          palabrasSpam: <WordContribution>[
            WordContribution(
              palabra: 'premio',
              tfidf: 0.51,
              pesoSvm: 1.95,
              contribucion: 0.99,
              direccion: 'spam',
            ),
          ],
          palabrasResaltado: <WordContribution>[
            WordContribution(
              palabra: 'premio',
              tfidf: 0.51,
              pesoSvm: 1.95,
              contribucion: 0.99,
              direccion: 'spam',
            ),
          ],
          cobertura: TextCoverage(
            totalPalabras: 7,
            palabrasConocidas: 6,
            palabrasDesconocidas: 1,
            porcentajeCobertura: 85.7,
            confianzaLimitada: false,
          ),
          alertas: <RiskAlert>[
            RiskAlert(
              codigo: 'urgencia_phishing',
              titulo: 'Lenguaje de urgencia o premio',
              detalle: 'Usa términos típicos de presión.',
              severidad: 'alta',
            ),
          ],
        ),
      );

      await tester.pumpWidget(SpamDetectorApp(repository: fakeRepository));
      await tester.pumpAndSettle();

      // Verifica pantalla inicial y solo 2 secciones en el navigation bar
      expect(find.text('Verificador de Correo'), findsOneWidget);
      expect(find.text('Analizar'), findsOneWidget);
      expect(find.text('Análisis'), findsOneWidget);
      expect(find.text('Modelo IA'), findsNothing);

      // Validación con campo vacío
      await tester.ensureVisible(find.text('Analizar correo'));
      await tester.tap(find.text('Analizar correo'));
      await tester.pump();
      expect(
        find.text('Pega el contenido de un correo antes de analizarlo.'),
        findsOneWidget,
      );

      // Envío de texto válido
      await tester.enterText(
        find.byType(TextField),
        '¡Ganaste un premio! Haz clic aquí ahora.',
      );
      await tester.tap(find.text('Analizar correo'));
      await tester.pumpAndSettle();

      expect(
        fakeRepository.lastAnalyzedText,
        '¡Ganaste un premio! Haz clic aquí ahora.',
      );
      expect(find.text('Resultado: Spam'), findsOneWidget);
      expect(find.text('Probabilidad de spam: 92.5 %'), findsOneWidget);

      // Ir a la sección Análisis mediante el botón de detalle
      final detailsButton = find.text('Ver gráficos y cálculo SVM');
      await tester.ensureVisible(detailsButton);
      await tester.pumpAndSettle();
      await tester.tap(detailsButton);
      await tester.pumpAndSettle();

      expect(find.text('Mapa de calor del correo'), findsOneWidget);
      expect(find.text('Impacto por palabra clave'), findsOneWidget);
      expect(find.text('Cálculo del hiperplano SVM'), findsOneWidget);

      // Volver a Analizar y limpiar
      await tester.tap(find.text('Analizar'));
      await tester.pumpAndSettle();
      final clearButton = find.text('Limpiar');
      await tester.ensureVisible(clearButton);
      await tester.pumpAndSettle();
      await tester.tap(clearButton);
      await tester.pumpAndSettle();
      expect(find.textContaining('Resultado:'), findsNothing);
    });
  });
}
