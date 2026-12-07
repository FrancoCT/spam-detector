import '../../../core/config/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../models/model_info.dart';
import '../models/spam_analysis_result.dart';
import 'spam_analyzer_repository.dart';

/// Implementación de [SpamAnalyzerRepository] conectada al backend FastAPI.
class SpamApiService implements SpamAnalyzerRepository {
  const SpamApiService({required ApiClient apiClient}) : _apiClient = apiClient;

  final ApiClient _apiClient;

  @override
  Future<SpamAnalysisResult> analyzeEmail(String emailText) async {
    final response = await _apiClient.postJson(
      ApiEndpoints.predictSpam,
      body: <String, dynamic>{'texto': emailText},
    );
    return SpamAnalysisResult.fromJson(response, analyzedText: emailText);
  }

  @override
  Future<List<SpamAnalysisResult>> analyzeBatch(List<String> emailTexts) async {
    final response = await _apiClient.postJson(
      ApiEndpoints.predictBatch,
      body: <String, dynamic>{'textos': emailTexts},
    );
    final rawResults = response['resultados'];
    if (rawResults is! List) {
      return const <SpamAnalysisResult>[];
    }
    final parsed = <SpamAnalysisResult>[];
    for (var i = 0; i < rawResults.length; i++) {
      final item = rawResults[i];
      if (item is Map<String, dynamic>) {
        final originalText = i < emailTexts.length ? emailTexts[i] : '';
        parsed.add(
          SpamAnalysisResult.fromJson(item, analyzedText: originalText),
        );
      }
    }
    return parsed;
  }

  @override
  Future<ModelInfo> fetchModelInfo() async {
    final response = await _apiClient.getJson(ApiEndpoints.modelInfo);
    return ModelInfo.fromJson(response);
  }

  @override
  Future<bool> checkHealth() async {
    try {
      await _apiClient.getJson(ApiEndpoints.healthCheck);
      return true;
    } catch (_) {
      return false;
    }
  }
}
