/// Catálogo centralizado de rutas (endpoints) de las APIs utilizadas.
///
/// Mantener todas las rutas aquí evita dispersar strings por el código y
/// facilita añadir nuevas funcionalidades o servicios externos a futuro.
abstract final class ApiEndpoints {
  // Backend FastAPI principal (backend/main.py)
  static const String healthCheck = '/';
  static const String predictSpam = '/predecir';

  // Espacio reservado para futuras rutas:
  // static const String history = '/historial';
  // static const String feedback = '/feedback';
}
