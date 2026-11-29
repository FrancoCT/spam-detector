import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'api_exception.dart';

/// Cliente HTTP centralizado para consumir APIs JSON de forma consistente.
///
/// Encapsula timeouts, cabeceras por defecto, decodificación UTF-8 y
/// traducción uniforme de errores HTTP/red a [ApiException].
class ApiClient {
  ApiClient({
    http.Client? httpClient,
    this.baseUrlOverride,
    this.timeout = ApiConfig.requestTimeout,
  }) : _httpClient = httpClient ?? http.Client(),
       _ownsClient = httpClient == null;

  final http.Client _httpClient;
  final bool _ownsClient;
  final String? baseUrlOverride;
  final Duration timeout;

  /// Ejecuta una petición HTTP `GET` y retorna el objeto JSON decodificado.
  Future<Map<String, dynamic>> getJson(
    String endpoint, {
    Map<String, String>? headers,
  }) async {
    final uri = ApiConfig.buildUri(endpoint, customBaseUrl: baseUrlOverride);
    return _executeRequest(
      () => _httpClient.get(uri, headers: _mergeHeaders(headers)),
    );
  }

  /// Ejecuta una petición HTTP `POST` enviando [body] en formato JSON.
  Future<Map<String, dynamic>> postJson(
    String endpoint, {
    required Map<String, dynamic> body,
    Map<String, String>? headers,
  }) async {
    final uri = ApiConfig.buildUri(endpoint, customBaseUrl: baseUrlOverride);
    return _executeRequest(
      () => _httpClient.post(
        uri,
        headers: _mergeHeaders(headers),
        body: jsonEncode(body),
      ),
    );
  }

  Future<Map<String, dynamic>> _executeRequest(
    Future<http.Response> Function() request,
  ) async {
    try {
      final response = await request().timeout(timeout);
      return _parseResponse(response);
    } on TimeoutException catch (error) {
      throw ApiException(
        message: 'La solicitud tardó demasiado. Verifica que el servidor esté activo.',
        type: ApiErrorType.timeout,
        cause: error,
      );
    } on http.ClientException catch (error) {
      throw ApiException(
        message: 'No se pudo conectar con el servidor. Verifica tu conexión o la URL de la API.',
        type: ApiErrorType.network,
        cause: error,
      );
    } on ApiException {
      rethrow;
    } catch (error) {
      throw ApiException(
        message: 'Ocurrió un error inesperado al comunicarse con el servidor.',
        type: ApiErrorType.unknown,
        cause: error,
      );
    }
  }

  Map<String, dynamic> _parseResponse(http.Response response) {
    final rawBody = utf8.decode(response.bodyBytes);
    final decoded = _tryDecodeJson(rawBody);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      throw ApiException(
        message: 'La respuesta del servidor no tiene el formato JSON esperado.',
        type: ApiErrorType.parsing,
        statusCode: response.statusCode,
      );
    }

    final serverDetail = _extractServerDetail(decoded);
    if (response.statusCode >= 400 && response.statusCode < 500) {
      throw ApiException(
        message: serverDetail ?? 'La solicitud enviada no es válida.',
        type: ApiErrorType.badRequest,
        statusCode: response.statusCode,
      );
    }

    throw ApiException(
      message: serverDetail ?? 'Error interno en el servidor (${response.statusCode}).',
      type: ApiErrorType.server,
      statusCode: response.statusCode,
    );
  }

  Object? _tryDecodeJson(String rawBody) {
    if (rawBody.trim().isEmpty) {
      return null;
    }
    try {
      return jsonDecode(rawBody);
    } on FormatException {
      return null;
    }
  }

  String? _extractServerDetail(Object? decoded) {
    if (decoded is Map<String, dynamic>) {
      final detail = decoded['detail'];
      if (detail is String && detail.trim().isNotEmpty) {
        return detail.trim();
      }
    }
    return null;
  }

  Map<String, String> _mergeHeaders(Map<String, String>? extraHeaders) {
    if (extraHeaders == null || extraHeaders.isEmpty) {
      return ApiConfig.defaultHeaders;
    }
    return <String, String>{
      ...ApiConfig.defaultHeaders,
      ...extraHeaders,
    };
  }

  /// Libera el cliente HTTP interno si fue creado por esta instancia.
  void dispose() {
    if (_ownsClient) {
      _httpClient.close();
    }
  }
}
