import 'package:flutter/material.dart';

import 'core/network/api_client.dart';
import 'core/theme/app_theme.dart';
import 'features/spam_checker/controllers/spam_checker_controller.dart';
import 'features/spam_checker/screens/spam_checker_screen.dart';
import 'features/spam_checker/services/spam_analyzer_repository.dart';
import 'features/spam_checker/services/spam_api_service.dart';

/// Widget raíz de la aplicación.
///
/// Acepta un [repository] opcional para facilitar pruebas o sustituir
/// el origen de datos sin acoplar la app a una única implementación.
class SpamDetectorApp extends StatefulWidget {
  const SpamDetectorApp({
    super.key,
    this.repository,
  });

  final SpamAnalyzerRepository? repository;

  @override
  State<SpamDetectorApp> createState() => _SpamDetectorAppState();
}

class _SpamDetectorAppState extends State<SpamDetectorApp> {
  ApiClient? _apiClient;
  late final SpamCheckerController _spamCheckerController;

  @override
  void initState() {
    super.initState();
    final repository = widget.repository ?? _createDefaultRepository();
    _spamCheckerController = SpamCheckerController(repository: repository);
  }

  SpamAnalyzerRepository _createDefaultRepository() {
    final client = ApiClient();
    _apiClient = client;
    return SpamApiService(apiClient: client);
  }

  @override
  void dispose() {
    _spamCheckerController.dispose();
    _apiClient?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Verificador de Correo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: SpamCheckerScreen(controller: _spamCheckerController),
    );
  }
}
