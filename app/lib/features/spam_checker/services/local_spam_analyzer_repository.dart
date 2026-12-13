import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import '../../../core/network/api_exception.dart';
import '../models/model_info.dart';
import '../models/spam_analysis_result.dart';
import 'local/local_spam_analyzer.dart';
import 'spam_analyzer_repository.dart';

/// Implementación offline de [SpamAnalyzerRepository] ejecutada en el dispositivo.
///
/// Carga `assets/modelo_svm.json` una sola vez y ejecuta la inferencia SVM +
/// TF-IDF localmente en Dart sin requerir internet ni servidor externo.
class LocalSpamAnalyzerRepository implements SpamAnalyzerRepository {
  LocalSpamAnalyzerRepository({
    this.assetPath = defaultAssetPath,
    AssetBundle? bundle,
  }) : _bundle = bundle;

  static const String defaultAssetPath = 'assets/modelo_svm.json';

  final String assetPath;
  final AssetBundle? _bundle;

  Future<LocalSpamAnalyzer>? _analyzerFuture;

  Future<LocalSpamAnalyzer> _getAnalyzer() {
    return _analyzerFuture ??= _loadAnalyzer();
  }

  Future<LocalSpamAnalyzer> _loadAnalyzer() async {
    try {
      final rawJson = await (_bundle ?? rootBundle).loadString(assetPath);
      return LocalSpamAnalyzer.fromJsonString(rawJson);
    } catch (error) {
      _analyzerFuture = null;
      throw ApiException(
        message: 'No se pudo cargar el modelo local desde $assetPath.',
        type: ApiErrorType.unknown,
        cause: error,
      );
    }
  }

  @override
  Future<SpamAnalysisResult> analyzeEmail(String emailText) async {
    if (emailText.trim().isEmpty) {
      throw const ApiException(
        message: 'El texto del correo está vacío.',
        type: ApiErrorType.badRequest,
      );
    }
    final analyzer = await _getAnalyzer();
    return analyzer.analyze(emailText);
  }

  @override
  Future<List<SpamAnalysisResult>> analyzeBatch(List<String> emailTexts) async {
    final analyzer = await _getAnalyzer();
    final results = <SpamAnalysisResult>[];
    for (var i = 0; i < emailTexts.length; i++) {
      final text = emailTexts[i];
      if (text.trim().isEmpty) {
        throw ApiException(
          message: 'El correo en la posición $i está vacío.',
          type: ApiErrorType.badRequest,
        );
      }
      results.add(analyzer.analyze(text));
    }
    return results;
  }

  @override
  Future<ModelInfo> fetchModelInfo() async {
    final analyzer = await _getAnalyzer();
    return analyzer.modelInfo;
  }

  @override
  Future<bool> checkHealth() async {
    try {
      await _getAnalyzer();
      return true;
    } catch (_) {
      return false;
    }
  }
}
