import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spam_detector/app.dart';
import 'package:spam_detector/core/network/api_exception.dart';
import 'package:spam_detector/features/spam_checker/models/spam_analysis_result.dart';
import 'package:spam_detector/features/spam_checker/services/spam_analyzer_repository.dart';
import 'package:spam_detector/features/spam_checker/utils/email_validator.dart';

class _FakeSpamAnalyzerRepository implements SpamAnalyzerRepository {
  _FakeSpamAnalyzerRepository({
    required this.resultToReturn,
  });

  final SpamAnalysisResult resultToReturn;
  String? lastAnalyzedText;

  @override
  Future<SpamAnalysisResult> analyzeEmail(String emailText) async {
    lastAnalyzedText = emailText;
    return resultToReturn;
  }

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
    test('parsea correctamente una respuesta de Spam', () {
      final result = SpamAnalysisResult.fromJson(const <String, dynamic>{
        'resultado': 'Spam',
        'probabilidad_spam': 92.5,
      });

      expect(result.isSpam, isTrue);
      expect(result.probabilidadSpam, 92.5);
      expect(result.normalizedProbability, closeTo(0.925, 0.001));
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

  group('SpamDetectorApp UI', () {
    testWidgets('renderiza el diseño base y analiza un correo', (
      WidgetTester tester,
    ) async {
      final fakeRepository = _FakeSpamAnalyzerRepository(
        resultToReturn: const SpamAnalysisResult(
          resultado: 'Spam',
          probabilidadSpam: 92.5,
        ),
      );

      await tester.pumpWidget(SpamDetectorApp(repository: fakeRepository));

      expect(find.text('Verificador de Correo'), findsOneWidget);
      expect(find.text('¿Recibiste un correo sospechoso?'), findsOneWidget);
      expect(
        find.text(
          'Pega el contenido del mensaje abajo para analizarlo al instante.',
        ),
        findsOneWidget,
      );
      expect(find.text('Analizar correo'), findsOneWidget);
      expect(find.textContaining('Resultado:'), findsNothing);

      // Validación con campo vacío
      await tester.tap(find.text('Analizar correo'));
      await tester.pump();
      expect(
        find.text('Pega el contenido de un correo antes de analizarlo.'),
        findsOneWidget,
      );
      expect(fakeRepository.lastAnalyzedText, isNull);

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

      // Limpiar vuelve al estado inicial
      final clearButton = find.text('Limpiar');
      await tester.ensureVisible(clearButton);
      await tester.pumpAndSettle();
      await tester.tap(clearButton);
      await tester.pumpAndSettle();
      expect(find.textContaining('Resultado:'), findsNothing);
    });
  });
}
