import 'package:flutter/foundation.dart';

/// Configuración centralizada de conexión hacia las APIs de la aplicación.
///
/// Para apuntar a un servidor distinto (dispositivo físico o producción),
/// ejecuta Flutter con:
/// `flutter run --dart-define=API_BASE_URL=https://tu-api.ejemplo.com`
abstract final class ApiConfig {
  static const String _envBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  /// Indica si se definió una URL remota explícita vía `--dart-define=API_BASE_URL=...`.
  static bool get hasRemoteApiOverride => _envBaseUrl.isNotEmpty;

  /// URL base activa para la API principal del detector de spam.
  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) {
      return _normalizeBaseUrl(_envBaseUrl);
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      // Dirección estándar del host local desde un emulador Android.
      return 'http://10.0.2.2:8000';
    }
    return 'http://127.0.0.1:8000';
  }

  /// Tiempo máximo de espera por petición HTTP.
  static const Duration requestTimeout = Duration(seconds: 15);

  /// Cabeceras JSON comunes para todas las peticiones.
  static const Map<String, String> defaultHeaders = <String, String>{
    'Content-Type': 'application/json; charset=utf-8',
    'Accept': 'application/json',
  };

  /// Construye un [Uri] combinando [baseUrl] (o un [customBaseUrl] futuro)
  /// con el [endpoint] indicado.
  static Uri buildUri(String endpoint, {String? customBaseUrl}) {
    final base = _normalizeBaseUrl(customBaseUrl ?? baseUrl);
    final path = endpoint.startsWith('/') ? endpoint : '/$endpoint';
    return Uri.parse('$base$path');
  }

  static String _normalizeBaseUrl(String url) {
    final trimmed = url.trim();
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }
}
