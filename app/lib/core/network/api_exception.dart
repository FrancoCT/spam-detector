/// Categorías de error posibles al comunicarse con una API.
enum ApiErrorType {
  network,
  timeout,
  badRequest,
  server,
  parsing,
  unknown,
}

/// Excepción tipada y uniforme para errores de red o respuesta de la API.
class ApiException implements Exception {
  const ApiException({
    required this.message,
    required this.type,
    this.statusCode,
    this.cause,
  });

  final String message;
  final ApiErrorType type;
  final int? statusCode;
  final Object? cause;

  @override
  String toString() =>
      'ApiException(type: $type, statusCode: $statusCode, message: $message)';
}
