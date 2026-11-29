import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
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

/// Controlador que coordina validación, llamadas al repositorio y estado de UI.
///
/// Separa por completo la lógica de negocio de los widgets visuales.
class SpamCheckerController extends ChangeNotifier {
  SpamCheckerController({required SpamAnalyzerRepository repository})
    : _repository = repository;

  final SpamAnalyzerRepository _repository;

  SpamCheckStatus _status = SpamCheckStatus.initial;
  SpamAnalysisResult? _result;
  String? _validationError;
  String? _errorMessage;

  SpamCheckStatus get status => _status;
  SpamAnalysisResult? get result => _result;
  String? get validationError => _validationError;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _status == SpamCheckStatus.loading;

  /// Limpia el error de validación en cuanto el usuario edita el texto.
  void clearValidationError() {
    if (_validationError != null) {
      _validationError = null;
      notifyListeners();
    }
  }

  /// Valida el texto del correo y solicita la predicción al repositorio.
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
      _result = analysis;
      _status = SpamCheckStatus.success;
    } on ApiException catch (error) {
      _result = null;
      _errorMessage = error.message;
      _status = SpamCheckStatus.error;
    } catch (_) {
      _result = null;
      _errorMessage = 'No fue posible completar el análisis. Intenta nuevamente.';
      _status = SpamCheckStatus.error;
    }

    notifyListeners();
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
