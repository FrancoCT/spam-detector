import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../models/model_info.dart';
import '../models/spam_analysis_result.dart';
import '../services/spam_analyzer_repository.dart';
import '../utils/email_validator.dart';

/// Estados posibles del flujo de verificación de correo.
enum SpamCheckStatus {
  initial,
  loading,
  success,
  error,
}

/// Controlador que coordina validación, análisis SVM, estado del servidor e info del modelo.
class SpamCheckerController extends ChangeNotifier {
  SpamCheckerController({required SpamAnalyzerRepository repository})
    : _repository = repository;

  final SpamAnalyzerRepository _repository;

  SpamCheckStatus _status = SpamCheckStatus.initial;
  SpamAnalysisResult? _result;
  String? _validationError;
  String? _errorMessage;

  bool? _isApiOnline;
  bool _isCheckingHealth = false;

  ModelInfo? _modelInfo;
  bool _isLoadingModelInfo = false;
  String? _modelInfoError;

  SpamCheckStatus get status => _status;
  SpamAnalysisResult? get result => _result;
  String? get validationError => _validationError;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _status == SpamCheckStatus.loading;

  bool? get isApiOnline => _isApiOnline;
  bool get isCheckingHealth => _isCheckingHealth;

  ModelInfo? get modelInfo => _modelInfo;
  bool get isLoadingModelInfo => _isLoadingModelInfo;
  String? get modelInfoError => _modelInfoError;

  /// Limpia el error de validación en cuanto el usuario edita el texto.
  void clearValidationError() {
    if (_validationError != null) {
      _validationError = null;
      notifyListeners();
    }
  }

  /// Valida el texto del correo y solicita la predicción completa al repositorio.
  Future<void> analyzeEmail(String rawText) async {
    if (isLoading) {
      return;
    }

    final validation = EmailValidator.validate(rawText);
    if (validation != null) {
      _validationError = validation;
      notifyListeners();
      return;
    }

    final sanitized = EmailValidator.sanitize(rawText);
    _validationError = null;
    _errorMessage = null;
    _status = SpamCheckStatus.loading;
    notifyListeners();

    try {
      final analysis = await _repository.analyzeEmail(sanitized);
      _result = analysis.analyzedText.isEmpty
          ? analysis.copyWith(analyzedText: sanitized)
          : analysis;
      _isApiOnline = true;
      _status = SpamCheckStatus.success;
    } on ApiException catch (error) {
      _result = null;
      _errorMessage = error.message;
      if (error.type == ApiErrorType.network ||
          error.type == ApiErrorType.timeout) {
        _isApiOnline = false;
      }
      _status = SpamCheckStatus.error;
    } catch (_) {
      _result = null;
      _errorMessage = 'No fue posible completar el análisis. Intenta nuevamente.';
      _status = SpamCheckStatus.error;
    }

    notifyListeners();
  }

  /// Comprueba el estado de salud de la API.
  Future<void> checkServerHealth() async {
    if (_isCheckingHealth) return;
    _isCheckingHealth = true;
    notifyListeners();

    try {
      _isApiOnline = await _repository.checkHealth();
    } finally {
      _isCheckingHealth = false;
      notifyListeners();
    }
  }

  /// Carga la ficha técnica, matriz de confusión y comparativa del modelo SVM.
  Future<void> loadModelInfo({bool forceRefresh = false}) async {
    if (_isLoadingModelInfo) return;
    if (_modelInfo != null && !forceRefresh) return;

    _isLoadingModelInfo = true;
    _modelInfoError = null;
    notifyListeners();

    try {
      _modelInfo = await _repository.fetchModelInfo();
      _isApiOnline = true;
    } on ApiException catch (error) {
      _modelInfoError = error.message;
      if (error.type == ApiErrorType.network ||
          error.type == ApiErrorType.timeout) {
        _isApiOnline = false;
      }
    } catch (_) {
      _modelInfoError = 'No se pudo cargar la información técnica del modelo.';
    } finally {
      _isLoadingModelInfo = false;
      notifyListeners();
    }
  }

  /// Restablece el estado de resultados y errores al estado inicial.
  void reset() {
    _status = SpamCheckStatus.initial;
    _result = null;
    _validationError = null;
    _errorMessage = null;
    notifyListeners();
  }
}
