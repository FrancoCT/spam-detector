import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:spam_detector/features/spam_checker/services/local/local_spam_analyzer.dart';

void main() {
  late LocalSpamAnalyzer analyzer;

  setUpAll(() {
    final rawJson = File('assets/modelo_svm.json').readAsStringSync();
    analyzer = LocalSpamAnalyzer.fromJsonString(rawJson);
  });

  test('carga ficha técnica del modelo offline correctamente', () {
    final info = analyzer.modelInfo;
    expect(info.tamanoVocabulario, 20000);
    expect(info.accuracyEspanol, 98.3);
    expect(info.matrizConfusion.totalPruebas, 871);
  });

  test('clasifica phishing y correos legítimos en español con explicabilidad', () {
    final phishing = analyzer.analyze(
      'URGENTE: Su cuenta bancaria ha sido suspendida temporalmente por actividad inusual. '
      'Verifique su identidad ahora en http://bit.ly/verificar-cuenta para evitar el bloqueo definitivo en 24 horas.',
    );
    expect(phishing.resultado, 'Spam');
    expect(phishing.probabilidadSpam, greaterThanOrEqualTo(99.0));
    expect(phishing.desgloseSvm, isNotNull);
    expect(phishing.palabrasSpam, isNotEmpty);

    final bcp = analyzer.analyze(
      'Realizaste un consumo con tu Tarjeta de Debito BCP por S/ 45.90 en SUPERMERCADOS PERUANOS '
      'el 12/12/2026 a las 17:54. Si no reconoces esta operacion comunicate por nuestros canales oficiales.',
    );
    expect(bcp.resultado, 'No Spam');
    expect(bcp.probabilidadSpam, lessThan(20.0));
  });
}
