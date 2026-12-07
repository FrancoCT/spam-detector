/// Catálogo centralizado de rutas (endpoints) de las APIs utilizadas.
abstract final class ApiEndpoints {
  // Backend FastAPI principal (backend/main.py)
  static const String healthCheck = '/';
  static const String predictSpam = '/predecir';
  static const String predictBatch = '/predecir/lote';
  static const String modelInfo = '/modelo/info';
}
