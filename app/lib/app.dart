import 'package:flutter/material.dart';

import 'core/config/api_config.dart';
import 'core/controllers/theme_controller.dart';
import 'core/network/api_client.dart';
import 'core/theme/app_theme.dart';
import 'features/shell/app_shell_screen.dart';
import 'features/spam_checker/controllers/spam_checker_controller.dart';
import 'features/spam_checker/services/local_spam_analyzer_repository.dart';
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
    this.initialEmailText,
  });

  final SpamAnalyzerRepository? repository;
  final String? initialEmailText;

  @override
  State<SpamDetectorApp> createState() => _SpamDetectorAppState();
}

class _SpamDetectorAppState extends State<SpamDetectorApp> {
  ApiClient? _apiClient;
  late final SpamCheckerController _spamCheckerController;
  late final ThemeController _themeController;

  @override
  void initState() {
    super.initState();
    final repository = widget.repository ?? _createDefaultRepository();
    _spamCheckerController = SpamCheckerController(repository: repository);
    _themeController = ThemeController();
    _spamCheckerController.checkServerHealth();
  }

  SpamAnalyzerRepository _createDefaultRepository() {
    if (ApiConfig.hasRemoteApiOverride) {
      final client = ApiClient();
      _apiClient = client;
      return SpamApiService(apiClient: client);
    }
    return LocalSpamAnalyzerRepository();
  }

  @override
  void dispose() {
    _spamCheckerController.dispose();
    _themeController.dispose();
    _apiClient?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _themeController,
      builder: (BuildContext context, Widget? _) {
        return MaterialApp(
          title: 'Verificador de Correo',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: _themeController.themeMode,
          home: AppShellScreen(
            controller: _spamCheckerController,
            themeController: _themeController,
            initialEmailText: widget.initialEmailText,
          ),
        );
      },
    );
  }
}
